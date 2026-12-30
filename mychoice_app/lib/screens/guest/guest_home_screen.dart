import 'package:flutter/material.dart' hide Text;
import 'package:mychoice_app/core/localization/localized_text.dart';
import 'package:mychoice_app/core/theme/app_colors.dart';
import 'package:mychoice_app/core/theme/app_spacing.dart';
import 'package:mychoice_app/core/theme/app_typography.dart';
import 'package:mychoice_app/core/widgets/mobile_background.dart';
import 'package:mychoice_app/core/widgets/guest_bottom_navigation.dart';
import 'package:mychoice_app/features/katalog/data/repositories/supabase_katalog_repository.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_overview.dart';
import 'package:mychoice_app/features/katalog/domain/repositories/katalog_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Guest Home Screen — public dashboard accessible without login.
/// Shows explore categories, popular choices, and a CTA to create a decision.
class GuestHomeScreen extends StatefulWidget {
  const GuestHomeScreen({super.key});

  @override
  State<GuestHomeScreen> createState() => _GuestHomeScreenState();
}

class _GuestHomeScreenState extends State<GuestHomeScreen> {
  late final KatalogRepository _repository;
  late Future<KatalogOverview> _overview;

  @override
  void initState() {
    super.initState();
    _repository = SupabaseKatalogRepository(Supabase.instance.client);
    _overview = _loadOverview();
  }

  Future<KatalogOverview> _loadOverview() async {
    try {
      debugPrint('Guest catalogue: loading overview...');
      final data = await _repository.getOverview().timeout(
        const Duration(seconds: 20),
      );
      debugPrint('Guest catalogue: loaded successfully.');
      return data;
    } catch (error) {
      debugPrint('Guest catalogue load failed: $error');
      rethrow;
    }
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final next = _loadOverview();
    setState(() {
      _overview = next;
    });
    try {
      await next;
    } catch (_) {
      // FutureBuilder displays the error and retry action.
    }
  }

  Future<void> _openCategory(String name) async {
    await Navigator.of(context).pushNamed(
      '/guest-category-detail',
      arguments: name,
    );
    if (mounted) await _refresh();
  }

  Future<void> _openSubcategory(String category, String subcategory) async {
    await Navigator.of(context).pushNamed(
      '/guest-category-detail',
      arguments: {'category': category, 'subcategory': subcategory},
    );
    if (mounted) await _refresh();
  }

