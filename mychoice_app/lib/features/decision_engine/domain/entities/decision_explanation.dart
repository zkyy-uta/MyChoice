import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';

/// Evidence for one criterion used to explain an alternative's SAW score.
class CriterionEvidence {
  final String criterionId;
  final String criterionName;
  final CriterionType type;
  final double rawValue;
  final double normalizedScore;
  final double weightPercentage;
  final double contributionPercentage;

  const CriterionEvidence({
    required this.criterionId,
    required this.criterionName,
    required this.type,
    required this.rawValue,
    required this.normalizedScore,
    required this.weightPercentage,
    required this.contributionPercentage,
  });
}

/// Data-grounded explanation of an alternative's rank and criterion trade-offs.
class DecisionExplanation {
  final String alternativeId;
  final int rank;
  final double score;
  final double scoreGapFromTop;
  final String summary;
  final List<CriterionEvidence> strengths;
  final List<CriterionEvidence> weaknesses;
  final List<CriterionEvidence> factors;

  const DecisionExplanation({
    required this.alternativeId,
    required this.rank,
    required this.score,
    required this.scoreGapFromTop,
    required this.summary,
    required this.strengths,
    required this.weaknesses,
    required this.factors,
  });
}
