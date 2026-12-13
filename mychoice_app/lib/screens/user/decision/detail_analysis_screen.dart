import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/config/explanation_source_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/mobile_background.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_explanation.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_result.dart';
import 'package:mychoice_app/features/decision_engine/domain/services/decision_narrative.dart';
import '../comparison/mf08_manual_choice_structuring_screen.dart';
import 'result_screen.dart';

class DetailAnalysisScreen extends StatelessWidget {
  const DetailAnalysisScreen({
    super.key,
    this.category = 'Technology',
    this.subcategory = 'Laptop',
    this.choices = const [],
    this.sawResult,
    this.matrix,
    this.criteriaMap,
    this.weights,
    this.excludedCriteria = const [],
    this.explanation,
    this.explanationLoading = false,
    this.explanationListenable,
    this.onComparison,
    this.onTabSelected,
  });

  final String category;
  final String subcategory;
  final List<RankedChoice> choices;
  final DecisionResult? sawResult;
  final DecisionMatrix? matrix;
  final Map<String, Criterion>? criteriaMap;
  final Map<String, double>? weights;
  final List<String> excludedCriteria;

  /// Penjelasan yang sudah disiapkan otomatis oleh [ResultScreen].
  final DecisionExplanation? explanation;
  final bool explanationLoading;

  /// Sumber status dari [ResultScreen]. Bila diisi, layar ini ikut berubah
  /// saat template/AI selesai disiapkan.
  final ValueListenable<DecisionExplanationState>? explanationListenable;
  final VoidCallback? onComparison;
  final ValueChanged<int>? onTabSelected;

  static const purple = AppColors.primary88;
  static const darkPurple = AppColors.textPurple;

  DecisionNarrative? get _narrative {
    final result = sawResult;
    final criteria = criteriaMap;
    if (result == null || criteria == null) return null;
    return DecisionNarrative.build(
      result: result,
      criteriaMap: criteria,
      weights: weights ?? const {},
      matrix: matrix,
      excludedCriteria: excludedCriteria,
    );
  }

  @override
  Widget build(BuildContext context) {
    final listenable = explanationListenable;
    if (listenable == null) {
      return _buildScreen(
        context,
        DecisionExplanationState(
          explanation: explanation,
          loading: explanationLoading,
        ),
      );
    }
    return ValueListenableBuilder<DecisionExplanationState>(
      valueListenable: listenable,
      builder: (context, state, _) => _buildScreen(context, state),
    );
  }

