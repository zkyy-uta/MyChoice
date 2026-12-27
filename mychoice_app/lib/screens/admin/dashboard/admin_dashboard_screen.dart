import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:mychoice_app/core/localization/localized_text.dart';
import 'package:provider/provider.dart';

import '../../../core/models/admin_user.dart';
import '../../../features/admin_analytics/presentation/providers/admin_analytics_provider.dart';
import '../../../features/admin_user_management/presentation/providers/admin_user_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/admin_bottom_navigation.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with WidgetsBindingObserver {
  int _selectedYear = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reload();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Data is real-time: reload when the admin returns to the app.
    if (state == AppLifecycleState.resumed && mounted) {
      _reload();
    }
  }

  Future<void> _reload() async {
    if (!mounted) return;
    await Future.wait([
      context.read<AdminUserProvider>().loadUsers(),
      context.read<AdminAnalyticsProvider>().loadReviews(),
    ]);
  }

  /// Swipe direction: 1 = older year, -1 = newer year.
  void _changeYear(List<int> years, int direction) {
    final index = years.indexOf(_selectedYear);
    final currentIndex = index < 0 ? 0 : index;
    final next = (currentIndex + direction).clamp(0, years.length - 1);
    if (next == currentIndex) return;
    setState(() => _selectedYear = years[next]);
  }

  @override
  Widget build(BuildContext context) {
    final usersProvider = context.watch<AdminUserProvider>();
    final analyticsProvider = context.watch<AdminAnalyticsProvider>();
    // Akun admin tidak dihitung sebagai pengguna aplikasi.
    final users = usersProvider.users
        .where((user) => user.role != 'admin')
        .toList();
    final reviews = analyticsProvider.reviews;
    final years = _availableYears(users);
    final year = years.contains(_selectedYear) ? _selectedYear : years.first;
    final yearUsers = users
        .where((user) => user.createdAt?.year == year)
        .toList();
    final yearReviews = reviews
        .where((review) => review.createdAt.year == year)
        .toList();
    final premiumUsers = users.where((user) => user.plan == 'premium').length;
    final averageRating = yearReviews.isEmpty
        ? 0.0
        : yearReviews.fold<double>(0, (sum, review) => sum + review.rating) /
              yearReviews.length;
    final months = _monthlyCounts(yearUsers);
    final recentUsers = [...users]
      ..sort(
        (a, b) => (b.createdAt ?? DateTime(2000)).compareTo(
          a.createdAt ?? DateTime(2000),
        ),
      );

    return Scaffold(
      backgroundColor: AppColors.surfaceLight,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _reload,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _buildHeader(users.length, reviews.length),
              ),
              if (usersProvider.error != null ||
                  analyticsProvider.error != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            usersProvider.error ?? analyticsProvider.error!,
                            style: AppTypography.extraSmallSemibold.copyWith(
                              color: AppColors.error80,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _reload,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Statistics', style: AppTypography.sectionTitle),
                      Text(
                        'Year $year',
                        style: AppTypography.smallSemibold.copyWith(
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: years.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final option = years[index];
                        final active = option == year;
                        return ChoiceChip(
                          label: Text('$option'),
                          selected: active,
                          onSelected: (_) =>
                              setState(() => _selectedYear = option),
                          labelStyle: AppTypography.smallSemibold.copyWith(
                            color: active ? Colors.white : AppColors.textPurple,
                          ),
                          selectedColor: AppColors.primaryDark,
                          backgroundColor: Colors.white,
                          showCheckmark: false,
                          side: BorderSide(
                            color: active
                                ? AppColors.primaryDark
                                : AppColors.primary40,
                          ),
                          shape: const StadiumBorder(),
                        );
                      },
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 140,
                  ),
                  delegate: SliverChildListDelegate([
                    _StatCard(
                      icon: Icons.people_alt_outlined,
                      label: 'Total Users',
                      value: usersProvider.isLoading
                          ? '...'
                          : '${users.length}',
                      note: 'Excluding admin accounts',
                      color: AppColors.primaryDark,
                      tint: AppColors.primary20,
                    ),
                    _StatCard(
                      icon: Icons.person_add_alt_1_outlined,
                      label: 'New Users',
                      value: usersProvider.isLoading
                          ? '...'
                          : '${yearUsers.length}',
                      note: 'During $year',
                      color: AppColors.success80,
                      tint: AppColors.success20,
                    ),
                    _StatCard(
                      icon: Icons.workspace_premium_outlined,
                      label: 'Premium Users',
                      value: usersProvider.isLoading ? '...' : '$premiumUsers',
                      note: users.isEmpty
                          ? 'No users yet'
                          : '${(premiumUsers / users.length * 100).round()}% of total',
                      color: AppColors.warning80,
                      tint: AppColors.warning20,
                    ),
                    _StatCard(
                      icon: Icons.rate_review_outlined,
                      label: 'Reviews',
                      value: analyticsProvider.isLoading
                          ? '...'
                          : '${yearReviews.length}',
                      note: yearReviews.isEmpty
                          ? 'No reviews yet'
                          : '${averageRating.toStringAsFixed(1)} average rating',
                      color: AppColors.info80,
                      tint: AppColors.info20,
                    ),
                  ]),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'New User Activity',
                        style: AppTypography.smallSemibold.copyWith(
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        'New users · $year',
                        style: AppTypography.extraSmallSemibold.copyWith(
                          color: AppColors.primaryDark,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragEnd: (details) {
                      final velocity = details.primaryVelocity ?? 0;
                      if (velocity <= -150) {
                        _changeYear(years, 1);
                      } else if (velocity >= 150) {
                        _changeYear(years, -1);
                      }
                    },
                    child: Container(
                      height: 224,
                      padding: const EdgeInsets.fromLTRB(12, 16, 16, 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.shadowLight,
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: _ActivityChart(
                          key: ValueKey<int>(year),
                          labels: months.map((item) => item.$1).toList(),
                          counts: months.map((item) => item.$2).toList(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Recent Users',
                        style: AppTypography.smallSemibold.copyWith(
                          fontSize: 15,
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            Navigator.of(context).pushNamed('/admin/users'),
                        child: Text(
                          'View All',
                          style: AppTypography.extraSmallSemibold.copyWith(
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (recentUsers.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: Text(
                      'No user accounts yet.',
                      style: AppTypography.small.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  sliver: SliverList.builder(
                    itemCount: recentUsers.take(3).length,
                    itemBuilder: (context, index) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _RecentUserTile(user: recentUsers[index]),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const AdminBottomNavigation(selectedIndex: 0),
    );
  }

  Widget _buildHeader(int totalUsers, int totalReviews) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      decoration: const BoxDecoration(
        gradient: AppColors.backgroundGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white.withValues(alpha: .9),
                child: const Icon(
                  Icons.admin_panel_settings_outlined,
                  color: AppColors.primaryDark,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hello!',
                      style: AppTypography.body.copyWith(
                        color: Colors.white.withValues(alpha: .85),
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      'Admin',
                      style: AppTypography.sectionTitle.copyWith(
                        color: Colors.white,
                        fontSize: 24,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No new notifications')),
                  );
                },
                icon: const Icon(Icons.notifications_none, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '$totalUsers users · $totalReviews reviews recorded',
            style: AppTypography.extraSmallSemibold.copyWith(
              color: Colors.white.withValues(alpha: .85),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  /// Years shown on the dashboard: the current year and every earlier year
  /// that has at least one new user. Future years are never shown, so the
  /// list grows only when the year changes or real user data arrives.
  List<int> _availableYears(List<AdminUser> users) {
    final currentYear = DateTime.now().year;
    final years = <int>{currentYear};
    for (final user in users) {
      final created = user.createdAt;
      if (created != null && created.year <= currentYear) {
        years.add(created.year);
      }
    }
    return years.toList()..sort((a, b) => b.compareTo(a));
  }

  List<(String, int)> _monthlyCounts(List<AdminUser> users) {
    final months = List.generate(12, (index) => DateTime(2000, index + 1));
    return months.map((month) {
      final count = users
          .where((user) => user.createdAt?.month == month.month)
          .length;
      return (_monthLabel(month.month), count);
    }).toList();
  }

  String _monthLabel(int month) => const [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ][month - 1];
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.note,
    required this.color,
    required this.tint,
  });

  final IconData icon;
  final String label;
  final String value;
  final String note;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowLight,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 17, color: color),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTypography.extraSmallSemibold.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            textAlign: TextAlign.center,
            style: AppTypography.sectionTitle.copyWith(
              color: AppColors.textPurple,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            note,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTypography.extraSmallSemibold.copyWith(
              color: AppColors.textTertiary,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityChart extends StatelessWidget {
  const _ActivityChart({super.key, required this.labels, required this.counts});

  final List<String> labels;
  final List<int> counts;

  @override
  Widget build(BuildContext context) {
    final maxCount = counts.fold<int>(0, math.max);
    final step = math.max(1, (maxCount / 4).ceil());
    final axisMax = step * 4;
    final ticks = [for (var i = 4; i >= 0; i--) i * step];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 22,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final tick in ticks)
                Text(
                  '$tick',
                  style: AppTypography.extraSmallSemibold.copyWith(
                    fontSize: 10,
                    color: AppColors.textTertiary,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) => Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(painter: _DottedGridPainter()),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (final value in counts)
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: Container(
                                  width: 12,
                                  height:
                                      constraints.maxHeight * value / axisMax,
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryDark,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 16,
                child: Row(
                  children: [
                    for (final month in labels)
                      Expanded(
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              month,
                              style: AppTypography.extraSmallSemibold.copyWith(
                                fontSize: 10,
                                color: AppColors.textTertiary,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DottedGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.grey300
      ..strokeWidth = 1;
    const lineCount = 5;
    const dashLength = 3.0;
    const dashGap = 3.0;

    for (var line = 0; line < lineCount; line++) {
      final y = size.height * line / (lineCount - 1);
      for (var x = 0.0; x < size.width; x += dashLength + dashGap) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + dashLength, size.width), y),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RecentUserTile extends StatelessWidget {
  const _RecentUserTile({required this.user});

  final AdminUser user;

  @override
  Widget build(BuildContext context) {
    final isActive = user.status == AdminUserStatus.active;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowLight,
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primary20,
            child: Text(
              user.name.isEmpty
                  ? 'U'
                  : user.name.characters.first.toUpperCase(),
              style: AppTypography.smallSemibold.copyWith(
                color: AppColors.primaryDark,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.name, style: AppTypography.smallSemibold),
                Text(
                  user.email,
                  style: AppTypography.extraSmallSemibold.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            isActive ? 'Active' : 'Inactive',
            style: AppTypography.extraSmallSemibold.copyWith(
              color: isActive ? AppColors.success80 : AppColors.error80,
            ),
          ),
        ],
      ),
    );
  }
}
