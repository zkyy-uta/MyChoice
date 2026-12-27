import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_result.dart';

/// Satu kontribusi kriteria untuk alternatif peringkat pertama.
class NarrativeContribution {
  const NarrativeContribution({
    required this.name,
    required this.points,
    required this.weightPercent,
    required this.normalized,
    this.raw,
  });

  final String name;

  /// Kontribusi terhadap skor akhir (0-100 skala SAW).
  final double points;
  final double weightPercent;
  final double normalized;
  final double? raw;
}

/// Perbandingan alternatif lain terhadap peringkat pertama.
class NarrativeComparison {
  const NarrativeComparison({
    required this.name,
    required this.score,
    required this.gap,
    required this.criterionName,
    required this.criterionGap,
  });

  final String name;
  final double score;
  final double gap;
  final String criterionName;
  final double criterionGap;
}

/// Penjelasan deterministik yang dihitung dari hasil SAW.
///
/// Semua angka di sini berasal dari [DecisionResult] (normalisasi, bobot, dan
/// kontribusi). Tidak ada nilai yang dikarang dan tidak ada panggilan AI.
class DecisionNarrative {
  const DecisionNarrative({
    required this.topName,
    required this.topScore,
    required this.runnerUpName,
    required this.runnerUpScore,
    required this.summary,
    required this.headToHead,
    required this.comparisons,
    required this.contributions,
    required this.keyInsight,
    required this.excludedNote,
  });

  final String topName;
  final double topScore;
  final String? runnerUpName;
  final double? runnerUpScore;
  final String summary;
  final String headToHead;
  final List<NarrativeComparison> comparisons;
  final List<NarrativeContribution> contributions;
  final String keyInsight;
  final String? excludedNote;