  Widget _buildScreen(BuildContext context, DecisionExplanationState state) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: MobileBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(27, 22, 27, 20),
                  child: _buildContent(state),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 39),
                child: _buildComparisonButton(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 9),
      child: Row(
        children: [
          SizedBox(
            width: 42,
            child: IconButton(
              tooltip: 'Back',
              onPressed: () => Navigator.maybePop(context),
              padding: EdgeInsets.zero,
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 18,
                color: DetailAnalysisScreen.darkPurple,
              ),
            ),
          ),
          Expanded(
            child: Text(
              'Detailed Analysis',
              textAlign: TextAlign.center,
              style: AppTypography.sectionInnerTitle.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 19,
                color: DetailAnalysisScreen.darkPurple,
              ),
            ),
          ),
          const SizedBox(width: 42),
        ],
      ),
    );
  }

  Widget _buildContent(DecisionExplanationState state) {
    final narrative = _narrative;
    final explanation = state.explanation;
    final topName =
        narrative?.topName ??
        (choices.isNotEmpty ? choices.first.name : 'this option');
    final explanationText = explanation?.text ?? narrative?.summary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text('🤖', style: TextStyle(fontSize: 14)),
            const SizedBox(width: 4),
            Text(
              'AI Decision Analysis',
              style: AppTypography.sectionInnerTitle.copyWith(
                color: DetailAnalysisScreen.darkPurple,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        Text(
          'Why is $topName ranked #1?',
          style: AppTypography.small.copyWith(
            color: DetailAnalysisScreen.darkPurple,
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        if (state.loading && explanationText == null)
          Row(
            children: [
              const SizedBox(
                width: 11,
                height: 11,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: DetailAnalysisScreen.purple,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Preparing the explanation…',
                style: AppTypography.small.copyWith(
                  color: AppColors.grey600,
                  fontSize: 10,
                ),
              ),
            ],
          )
        else
          Text(
            explanationText ??
                'No explanation is available for this decision yet.',
            style: AppTypography.small.copyWith(
              color: DetailAnalysisScreen.darkPurple,
              fontSize: 10,
              height: 1.35,
              fontWeight: FontWeight.w400,
            ),
          ),
        if (ExplanationSourceConfig.showLabel && explanation != null) ...[
          const SizedBox(height: 8),
          _buildSourceBadge(explanation),
        ],
        if (narrative != null && narrative.contributions.isNotEmpty) ...[
          const SizedBox(height: 22),
          Text(
            'Score Contribution',
            style: AppTypography.sectionInnerTitle.copyWith(
              color: DetailAnalysisScreen.darkPurple,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 15),
          ...narrative.contributions.map(
            (item) => _buildContributionRow(item, narrative),
          ),
        ],
        if (narrative != null) ...[
          const SizedBox(height: 22),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text('💡', style: TextStyle(fontSize: 10)),
              const SizedBox(width: 3),
              Text(
                'Key Insight',
                style: AppTypography.small.copyWith(
                  color: DetailAnalysisScreen.darkPurple,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            narrative.keyInsight,
            style: AppTypography.small.copyWith(
              color: DetailAnalysisScreen.darkPurple,
              fontSize: 10,
              height: 1.35,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ],
    );
  }

  /// Penanda dari mana teks penjelasan berasal. Tampil di build debug, dan di
  /// build profile/release bila dibangun dengan
  /// `--dart-define=SHOW_EXPLANATION_SOURCE=true`.
  Widget _buildSourceBadge(DecisionExplanation explanation) {
    final label = switch (explanation.source) {
      DecisionExplanationSource.template => 'saved template',
      DecisionExplanationSource.ai => 'AI',
      DecisionExplanationSource.prepared => 'local prepared text',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary20,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.primary40),
      ),
      child: Text(
        '${ExplanationSourceConfig.labelPrefix}$label',
        style: AppTypography.small.copyWith(
          color: AppColors.textSecondary,
          fontSize: 9,
        ),
      ),
    );
  }

  Widget _buildContributionRow(
    NarrativeContribution item,
    DecisionNarrative narrative,
  ) {
    final maxPoints = narrative.contributions.first.points;
    final fraction = maxPoints <= 0
        ? 0.0
        : (item.points / maxPoints).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          SizedBox(
            width: 88,
            child: Text(
              item.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.small.copyWith(
                color: DetailAnalysisScreen.darkPurple,
                fontSize: 11,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: fraction <= 0 ? 0.02 : fraction,
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: DetailAnalysisScreen.darkPurple,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 42,
            child: Text(
              item.points.toStringAsFixed(2),
              textAlign: TextAlign.right,
              style: AppTypography.small.copyWith(
                color: DetailAnalysisScreen.darkPurple,
                fontSize: 10,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComparisonButton(BuildContext context) {
    return SizedBox(
      width: 148,
      height: 42,
      child: Material(
        color: DetailAnalysisScreen.darkPurple,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onComparison ?? () => _openComparison(context),
          borderRadius: BorderRadius.circular(22),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.compare_arrows_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  'View Comparison',
                  style: AppTypography.buttonMedium.copyWith(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openComparison(BuildContext context) {
    Navigator.of(context).pushNamed(
      '/mf08-comparison',
      arguments: Mf08ComparisonArguments(
        category: category,
        subcategory: subcategory,
        choices: choices
            .map(
              (choice) =>
                  ComparisonChoice(name: choice.name, finalScore: choice.score),
            )
            .toList(),
      ),
    );
  }
}
