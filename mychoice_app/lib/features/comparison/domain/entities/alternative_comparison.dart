import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';

/// Comparison data for one criterion across all alternatives.
class CriterionComparison {
  final String criterionId;
  final String criterionName;
  final CriterionType type;
  final double weightPercentage; // 0-100
  final Map<String, double> rawValues;
  final Map<String, double> normalizedValues;
  final Map<String, double> weightedValues;

  /// Alternative IDs ordered from best to worst for this criterion.
  final List<String> orderedAlternativeIds;

  /// All alternative IDs tied for the best normalized value.
  final List<String> bestAlternativeIds;

  const CriterionComparison({
    required this.criterionId,
    required this.criterionName,
    required this.type,
    required this.weightPercentage,
    required this.rawValues,
    required this.normalizedValues,
    required this.weightedValues,
    required this.orderedAlternativeIds,
    required this.bestAlternativeIds,
  });

  String? get bestAlternativeId =>
      bestAlternativeIds.isEmpty ? null : bestAlternativeIds.first;
}

/// Ranked alternative entry used in a comparison.
class AlternativeComparisonEntry {
  final String alternativeId;
  final String alternativeName;
  final int rank;
  final double compositeScore;
  final double scoreGapFromTop;
  final int rankGapFromTop;

  const AlternativeComparisonEntry({
    required this.alternativeId,
    required this.alternativeName,
    required this.rank,
    required this.compositeScore,
    required this.scoreGapFromTop,
    required this.rankGapFromTop,
  });
}

/// Head-to-head comparison between two alternatives.
class PairwiseComparison {
  final String firstAlternativeId;
  final String secondAlternativeId;
  final String? betterAlternativeId;
  final double firstScore;
  final double secondScore;
  final double scoreGap;

  /// Criterion ID → winner alternative ID (only for non-tied criteria).
  final Map<String, String> criterionWinners;

  /// Criteria where both alternatives have the same weighted contribution.
  final List<String> tiedCriterionIds;

  const PairwiseComparison({
    required this.firstAlternativeId,
    required this.secondAlternativeId,
    required this.betterAlternativeId,
    required this.firstScore,
    required this.secondScore,
    required this.scoreGap,
    required this.criterionWinners,
    required this.tiedCriterionIds,
  });
}

/// Complete comparison result for all alternatives and criteria.
class AlternativeComparisonResult {
  final List<AlternativeComparisonEntry> ranking;
  final List<CriterionComparison> criteria;
  final List<PairwiseComparison> pairwise;
  final String? winnerAlternativeId;
  final bool hasTieAtTop;
  final String algorithmVersion;
  final DateTime calculatedAt;

  const AlternativeComparisonResult({
    required this.ranking,
    required this.criteria,
    required this.pairwise,
    required this.winnerAlternativeId,
    required this.hasTieAtTop,
    required this.algorithmVersion,
    required this.calculatedAt,
  });

  CriterionComparison? criterionById(String criterionId) {
    for (final criterion in criteria) {
      if (criterion.criterionId == criterionId) return criterion;
    }
    return null;
  }

  PairwiseComparison? pairwiseBetween(String firstId, String secondId) {
    for (final pair in pairwise) {
      final matchesForward =
          pair.firstAlternativeId == firstId &&
          pair.secondAlternativeId == secondId;
      final matchesReverse =
          pair.firstAlternativeId == secondId &&
          pair.secondAlternativeId == firstId;
      if (matchesForward || matchesReverse) return pair;
    }
    return null;
  }
}
