import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:mychoice_app/core/localization/localized_text.dart';
import 'package:provider/provider.dart';

import '../../../core/entities/user_plan.dart';
import '../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../features/decision_history/domain/services/decision_insight_service.dart';
import '../../../features/decision_history/presentation/providers/decision_history_provider.dart';
import '../../../features/what_if_simulation/domain/entities/what_if_usage_summary.dart';
import '../../../features/what_if_simulation/domain/repositories/what_if_usage_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/bottom_navigation.dart';
import '../../../core/widgets/mobile_background.dart';

class InsightScreen extends StatefulWidget {
  const InsightScreen({super.key});

  @override
  State<InsightScreen> createState() => _InsightScreenState();
}

class _InsightScreenState extends State<InsightScreen> {
  WhatIfUsageSummary _whatIfSummary = const WhatIfUsageSummary.empty();
  bool _whatIfLoading = false;
  String? _whatIfError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<DecisionHistoryProvider>().loadHistories();
      _loadWhatIfUsage();
    });
  }

  Future<void> _loadWhatIfUsage() async {
    WhatIfUsageRepository? repository;
    try {
      repository = context.read<WhatIfUsageRepository>();
    } catch (_) {
      repository = null;
    }
    if (repository == null) return;
    if (mounted) {
      setState(() {
        _whatIfLoading = true;
        _whatIfError = null;
      });
    }
    try {
      final summary = await repository.getUsageSummary();
      if (!mounted) return;
      setState(() => _whatIfSummary = summary);
    } catch (_) {
      if (!mounted) return;
      setState(() => _whatIfError = 'Could not load What-If usage.');
    } finally {
      if (mounted) setState(() => _whatIfLoading = false);
    }
  }

  void _onNavigation(BuildContext context, int index) {
    switch (index) {
      case 0:
        Navigator.of(context).pushReplacementNamed('/dashboard');
      case 1:
        Navigator.of(context).pushNamed('/create-decision');
      case 2:
        break;
      case 3:
        Navigator.of(context).pushNamed('/history');
      case 4:
        Navigator.of(context).pushNamed('/profile');
    }
  }

  @override
  Widget build(BuildContext context) {
    final historyProvider = context.watch<DecisionHistoryProvider>();
    final decisions = historyProvider.histories;
    final decisionCount = decisions.length;

    // Premium Decision Insight is available for Premium and Admin users.
    // When no AuthProvider is available (for example in isolated tests), the
    // premium section stays locked instead of throwing.
    var isPremium = false;
    final auth = Provider.of<AuthProvider?>(context);
    final user = auth?.user;
    if (user != null) {
      isPremium =
          user.plan.tier == UserPlanTier.premium ||
          user.plan.tier == UserPlanTier.admin ||
          user.isAdmin;
    }
    final premiumInsight = DecisionInsightService.analyze(decisions);
    final averageScore = decisionCount == 0
        ? 0.0
        : decisions.fold<double>(0, (total, item) => total + item.score) /
              decisionCount;

    final categoryCounts = <String, int>{};
    final priorityTotals = <String, double>{};
    for (final decision in decisions) {
      categoryCounts.update(
        decision.category,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
      for (final entry in decision.priorities.entries) {
        final value = entry.value;
        if (value is! num) continue;
        priorityTotals.update(
          entry.key,
          (total) => total + value.toDouble(),
          ifAbsent: () => value.toDouble(),
        );
      }
    }

    final averagePriorities =
        priorityTotals.entries
            .map(
              (entry) => _PriorityValue(
                name: entry.key,
                percent: decisionCount == 0 ? 0 : entry.value / decisionCount,
              ),
            )
            .toList()
          ..sort((a, b) => b.percent.compareTo(a.percent));
    final topPriorities = averagePriorities.take(3).toList();
    final otherPercent = averagePriorities
        .skip(3)
        .fold<double>(0, (total, item) => total + item.percent);
    final rankedCategories = categoryCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topCategory = rankedCategories.isEmpty ? null : rankedCategories[0];
    final commonPriorityNames = topPriorities
        .take(2)
        .map((item) => item.name)
        .toList();

    return MobileBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(
            'Your Decision Insights',
            style: AppTypography.appBarTitle,
          ),
          centerTitle: true,
          backgroundColor: Colors.transparent,
          foregroundColor: AppColors.textPurple,
          elevation: 0,
        ),
        body: historyProvider.isLoading
            ? const Center(child: CircularProgressIndicator())
            : historyProvider.error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        historyProvider.error!,
                        textAlign: TextAlign.center,
                        style: AppTypography.small.copyWith(
                          color: AppColors.error80,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: historyProvider.loadHistories,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            : SafeArea(
                top: false,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                  children: [
                    Text(
                      'Based on your available decision history:',
                      style: AppTypography.smallSemibold.copyWith(
                        color: AppColors.textPurple,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _TotalDecisionsCard(count: decisionCount),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _StatisticCard(
                            icon: Icons.category_outlined,
                            label: 'Top Category',
                            value: topCategory?.key ?? '—',
                            detail: topCategory == null
                                ? 'No data'
                                : '${topCategory.value} of $decisionCount decisions',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatisticCard(
                            icon: Icons.insights_rounded,
                            label: 'Average Score',
                            value: decisionCount == 0
                                ? '—'
                                : '${(averageScore * 100).toStringAsFixed(0)}%',
                            detail: 'Across all decisions',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _SectionCard(
                      title: 'Your Common Priorities',
                      subtitle: 'Average weight across available decisions',
                      child: Column(
                        children: [
                          for (final priority in topPriorities)
                            _PriorityRow(
                              name: priority.name,
                              percent: priority.percent,
                              maximum: topPriorities.firstOrNull?.percent ?? 1,
                            ),
                          if (averagePriorities.length > 3)
                            _PriorityRow(
                              name: 'Other',
                              percent: otherPercent,
                              maximum: topPriorities.firstOrNull?.percent ?? 1,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _WhatIfCard(
                      summary: _whatIfSummary,
                      isLoading: _whatIfLoading,
                      error: _whatIfError,
                      onRetry: _loadWhatIfUsage,
                    ),
                    const SizedBox(height: 14),
                    _DecisionPatternCard(commonPriorities: commonPriorityNames),
                    const SizedBox(height: 14),
                    _PremiumInsightHeader(isPremium: isPremium),
                    const SizedBox(height: 10),
                    if (isPremium) ...[
                      _ConfidenceCard(insight: premiumInsight),
                      const SizedBox(height: 14),
                      _DecisionPatternsCard(patterns: premiumInsight.patterns),
                      const SizedBox(height: 14),
                      _LifecycleCard(lifecycle: premiumInsight.lifecycle),
                    ] else
                      const _PremiumLockedCard(),
                    const SizedBox(height: 14),
                    _SectionCard(
                      title: 'Decision Categories',
                      subtitle: 'Share of recorded decisions by category',
                      child: _CategoryDistributionChart(
                        categories: rankedCategories,
                        total: decisionCount,
                      ),
                    ),
                  ],
                ),
              ),
        bottomNavigationBar: BottomNavigation(
          selectedIndex: 2,
          onSelected: (index) => _onNavigation(context, index),
        ),
      ),
    );
  }
}

class _PriorityValue {
  const _PriorityValue({required this.name, required this.percent});

  final String name;
  final double percent;
}

class _CategoryDistributionChart extends StatelessWidget {
  const _CategoryDistributionChart({
    required this.categories,
    required this.total,
  });

  static const _colors = [
    AppColors.primary88,
    Color(0xFF39A89B),
    Color(0xFFF2A65A),
    Color(0xFF7C8FE8),
    Color(0xFFE77991),
    Color(0xFF8C6CCB),
  ];

  final List<MapEntry<String, int>> categories;
  final int total;

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty || total == 0) {
      return Text(
        'No decision history available yet.',
        style: AppTypography.small.copyWith(color: AppColors.textSecondary),
      );
    }

    final summary = categories
        .map(
          (category) =>
              '${category.key}: ${category.value} '
              '(${(category.value / total * 100).round()}%)',
        )
        .join(', ');

    return Semantics(
      label: 'Decision category distribution. $summary',
      child: Row(
        children: [
          ExcludeSemantics(
            child: SizedBox(
              width: 112,
              height: 112,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size.square(112),
                    painter: _CategoryDonutPainter(
                      categories: categories,
                      total: total,
                      colors: _colors,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$total',
                        style: AppTypography.smallSemibold.copyWith(
                          color: AppColors.textPurple,
                          fontSize: 17,
                        ),
                      ),
                      Text(
                        'decisions',
                        style: AppTypography.small.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var index = 0; index < categories.length; index++)
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: index == categories.length - 1 ? 0 : 9,
                    ),
                    child: _CategoryLegendItem(
                      name: categories[index].key,
                      count: categories[index].value,
                      total: total,
                      color: _colors[index % _colors.length],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryLegendItem extends StatelessWidget {
  const _CategoryLegendItem({
    required this.name,
    required this.count,
    required this.total,
    required this.color,
  });

  final String name;
  final int count;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Expanded(
        child: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.small.copyWith(
            color: AppColors.textPurple,
            fontSize: 10,
          ),
        ),
      ),
      const SizedBox(width: 4),
      Text(
        '$count · ${(count / total * 100).round()}%',
        style: AppTypography.extraSmallSemibold.copyWith(
          color: AppColors.textPurple,
        ),
      ),
    ],
  );
}

class _CategoryDonutPainter extends CustomPainter {
  const _CategoryDonutPainter({
    required this.categories,
    required this.total,
    required this.colors,
  });

  final List<MapEntry<String, int>> categories;
  final int total;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.shortestSide * 0.15;
    final chartRect = Offset.zero & size;
    final rect = chartRect.deflate(strokeWidth / 2);
    var startAngle = -math.pi / 2;

    for (var index = 0; index < categories.length; index++) {
      final sweepAngle = categories[index].value / total * math.pi * 2;
      final paint = Paint()
        ..color = colors[index % colors.length]
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth;
      canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _CategoryDonutPainter oldDelegate) =>
      oldDelegate.categories != categories ||
      oldDelegate.total != total ||
      oldDelegate.colors != colors;
}

class _TotalDecisionsCard extends StatelessWidget {
  const _TotalDecisionsCard({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.82),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: Colors.white, width: 1.2),
      boxShadow: [
        BoxShadow(
          color: AppColors.shadow.withValues(alpha: 0.16),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      children: [
        Text(
          '$count',
          style: AppTypography.sectionTitle.copyWith(
            color: AppColors.textPurple,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          'Total Decisions',
          style: AppTypography.small.copyWith(color: AppColors.textPurple),
        ),
      ],
    ),
  );
}

class _StatisticCard extends StatelessWidget {
  const _StatisticCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
  });

  final IconData icon;
  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 100),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.76),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white, width: 1.1),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: AppColors.primary88),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.extraSmallSemibold.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.oneLinerSemibold.copyWith(
            color: AppColors.textPurple,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          detail,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.small.copyWith(
            color: AppColors.textSecondary,
            fontSize: 10,
          ),
        ),
      ],
    ),
  );
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child, this.subtitle});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.78),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white, width: 1.1),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.smallSemibold.copyWith(
            color: AppColors.textPurple,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: AppTypography.small.copyWith(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
        ],
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

class _PriorityRow extends StatelessWidget {
  const _PriorityRow({
    required this.name,
    required this.percent,
    required this.maximum,
  });

  final String name;
  final double percent;
  final double maximum;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            name,
            style: AppTypography.extraSmallSemibold.copyWith(
              color: AppColors.textPurple,
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 96,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: maximum <= 0 ? 0 : (percent / maximum).clamp(0, 1),
              minHeight: 6,
              backgroundColor: AppColors.primary20,
              color: AppColors.primary88,
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 34,
          child: Text(
            '${percent.round()}%',
            textAlign: TextAlign.end,
            style: AppTypography.extraSmallSemibold.copyWith(
              color: AppColors.textPurple,
            ),
          ),
        ),
      ],
    ),
  );
}