  static DecisionNarrative? build({
    required DecisionResult result,
    required Map<String, Criterion> criteriaMap,
    required Map<String, double> weights,
    DecisionMatrix? matrix,
    List<String> excludedCriteria = const [],
    bool indonesian = false,
  }) {
    if (result.ranking.isEmpty) return null;
    final top = result.ranking.first;
    final topBreakdown = result.getBreakdownForAlternative(top.alternative.id);
    if (topBreakdown == null) return null;

    final contributions = <NarrativeContribution>[];
    for (final entry in topBreakdown.criteria.entries) {
      final criterion = criteriaMap[entry.key];
      contributions.add(
        NarrativeContribution(
          name: criterion?.name ?? entry.key,
          points: entry.value.weighted * 100,
          weightPercent: entry.value.weight * 100,
          normalized: entry.value.normalized,
          raw: matrix?.getValue(top.alternative.id, entry.key),
        ),
      );
    }
    contributions.sort((a, b) => b.points.compareTo(a.points));

    final runnerUp = result.ranking.length > 1 ? result.ranking[1] : null;
    final noCriterion = indonesian ? 'tidak ada kriteria' : 'no criterion';
    final comparisons = <NarrativeComparison>[];
    String headToHead;

    if (runnerUp == null) {
      headToHead = indonesian
          ? 'Tidak ada opsi lain yang dinilai, jadi peringkat hanya berisi satu hasil.'
          : 'No other option was scored, so the ranking has one result.';
    } else {
      final runnerBreakdown = result.getBreakdownForAlternative(
        runnerUp.alternative.id,
      );
      final gap = top.compositeScore - runnerUp.compositeScore;

      var biggestGap = 0.0;
      var biggestCriterion = noCriterion;
      if (runnerBreakdown != null) {
        for (final entry in topBreakdown.criteria.entries) {
          final other = runnerBreakdown.criteria[entry.key];
          if (other == null) continue;
          final diff = (entry.value.weighted - other.weighted) * 100;
          if (diff > biggestGap) {
            biggestGap = diff;
            biggestCriterion =
                criteriaMap[entry.key]?.name ?? entry.key;
          }
        }
      }

      headToHead = indonesian
          ? '${runnerUp.alternative.name} berada di posisi kedua dengan '
                '${runnerUp.compositeScore.toStringAsFixed(2)}/100. '
                '${top.alternative.name} unggul ${gap.toStringAsFixed(2)} poin'
                '${biggestGap > 0 ? ', terutama dari $biggestCriterion (+${biggestGap.toStringAsFixed(2)} poin)' : ''}.'
          : '${runnerUp.alternative.name} is second at '
                '${runnerUp.compositeScore.toStringAsFixed(2)}/100. '
                '${top.alternative.name} leads by ${gap.toStringAsFixed(2)} points'
                '${biggestGap > 0 ? ', mostly from $biggestCriterion (+${biggestGap.toStringAsFixed(2)} points)' : ''}.';

      for (final ranked in result.ranking.skip(1)) {
        final breakdown = result.getBreakdownForAlternative(
          ranked.alternative.id,
        );
        var loss = 0.0;
        var lossCriterion = noCriterion;
        if (breakdown != null) {
          for (final entry in topBreakdown.criteria.entries) {
            final other = breakdown.criteria[entry.key];
            if (other == null) continue;
            final diff = (entry.value.weighted - other.weighted) * 100;
            if (diff > loss) {
              loss = diff;
              lossCriterion = criteriaMap[entry.key]?.name ?? entry.key;
            }
          }
        }
        comparisons.add(
          NarrativeComparison(
            name: ranked.alternative.name,
            score: ranked.compositeScore,
            gap: top.compositeScore - ranked.compositeScore,
            criterionName: lossCriterion,
            criterionGap: loss,
          ),
        );
      }
    }

    final strongest = contributions.isEmpty ? null : contributions.first;
    final summary = indonesian
        ? 'Perhitungan SAW memberi ${top.alternative.name} skor tertinggi, '
              '${top.compositeScore.toStringAsFixed(2)} dari 100. '
              'Kriteria benefit dinormalisasi sebagai nilai ÷ maksimum, dan '
              'kriteria cost sebagai minimum ÷ nilai. '
              '${strongest == null ? '' : 'Kontribusi terbesarnya adalah ${strongest.name} dengan ${strongest.points.toStringAsFixed(2)} poin pada bobot ${strongest.weightPercent.toStringAsFixed(0)}%.'}'
        : 'The SAW calculation gives ${top.alternative.name} the highest score, '
              '${top.compositeScore.toStringAsFixed(2)} out of 100. '
              'Benefit criteria are normalized as value ÷ maximum, and cost criteria '
              'as minimum ÷ value. '
              '${strongest == null ? '' : 'Its largest contribution is ${strongest.name} with ${strongest.points.toStringAsFixed(2)} points at a ${strongest.weightPercent.toStringAsFixed(0)}% weight.'}';

    String keyInsight;
    if (runnerUp != null) {
      final runnerBreakdown = result.getBreakdownForAlternative(
        runnerUp.alternative.id,
      );
      var bestGap = 0.0;
      String bestName = strongest?.name ??
          (indonesian ? 'kriteria berbobot' : 'the weighted criteria');
      double bestTopPoints = strongest?.points ?? 0;
      double bestOtherPoints = 0;
      double bestWeight = strongest?.weightPercent ?? 100;
      if (runnerBreakdown != null) {
        for (final entry in topBreakdown.criteria.entries) {
          final other = runnerBreakdown.criteria[entry.key];
          if (other == null) continue;
          final diff = (entry.value.weighted - other.weighted) * 100;
          if (diff > bestGap) {
            bestGap = diff;
            bestName = criteriaMap[entry.key]?.name ?? entry.key;
            bestTopPoints = entry.value.weighted * 100;
            bestOtherPoints = other.weighted * 100;
            bestWeight = entry.value.weight * 100;
          }
        }
      }
      if (bestGap > 0) {
        keyInsight = indonesian
            ? '$bestName adalah kriteria penentu: ${top.alternative.name} '
                  'mendapat ${bestTopPoints.toStringAsFixed(2)} poin dibanding '
                  '${bestOtherPoints.toStringAsFixed(2)} poin untuk '
                  '${runnerUp.alternative.name} '
                  '(bobot ${bestWeight.toStringAsFixed(0)}%).'
            : '$bestName is the decisive criterion: ${top.alternative.name} '
                  'gets ${bestTopPoints.toStringAsFixed(2)} points against '
                  '${bestOtherPoints.toStringAsFixed(2)} for '
                  '${runnerUp.alternative.name} '
                  '(weight ${bestWeight.toStringAsFixed(0)}%).';
      } else {
        keyInsight = indonesian
            ? 'Dua opsi teratas sangat dekat. Bobot yang Anda atur menjaga '
                  '${top.alternative.name} di depan meski tidak ada satu kriteria '
                  'pun yang menciptakan selisih besar.'
            : 'The top two options are close. The weights you set keep '
                  '${top.alternative.name} ahead even though no single criterion '
                  'creates a large gap.';
      }
    } else {
      keyInsight = strongest == null
          ? (indonesian
                ? 'Tidak ada kontribusi kriteria yang tersedia.'
                : 'No criterion contribution is available.')
          : indonesian
          ? '${strongest.name} memberi bobot terbesar pada hasil: '
                '${strongest.points.toStringAsFixed(2)} dari '
                '${top.compositeScore.toStringAsFixed(2)} poin.'
          : '${strongest.name} carries the most weight in the result: '
                '${strongest.points.toStringAsFixed(2)} of the '
                '${top.compositeScore.toStringAsFixed(2)} points.';
    }

    return DecisionNarrative(
      topName: top.alternative.name,
      topScore: top.compositeScore,
      runnerUpName: runnerUp?.alternative.name,
      runnerUpScore: runnerUp?.compositeScore,
      summary: summary,
      headToHead: headToHead,
      comparisons: comparisons,
      contributions: contributions,
      keyInsight: keyInsight,
      excludedNote: excludedCriteria.isEmpty
          ? null
          : indonesian
          ? 'Tidak dinilai (tidak ada angka yang sebanding): '
                '${excludedCriteria.join(', ')}.'
          : 'Not scored (no comparable number): '
                '${excludedCriteria.join(', ')}.',
    );
  }
}
