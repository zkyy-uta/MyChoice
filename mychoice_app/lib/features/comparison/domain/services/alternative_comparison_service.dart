import 'package:mychoice_app/features/comparison/domain/entities/alternative_comparison.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_result.dart';

/// Builds comparison data (best per criterion and pairwise deltas) from a
/// completed SAW calculation result. Pure and deterministic.
class AlternativeComparisonService {
  const AlternativeComparisonService._();

  static const double _epsilon = 1e-9;

  static AlternativeComparisonResult build({
    required DecisionResult result,
    required DecisionMatrix matrix,
    required Map<String, Criterion> criteriaMap,
  }) {
    if (result.ranking.isEmpty) {
      throw ArgumentError('No ranking available for comparison');
    }

    final criteria = <CriterionComparison>[];
    for (final criterion in matrix.criteria) {
      final definition = criteriaMap[criterion.id];
      if (definition == null) {
        throw ArgumentError('Missing definition for criterion ${criterion.id}');
      }
      criteria.add(
        _buildCriterionComparison(
          criterion: definition,
          matrix: matrix,
          result: result,
        ),
      );
    }

    final topScore = result.ranking.first.compositeScore;
    final entries = <AlternativeComparisonEntry>[
      for (final ranked in result.ranking)
        AlternativeComparisonEntry(
          alternativeId: ranked.alternative.id,
          alternativeName: ranked.alternative.name,
          rank: ranked.rank,
          compositeScore: ranked.compositeScore,
          scoreGapFromTop: topScore - ranked.compositeScore,
          rankGapFromTop: ranked.rank - 1,
        ),
    ];

    final pairwise = <PairwiseComparison>[];
    for (var i = 0; i < result.ranking.length; i++) {
      for (var j = i + 1; j < result.ranking.length; j++) {
        pairwise.add(
          _buildPairwise(
            first: result.ranking[i],
            second: result.ranking[j],
            criteria: criteria,
            result: result,
          ),
        );
      }
    }

    final hasTieAtTop =
        result.ranking.length > 1 &&
        (result.ranking[0].compositeScore - result.ranking[1].compositeScore)
                .abs() <=
            _epsilon;

    return AlternativeComparisonResult(
      ranking: List.unmodifiable(entries),
      criteria: List.unmodifiable(criteria),
      pairwise: List.unmodifiable(pairwise),
      winnerAlternativeId: hasTieAtTop
          ? null
          : result.ranking.first.alternative.id,
      hasTieAtTop: hasTieAtTop,
      algorithmVersion: result.algorithmVersion,
      calculatedAt: result.calculatedAt,
    );
  }

  static CriterionComparison _buildCriterionComparison({
    required Criterion criterion,
    required DecisionMatrix matrix,
    required DecisionResult result,
  }) {
    final rawValues = <String, double>{};
    final normalizedValues = <String, double>{};
    final weightedValues = <String, double>{};
    var weightPercentage = 0.0;
    var hasWeight = false;

    for (final ranked in result.ranking) {
      final altId = ranked.alternative.id;
      final raw = matrix.getValue(altId, criterion.id);
      final breakdown = result.getBreakdownForAlternative(altId);
      final score = breakdown?.criteria[criterion.id];
      if (raw == null || score == null) {
        throw ArgumentError(
          'Missing calculation data for $altId/${criterion.id}',
        );
      }
      rawValues[altId] = raw;
      normalizedValues[altId] = score.normalized;
      weightedValues[altId] = score.weighted;
      if (!hasWeight) {
        weightPercentage = score.weight * 100;
        hasWeight = true;
      }
    }

    // Order from best to worst; ties keep ranking order (deterministic).
    final orderedIds = result.ranking
        .map((ranked) => ranked.alternative.id)
        .toList();
    orderedIds.sort((a, b) {
      final comparison = (normalizedValues[b] ?? 0).compareTo(
        normalizedValues[a] ?? 0,
      );
      if (comparison != 0) return comparison;
      final rankA = result.ranking
          .firstWhere((r) => r.alternative.id == a)
          .rank;
      final rankB = result.ranking
          .firstWhere((r) => r.alternative.id == b)
          .rank;
      return rankA.compareTo(rankB);
    });

    final bestScore = normalizedValues[orderedIds.first] ?? 0;
    final bestAlternativeIds = [
      for (final id in orderedIds)
        if (((normalizedValues[id] ?? 0) - bestScore).abs() <= _epsilon) id,
    ];

    return CriterionComparison(
      criterionId: criterion.id,
      criterionName: criterion.name,
      type: criterion.type,
      weightPercentage: weightPercentage,
      rawValues: Map.unmodifiable(rawValues),
      normalizedValues: Map.unmodifiable(normalizedValues),
      weightedValues: Map.unmodifiable(weightedValues),
      orderedAlternativeIds: List.unmodifiable(orderedIds),
      bestAlternativeIds: List.unmodifiable(bestAlternativeIds),
    );
  }

  static PairwiseComparison _buildPairwise({
    required RankedAlternative first,
    required RankedAlternative second,
    required List<CriterionComparison> criteria,
    required DecisionResult result,
  }) {
    final firstId = first.alternative.id;
    final secondId = second.alternative.id;
    final firstBreakdown = result.getBreakdownForAlternative(firstId)!;
    final secondBreakdown = result.getBreakdownForAlternative(secondId)!;

    final winners = <String, String>{};
    final tied = <String>[];
    for (final criterion in criteria) {
      final firstContribution =
          firstBreakdown.criteria[criterion.criterionId]?.weighted ?? 0;
      final secondContribution =
          secondBreakdown.criteria[criterion.criterionId]?.weighted ?? 0;
      final diff = firstContribution - secondContribution;
      if (diff.abs() <= _epsilon) {
        tied.add(criterion.criterionId);
      } else {
        winners[criterion.criterionId] = diff > 0 ? firstId : secondId;
      }
    }

    final scoreDiff = first.compositeScore - second.compositeScore;
    String? betterId;
    if (scoreDiff.abs() > _epsilon) {
      betterId = scoreDiff > 0 ? firstId : secondId;
    }

    return PairwiseComparison(
      firstAlternativeId: firstId,
      secondAlternativeId: secondId,
      betterAlternativeId: betterId,
      firstScore: first.compositeScore,
      secondScore: second.compositeScore,
      scoreGap: scoreDiff.abs(),
      criterionWinners: Map.unmodifiable(winners),
      tiedCriterionIds: List.unmodifiable(tied),
    );
  }
}