class _WhatIfCard extends StatelessWidget {
  const _WhatIfCard({
    required this.summary,
    required this.isLoading,
    required this.error,
    required this.onRetry,
  });

  final WhatIfUsageSummary summary;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;

  String _formatDate(DateTime value) {
    const months = [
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
    ];
    return '${value.day} ${months[value.month - 1]} ${value.year}';
  }

  @override
  Widget build(BuildContext context) {
    final Widget content;
    if (isLoading) {
      content = Row(
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 8),
          Text(
            'Loading What-If usage...',
            style: AppTypography.small.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      );
    } else if (error != null) {
      content = Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 17,
            color: AppColors.error80,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              error!,
              style: AppTypography.small.copyWith(color: AppColors.error80),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      );
    } else if (summary.totalRuns == 0) {
      content = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.auto_awesome_outlined,
            size: 17,
            color: AppColors.primary88,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No What-If usage yet',
                  style: AppTypography.smallSemibold.copyWith(
                    color: AppColors.textPurple,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Run a What-If simulation from a decision result. Your '
                  'usage will appear here automatically.',
                  style: AppTypography.small.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else {
      final runLabel = summary.totalRuns == 1 ? 'simulation' : 'simulations';
      final decisionLabel = summary.decisionCount == 1
          ? 'decision'
          : 'decisions';
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.auto_awesome_outlined,
                size: 17,
                color: AppColors.primary88,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${summary.totalRuns} What-If $runLabel used',
                      style: AppTypography.smallSemibold.copyWith(
                        color: AppColors.textPurple,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Across ${summary.decisionCount} $decisionLabel.'
                      '${summary.latestAt == null ? '' : ' Last used ${_formatDate(summary.latestAt!)}.'}',
                      style: AppTypography.small.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      );
    }

    return _SectionCard(title: 'What-If Usage', child: content);
  }
}

class _DecisionPatternCard extends StatelessWidget {
  const _DecisionPatternCard({required this.commonPriorities});

