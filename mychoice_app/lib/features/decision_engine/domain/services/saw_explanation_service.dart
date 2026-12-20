import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/calculation_breakdown.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_explanation.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_result.dart';

/// Produces explanations only from the matrix and calculated SAW evidence.
class SAWExplanationService {
  const SAWExplanationService._();

  static Map<String, DecisionExplanation> generate({
    required DecisionMatrix matrix,
    required List<RankedAlternative> ranking,
    required Map<String, CalculationBreakdown> breakdown,
    required Map<String, Criterion> criteriaMap,
  }) {
    if (ranking.isEmpty) return const {};

    final averageNormalizedScores = <String, double>{};
    for (final criterion in matrix.criteria) {
      final total = ranking.fold<double>(0, (sum, ranked) {
        return sum +
            breakdown[ranked.alternative.id]!
                .criteria[criterion.id]!
                .normalized;
      });
      averageNormalizedScores[criterion.id] = total / ranking.length;
    }

    final topScore = ranking.first.compositeScore;
    final explanations = <String, DecisionExplanation>{};
    for (final ranked in ranking) {
      final alternativeBreakdown = breakdown[ranked.alternative.id]!;
      final evidence =
          matrix.criteria.map((criterion) {
            final score = alternativeBreakdown.criteria[criterion.id]!;
            return CriterionEvidence(
              criterionId: criterion.id,
              criterionName: criteriaMap[criterion.id]!.name,
              type: criteriaMap[criterion.id]!.type,
              rawValue: matrix.getValue(ranked.alternative.id, criterion.id)!,
              normalizedScore: score.normalized,
              weightPercentage: score.weight * 100,
              contributionPercentage: score.weighted * 100,
            );
          }).toList()..sort(
            (a, b) =>
                b.contributionPercentage.compareTo(a.contributionPercentage),
          );

      final strengths = evidence
          .where(
            (item) =>
                item.normalizedScore >=
                averageNormalizedScores[item.criterionId]!,
          )
          .toList();
      final weaknesses = evidence
          .where(
            (item) =>
                item.normalizedScore <
                averageNormalizedScores[item.criterionId]!,
          )
          .toList();
      final scoreGap = topScore - ranked.compositeScore;
      final largestFactor = evidence.first;
      final summary = StringBuffer()
        ..write(
          '${ranked.alternative.name} ranked #${ranked.rank} with a SAW score of '
          '${ranked.compositeScore.toStringAsFixed(2)}.',
        );
      if (ranked.rank == 1) {
        summary.write(' It has the highest score among the alternatives.');
      } else {
        summary.write(
          ' It is ${scoreGap.toStringAsFixed(2)} points behind the top-ranked alternative.',
        );
      }
      summary.write(
        ' Its largest weighted contribution is ${largestFactor.criterionName} '
        '(${largestFactor.contributionPercentage.toStringAsFixed(2)} points '
        'at a ${largestFactor.weightPercentage.toStringAsFixed(1)}% weight).',
      );
      if (weaknesses.isNotEmpty) {
        summary.write(
          ' Its below-average normalized results are in '
          '${weaknesses.map((item) => item.criterionName).join(', ')}.',
        );
      }

      explanations[ranked.alternative.id] = DecisionExplanation(
        alternativeId: ranked.alternative.id,
        rank: ranked.rank,
        score: ranked.compositeScore,
        scoreGapFromTop: scoreGap,
        summary: summary.toString(),
        strengths: List.unmodifiable(strengths),
        weaknesses: List.unmodifiable(weaknesses),
        factors: List.unmodifiable(evidence),
      );
    }

    return Map.unmodifiable(explanations);
  }
}