  Future<void> _openExplore() async {
    await Navigator.of(context).pushNamed('/guest-explore');
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MobileBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md + 8,
              AppSpacing.md + 10,
              AppSpacing.md + 8,
              AppSpacing.md,
            ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Header / Brand ───────────────────────────────────────
                  Row(
                    children: [
                      Transform.translate(
                        offset: const Offset(-12, 8),
                        child: Image.asset(
                          'assets/images/logo-sebelahan.png',
                          width: 130,
                          height: 34,
                          fit: BoxFit.contain,
                          alignment: Alignment.centerLeft,
                          filterQuality: FilterQuality.high,
                          errorBuilder: (context, error, stackTrace) {
                            return const Icon(
                              Icons.auto_awesome,
                              color: AppColors.primary88,
                              size: 32,
                            );
                          },
                        ),
                      ),
                      const Spacer(),
                      Transform.translate(
                        offset: const Offset(-12, 8),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => Navigator.of(context).pushNamed('/login'),
                          child: const Icon(
                            Icons.account_circle_outlined,
                            color: Color(0xFF60396E),
                            size: 30,
                            semanticLabel: 'Sign In',
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.lg + 4),

                  // Tagline
                  Text(
                    'Make Your Next Decision with Confidence.',
                    style: AppTypography.sectionTitle.copyWith(
                      color: const Color(0xFF60396E),
                      fontWeight: FontWeight.w500,
                      fontSize: 19,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Compare options based on your priorities.',
                    style: AppTypography.body.copyWith(
                      color: const Color(0xFF60396E),
                      fontWeight: FontWeight.w400,
                      fontSize: 11.5,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),

                  _buildCatalogueSections(),

                  const SizedBox(height: AppSpacing.xxl),

                  // How It Works
                  _buildHowItWorksSection(),
                  const SizedBox(height: AppSpacing.xxl),

                  // ── CTA Card ─────────────────────────────────────────────
                  _buildCTACard(context),

                  const SizedBox(height: AppSpacing.xxl),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: GuestBottomNavigation(
        selectedIndex: 0,
        onTap: (index) {
          if (index == 1) {
            _openExplore();
          } else if (index == 2) {
            Navigator.of(context).pushNamed('/login');
          }
        },
      ),
    );
  }

  Widget _buildCatalogueSections() {
    return FutureBuilder<KatalogOverview>(
      future: _overview,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              children: [
                const Text('Unable to load catalogue.'),
                TextButton(onPressed: _refresh, child: const Text('Retry')),
              ],
            ),
          );
        }
        final data = snapshot.data!;
        final popular = data.popularSubcategories(2);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Explore Categories',
              style: AppTypography.sectionTitle.copyWith(
                color: const Color(0xFF581845),
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (data.categories.isEmpty)
              const Text('No categories available.')
            else
              _buildCategoryGrid(data.categories),
            const SizedBox(height: 20),
            Text(
              'Popular Choices',
              style: AppTypography.sectionTitle.copyWith(
                color: const Color(0xFF581845),
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (popular.isEmpty) const Text('No choices available.'),
            for (var i = 0; i < popular.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.md + 2),
              _buildPopularChoiceRow(
                context,
                iconAsset: _subcategoryIcon(popular[i], data),
                label: popular[i].name,
                color: _categoryColor(data.categoryFor(popular[i]).name),
                onTap: () => _openSubcategory(
                  data.categoryFor(popular[i]).name,
                  popular[i].name,
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  String _categoryIcon(String name) {
    switch (name.trim().toLowerCase()) {
      case 'technology':
        return 'assets/icons/laptop.png';
      case 'education':
        return 'assets/icons/education.png';
      case 'fashion':
        return 'assets/icons/fashion.png';
      default:
        return 'assets/icons/laptop.png';
    }
  }

  String _subcategoryIcon(
    KatalogSubcategory sub,
    KatalogOverview data,
  ) {
    if (sub.name.trim().toLowerCase() == 'smartphone') {
      return 'assets/icons/smartphone.png';
    }
    return _categoryIcon(data.categoryFor(sub).name);
  }

  Color _categoryColor(String name) {
    switch (name.trim().toLowerCase()) {
      case 'technology':
        return AppColors.categoryTechnology;
      case 'education':
        return AppColors.categoryEducation;
      case 'fashion':
        return AppColors.categoryFashion;
      default:
        return AppColors.primary88;
    }
  }

  Widget _buildCategoryGrid(List<KatalogCategory> categories) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 280 ? 2 : 3;
        final width = constraints.maxWidth / columns;
        return Wrap(
          runSpacing: AppSpacing.md,
          children: [
            for (final category in categories)
              SizedBox(
                width: width,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _openCategory(category.name),
                    child: _CategoryPill(
                      title: category.name,
                      iconAsset: _categoryIcon(category.name),
                      color: _categoryColor(category.name),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildPopularChoiceRow(
    BuildContext context, {
    required String iconAsset,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    const darkPurple = Color(0xFF581845);

    IconData choiceIcon;

    switch (iconAsset) {
      case 'assets/icons/laptop.png':
        choiceIcon = Icons.laptop_mac_outlined;
        break;
      case 'assets/icons/education.png':
        choiceIcon = Icons.school_outlined;
        break;
      case 'assets/icons/fashion.png':
        choiceIcon = Icons.checkroom_outlined;
        break;
      case 'assets/icons/smartphone.png':
        choiceIcon = Icons.smartphone_outlined;
        break;
      default:
        choiceIcon = Icons.category_outlined;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 52,
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F4F5),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: Colors.white,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 7,
              offset: const Offset(4, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(
              choiceIcon,
              color: darkPurple,
              size: 28,
            ),

            const SizedBox(width: 10),

            Expanded(
              child: Text(
                label,
                style: AppTypography.sectionInnerTitle.copyWith(
                  color: darkPurple,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            Text(
              'Explore',
              style: AppTypography.smallSemibold.copyWith(
                color: const Color(0xFF60396E),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),

            const SizedBox(width: 6),

            const Icon(
              Icons.arrow_forward,
              color: Color(0xFF60396E),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
  // ── How It Works ─────────────────────────────────────────────
  Widget _buildHowItWorksSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'How It Works',
          style: AppTypography.sectionTitle.copyWith(
            color: const Color(0xFF581845),
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Make better decisions in four simple steps.',
          style: AppTypography.body.copyWith(
            color: const Color(0xFF60396E),
            fontSize: 11.5,
            fontWeight: FontWeight.w400,
            height: 1.5,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final steps = <Widget>[
              _buildDecisionInfoCard(
                icon: Icons.category_outlined,
                step: '01',
                title: 'Choose Category',
                description:
                    'Select a category and subcategory for your decision.',
              ),
              _buildDecisionInfoCard(
                icon: Icons.playlist_add_check,
                step: '02',
                title: 'Add Your Options',
                description: 'Choose at least two alternatives to compare.',
              ),
              _buildDecisionInfoCard(
                icon: Icons.tune,
                step: '03',
                title: 'Set Your Priorities',
                description:
                    'Select criteria and adjust their weights to a total of 100%.',
              ),
              _buildDecisionInfoCard(
                icon: Icons.bar_chart,
                step: '04',
                title: 'Get Your Results',
                description:
                    'Sign in to view rankings, comparisons, and AI explanations.',
              ),
            ];

            // Use a single column on narrow screens or with large text.
            final singleColumn = constraints.maxWidth < 285 ||
                MediaQuery.textScalerOf(context).scale(12) > 15;
            const gap = 10.0;
            if (singleColumn) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < steps.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.md),
                    steps[i],
                  ],
                ],
              );
            }

            // Measure the natural height of the content, then give all four
            // cards equal space without a fixed height or clipped text.
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var column = 0; column < 2; column++) ...[
                    if (column > 0) const SizedBox(width: gap),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: steps[column]),
                          const SizedBox(height: AppSpacing.md),
                          Expanded(child: steps[column + 2]),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  // Informational card with the former Discover section's visual style.
  Widget _buildDecisionInfoCard({
    required IconData icon,
    required String step,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F4F5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 7,
            offset: const Offset(4, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primary88.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  color: AppColors.primary88,
                  size: 25,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: ExcludeSemantics(
                  child: SizedBox(
                    height: 48,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        step,
                        maxLines: 1,
                        style: AppTypography.sectionTitle.copyWith(
                          color: const Color(0xFFDDD6EB),
                          fontSize: 30,
                          fontWeight: FontWeight.w600,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            softWrap: true,
            style: AppTypography.sectionInnerTitle.copyWith(
              color: const Color(0xFF581845),
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            description,
            softWrap: true,
            style: AppTypography.body.copyWith(
              color: const Color(0xFF60396E),
              fontSize: 11,
              fontWeight: FontWeight.w400,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCTACard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFEDE9FA),
            Color(0xFFC5C0F2),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.7),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 7,
            offset: const Offset(4, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            'Ready to Make a Better Choice?',
            textAlign: TextAlign.center,
            style: AppTypography.sectionTitle.copyWith(
              color: const Color(0xFF581845),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            'Start your decision journey with MyChoice.',
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(
              color: const Color(0xFF60396E),
              fontSize: 12,
              fontWeight: FontWeight.w400,
            ),
          ),

          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).pushNamed(
                  '/guest-create-decision',
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF581845),
                elevation: 0,
                padding: EdgeInsets.zero,
                alignment: Alignment.center,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'Create a Decision',
                style: AppTypography.buttonLarge.copyWith(
                  color: const Color(0xFF581845),
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Category Pill — rounded card with icon and title
class _CategoryPill extends StatelessWidget {
  final String title;
  final String iconAsset;
  final Color color;

  const _CategoryPill({
    required this.title,
    required this.iconAsset,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 108,
      padding: const EdgeInsets.symmetric(
        horizontal: 6,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F4F5),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 7,
            offset: const Offset(4, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: AppTypography.smallSemibold.copyWith(
              color: const Color(0xFF581845),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 8),

          Expanded(
            child: Image.asset(
              iconAsset,
              width: 76,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              errorBuilder: (context, error, stackTrace) {
                return Icon(
                  Icons.category,
                  color: color,
                  size: 48,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