  final List<String> commonPriorities;

  @override
  Widget build(BuildContext context) {
    final pattern = commonPriorities.isEmpty
        ? 'Add decisions with priorities to reveal your decision pattern.'
        : 'You most often prioritize ${commonPriorities.join(' and ')} when making decisions.';

    return _SectionCard(
      title: 'Decision Pattern',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.lightbulb_outline_rounded,
            size: 17,
            color: AppColors.primary88,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              pattern,
              style: AppTypography.small.copyWith(
                color: AppColors.textPurple,
                fontSize: 11,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Premium Decision Insight widgets
// ─────────────────────────────────────────────────────────────────────────────

class _PremiumInsightHeader extends StatelessWidget {
  const _PremiumInsightHeader({required this.isPremium});

  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.workspace_premium_rounded,
          size: 20,
          color: AppColors.primaryDark,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'Premium Decision Insight',
            style: AppTypography.sectionInnerTitle.copyWith(
              color: AppColors.textPurple,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: isPremium ? AppColors.primary88 : AppColors.grey200,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            isPremium ? 'PREMIUM' : 'LOCKED',
            style: AppTypography.extraSmallSemibold.copyWith(
              color: isPremium ? AppColors.textWhite : AppColors.grey700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ConfidenceCard extends StatelessWidget {
  const _ConfidenceCard({required this.insight});

  final DecisionInsightSummary insight;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Decision Confidence',
      subtitle: insight.confidenceLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${insight.confidenceScore.round()}%',
                style: AppTypography.screenTitle.copyWith(
                  color: AppColors.textPurple,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    insight.confidenceLabel,
                    style: AppTypography.smallSemibold.copyWith(
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (insight.confidenceScore / 100).clamp(0, 1),
              minHeight: 8,
              backgroundColor: AppColors.primary20,
              color: AppColors.primary88,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            insight.confidenceExplanation,
            style: AppTypography.small.copyWith(
              color: AppColors.textSecondary,
              fontSize: 11,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          _ConfidenceMetric(
            label: 'Result strength',
            value: insight.outcomeStrength,
          ),
          _ConfidenceMetric(
            label: 'Satisfaction from ratings',
            value: insight.satisfaction,
          ),
          _ConfidenceMetric(
            label: 'Reflection rate',
            value: insight.reflectionRate,
          ),
        ],
      ),
    );
  }
}

class _ConfidenceMetric extends StatelessWidget {
  const _ConfidenceMetric({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.small.copyWith(
                color: AppColors.textPurple,
                fontSize: 11,
              ),
            ),
          ),
          SizedBox(
            width: 78,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (value / 100).clamp(0, 1),
                minHeight: 5,
                backgroundColor: AppColors.primary20,
                color: AppColors.primary88,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 34,
            child: Text(
              '${value.round()}%',
              textAlign: TextAlign.end,
              style: AppTypography.extraSmallSemibold.copyWith(
                color: AppColors.textPurple,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DecisionPatternsCard extends StatelessWidget {
  const _DecisionPatternsCard({required this.patterns});

  final List<DecisionPatternInsight> patterns;

  IconData _iconFor(DecisionPatternKind kind) {
    switch (kind) {
      case DecisionPatternKind.priority:
        return Icons.star_outline_rounded;
      case DecisionPatternKind.focus:
        return Icons.center_focus_strong_outlined;
      case DecisionPatternKind.category:
        return Icons.category_outlined;
      case DecisionPatternKind.reflection:
        return Icons.rate_review_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Decision-Making Patterns',
      subtitle: 'How you evaluate alternatives',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var index = 0; index < patterns.length; index++)
            Padding(
              padding: EdgeInsets.only(
                bottom: index == patterns.length - 1 ? 0 : 12,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: const BoxDecoration(
                      color: AppColors.primary20,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _iconFor(patterns[index].kind),
                      size: 16,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          patterns[index].title,
                          style: AppTypography.smallSemibold.copyWith(
                            color: AppColors.textPurple,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          patterns[index].description,
                          style: AppTypography.small.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LifecycleCard extends StatelessWidget {
  const _LifecycleCard({required this.lifecycle});

  final DecisionLifecycle lifecycle;

  static String _date(DateTime? value) {
    if (value == null) return '-';
    return '${value.day}/${value.month}/${value.year}';
  }

  @override
  Widget build(BuildContext context) {
    final total = lifecycle.total;
    final items = lifecycle.items.take(5).toList();
    return _SectionCard(
      title: 'Decision Lifecycle',
      subtitle: 'From creation and evaluation to review',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _LifecycleStageCount(
                  label: 'Created',
                  count: lifecycle.createdCount,
                  total: total,
                  icon: Icons.add_circle_outline_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _LifecycleStageCount(
                  label: 'Evaluated',
                  count: lifecycle.evaluatedCount,
                  total: total,
                  icon: Icons.calculate_outlined,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _LifecycleStageCount(
                  label: 'Reviewed',
                  count: lifecycle.reviewedCount,
                  total: total,
                  icon: Icons.rate_review_outlined,
                ),
              ),
            ],
          ),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Recent decisions',
              style: AppTypography.extraSmallSemibold.copyWith(
                color: AppColors.textPurple,
              ),
            ),
            const SizedBox(height: 6),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.smallSemibold.copyWith(
                                color: AppColors.textPurple,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          _LifecycleStageChip(stage: item.stage),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${item.category} · '
                        'Created ${_date(item.createdAt)} · '
                        'Evaluated ${_date(item.evaluatedAt)}',
                        style: AppTypography.small.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            item.hasReview
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked,
                            size: 13,
                            color: item.hasReview
                                ? AppColors.success80
                                : AppColors.grey500,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              item.hasReview
                                  ? 'Reviewed ${_date(item.reviewedAt)}'
                                        '${item.rating > 0 ? ' · ${item.rating}/5 stars' : ''}'
                                  : 'Not reviewed yet',
                              style: AppTypography.small.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _LifecycleStageCount extends StatelessWidget {
  const _LifecycleStageCount({
    required this.label,
    required this.count,
    required this.total,
    required this.icon,
  });

  final String label;
  final int count;
  final int total;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : count / total;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.primary20,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: AppColors.primaryDark),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.extraSmallSemibold.copyWith(
                    color: AppColors.textPurple,
                    fontSize: 9,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$count',
            style: AppTypography.smallSemibold.copyWith(
              color: AppColors.textPurple,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: ratio.clamp(0, 1),
              minHeight: 4,
              backgroundColor: Colors.white,
              color: AppColors.primary88,
            ),
          ),
        ],
      ),
    );
  }
}

class _LifecycleStageChip extends StatelessWidget {
  const _LifecycleStageChip({required this.stage});

  final DecisionLifecycleStage stage;

  @override
  Widget build(BuildContext context) {
    final label = switch (stage) {
      DecisionLifecycleStage.created => 'Created',
      DecisionLifecycleStage.evaluated => 'Evaluated',
      DecisionLifecycleStage.reviewed => 'Reviewed',
    };
    final color = switch (stage) {
      DecisionLifecycleStage.created => AppColors.grey600,
      DecisionLifecycleStage.evaluated => AppColors.primaryDark,
      DecisionLifecycleStage.reviewed => AppColors.success80,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTypography.extraSmallSemibold.copyWith(
          color: color,
          fontSize: 9,
        ),
      ),
    );
  }
}

class _PremiumLockedCard extends StatelessWidget {
  const _PremiumLockedCard();

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Unlock Premium Decision Insight',
      subtitle: 'Advanced insight for Premium members',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _PremiumBullet(
            icon: Icons.track_changes_rounded,
            text: 'Decision Confidence - see how sure you are about your '
                'choices.',
          ),
          const _PremiumBullet(
            icon: Icons.insights_rounded,
            text: 'Decision-Making Patterns - learn how you weigh '
                'alternatives.',
          ),
          const _PremiumBullet(
            icon: Icons.timeline_rounded,
            text: 'Decision Lifecycle - follow each decision from creation '
                'to review.',
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: FilledButton.icon(
              onPressed: () => Navigator.of(
                context,
              ).pushNamed('/profile/premium-plan'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryDark,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
                ),
              ),
              icon: const Icon(Icons.workspace_premium_rounded, size: 18),
              label: Text(
                'Upgrade to Premium',
                style: AppTypography.buttonMedium,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumBullet extends StatelessWidget {
  const _PremiumBullet({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.primary88),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppTypography.small.copyWith(
                color: AppColors.textPurple,
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
