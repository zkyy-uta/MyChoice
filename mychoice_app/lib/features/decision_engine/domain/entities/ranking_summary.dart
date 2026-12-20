import 'package:mychoice_app/features/decision_engine/domain/entities/decision_result.dart';

/// Ranking output produced by the decision engine.
///
/// Contains ordered alternatives and the score gap to the top alternative.
class RankingSummary {
  final List<RankingEntry> entries;
  final double weightSum;

  const RankingSummary({required this.entries, required this.weightSum});

  RankingEntry? get top => entries.isEmpty ? null : entries.first;

  bool get hasTieAtTop {
    if (entries.length < 2) return false;
    return (entries[0].compositeScore - entries[1].compositeScore).abs() <=
        1e-9;
  }

  /// Build a ranking summary from a SAW calculation result.
  factory RankingSummary.fromResult(
    DecisionResult result, {
    required double weightSum,
  }) {
    final topScore = result.ranking.isEmpty
        ? 0.0
        : result.ranking.first.compositeScore;
    return RankingSummary(
      weightSum: weightSum,
      entries: [
        for (final ranked in result.ranking)
          RankingEntry(
            rank: ranked.rank,
            alternativeId: ranked.alternative.id,
            alternativeName: ranked.alternative.name,
            compositeScore: ranked.compositeScore,
            scoreGapFromTop: topScore - ranked.compositeScore,
          ),
      ],
    );
  }
}

/// One alternative in the ranking order.
class RankingEntry {
  final int rank;
  final String alternativeId;
  final String alternativeName;
  final double compositeScore;
  final double scoreGapFromTop;

  const RankingEntry({
    required this.rank,
    required this.alternativeId,
    required this.alternativeName,
    required this.compositeScore,
    required this.scoreGapFromTop,
  });
}
