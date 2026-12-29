import '../../../alternative_management/domain/entities/alternative.dart';
import '../../../criteria_selection/domain/entities/criterion.dart';
import '../../../decision_engine/domain/entities/calculation_breakdown.dart';
import '../../../decision_engine/domain/entities/decision_matrix.dart';
import '../../../decision_engine/domain/entities/decision_result.dart';
import '../../../decision_engine/domain/entities/saw_configuration.dart';

/// Data keputusan lengkap yang disimpan bersama riwayat keputusan.
/// Dipakai untuk membuka kembali hasil asli tanpa menghitung ulang.
class SavedDecisionData {
  const SavedDecisionData({
    required this.category,
    required this.subcategory,
    required this.priorities,
    required this.result,
    required this.matrix,
    required this.criteriaMap,
    required this.weights,
    required this.excludedCriteria,
    this.decisionKey,
    this.analysisNote,
  });

  final String category;
  final String subcategory;
  final Map<String, dynamic> priorities;
  final DecisionResult result;
  final DecisionMatrix matrix;
  final Map<String, Criterion> criteriaMap;
  final Map<String, double> weights;
  final List<String> excludedCriteria;
  final String? decisionKey;
  final String? analysisNote;
}

/// Codec JSON untuk [SavedDecisionData]. Semua data disimpan di kolom
/// `decision_histories.result_payload` sehingga hasil lama bisa ditampilkan
/// kembali apa adanya.
class SavedDecisionCodec {
  const SavedDecisionCodec._();

  static Map<String, dynamic> encode(SavedDecisionData data) {
    return {
      'version': 1,
      'category': data.category,
      'subcategory': data.subcategory,
      'priorities': data.priorities,
      'weights': data.weights,
      'excluded_criteria': data.excludedCriteria,
      if (data.decisionKey != null) 'decision_key': data.decisionKey,
      if (data.analysisNote != null) 'analysis_note': data.analysisNote,
      'criteria': data.matrix.criteria
          .map(
            (criterion) => {
              'id': criterion.id,
              'name': criterion.name,
              'type': criterion.type.name,
              'source': criterion.source,
            },
          )
          .toList(),
      'alternatives': data.matrix.alternatives
          .map(
            (alternative) => {
              'id': alternative.id,
              'name': alternative.name,
              'source': alternative.source,
              'catalog_id': alternative.catalogId,
              'specs': alternative.specs,
            },
          )
          .toList(),
      'values': data.matrix.values,
      'ranking': data.result.ranking
          .map(
            (ranked) => {
              'rank': ranked.rank,
              'alternative_id': ranked.alternative.id,
              'score': ranked.compositeScore,
            },
          )
          .toList(),
      'breakdown': {
        for (final entry in data.result.breakdown.entries)
          entry.key: {
            'alternative_id': entry.value.alternativeId,
            'composite_score': entry.value.compositeScore,
            'criteria': {
              for (final score in entry.value.criteria.entries)
                score.key: {
                  'normalized': score.value.normalized,
                  'weight': score.value.weight,
                  'weighted': score.value.weighted,
                },
            },
          },
      },
      'algorithm_version': data.result.algorithmVersion,
      'calculated_at': data.result.calculatedAt.toIso8601String(),
      'config': {
        'version': data.result.config.version,
        'tolerance_threshold': data.result.config.toleranceThreshold,
        'timestamp': data.result.config.timestamp.toIso8601String(),
      },
    };
  }

  static SavedDecisionData? decode(Map<String, dynamic>? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final category = raw['category']?.toString() ?? 'Technology';
      final subcategory = raw['subcategory']?.toString() ?? 'Decision';

      final criteria = <Criterion>[];
      final criteriaList = raw['criteria'];
      if (criteriaList is List) {
        for (final row in criteriaList) {
          if (row is! Map) continue;
          final map = Map<String, dynamic>.from(row);
          final id = map['id']?.toString();
          final name = map['name']?.toString();
          if (id == null || name == null) continue;
          criteria.add(
            Criterion(
              id: id,
              name: name,
              type: map['type'] == 'cost'
                  ? CriterionType.cost
                  : CriterionType.benefit,
              source: map['source']?.toString() ?? 'suggested',
            ),
          );
        }
      }
      if (criteria.isEmpty) return null;

      final alternatives = <Alternative>[];
      final alternativesList = raw['alternatives'];
      if (alternativesList is List) {
        for (final row in alternativesList) {
          if (row is! Map) continue;
          final map = Map<String, dynamic>.from(row);
          final id = map['id']?.toString();
          final name = map['name']?.toString();
          if (id == null || name == null) continue;
          alternatives.add(
            Alternative(
              id: id,
              name: name,
              source: map['source']?.toString() ?? 'catalog',
              catalogId: map['catalog_id']?.toString(),
              specs: map['specs'] is Map
                  ? Map<String, dynamic>.from(map['specs'] as Map)
                  : null,
            ),
          );
        }
      }
      if (alternatives.isEmpty) return null;

      final values = <String, Map<String, double>>{};
      final rawValues = raw['values'];
      if (rawValues is Map) {
        for (final altEntry in rawValues.entries) {
          final cellMap = altEntry.value;
          if (cellMap is! Map) continue;
          final cells = <String, double>{};
          for (final cell in cellMap.entries) {
            final value = cell.value;
            if (value is num) cells[cell.key.toString()] = value.toDouble();
          }
          values[altEntry.key.toString()] = cells;
        }
      }

      final matrix = DecisionMatrix(
        alternatives: alternatives,
        criteria: criteria,
        values: values,
      );

      final altById = {for (final alt in alternatives) alt.id: alt};
      final ranking = <RankedAlternative>[];
      final rankingList = raw['ranking'];
      if (rankingList is List) {
        for (var index = 0; index < rankingList.length; index++) {
          final row = rankingList[index];
          if (row is! Map) continue;
          final map = Map<String, dynamic>.from(row);
          final altId = map['alternative_id']?.toString();
          final alternative = altById[altId];
          if (alternative == null) continue;
          final score = map['score'];
          ranking.add(
            RankedAlternative(
              rank: (map['rank'] as num?)?.toInt() ?? index + 1,
              alternative: alternative,
              compositeScore: score is num ? score.toDouble() : 0,
            ),
          );
        }
      }
      if (ranking.isEmpty) return null;

      final breakdown = <String, CalculationBreakdown>{};
      final rawBreakdown = raw['breakdown'];
      if (rawBreakdown is Map) {
        for (final entry in rawBreakdown.entries) {
          final value = entry.value;
          if (value is! Map) continue;
          final map = Map<String, dynamic>.from(value);
          final scoreMap = <String, NormalizedScore>{};
          final rawCriteria = map['criteria'];
          if (rawCriteria is Map) {
            for (final scoreEntry in rawCriteria.entries) {
              final scoreValue = scoreEntry.value;
              if (scoreValue is! Map) continue;
              final score = Map<String, dynamic>.from(scoreValue);
              double number(String key) {
                final field = score[key];
                return field is num ? field.toDouble() : 0;
              }

              scoreMap[scoreEntry.key.toString()] = NormalizedScore(
                normalized: number('normalized'),
                weight: number('weight'),
                weighted: number('weighted'),
              );
            }
          }
          breakdown[entry.key.toString()] = CalculationBreakdown(
            alternativeId:
                map['alternative_id']?.toString() ?? entry.key.toString(),
            criteria: scoreMap,
            compositeScore: (map['composite_score'] as num?)?.toDouble() ?? 0,
          );
        }
      }

      final rawConfig = raw['config'];
      final configMap = rawConfig is Map
          ? Map<String, dynamic>.from(rawConfig)
          : const <String, dynamic>{};
      final config = SAWConfiguration(
        version: configMap['version']?.toString() ?? '1.0',
        toleranceThreshold:
            (configMap['tolerance_threshold'] as num?)?.toDouble() ?? 0.001,
        timestamp:
            DateTime.tryParse(configMap['timestamp']?.toString() ?? '') ??
            DateTime.now(),
      );

      final result = DecisionResult(
        ranking: ranking,
        breakdown: breakdown,
        algorithmVersion: raw['algorithm_version']?.toString() ?? '1.0',
        calculatedAt:
            DateTime.tryParse(raw['calculated_at']?.toString() ?? '') ??
            DateTime.now(),
        config: config,
      );

      final weights = <String, double>{};
      final rawWeights = raw['weights'];
      if (rawWeights is Map) {
        for (final entry in rawWeights.entries) {
          final value = entry.value;
          if (value is num) weights[entry.key.toString()] = value.toDouble();
        }
      }

      final priorities = <String, dynamic>{};
      final rawPriorities = raw['priorities'];
      if (rawPriorities is Map) {
        priorities.addAll(Map<String, dynamic>.from(rawPriorities));
      }

      final excludedCriteria = <String>[];
      final rawExcluded = raw['excluded_criteria'];
      if (rawExcluded is List) {
        excludedCriteria.addAll(rawExcluded.map((value) => value.toString()));
      }

      return SavedDecisionData(
        category: category,
        subcategory: subcategory,
        priorities: priorities,
        result: result,
        matrix: matrix,
        criteriaMap: {for (final criterion in criteria) criterion.id: criterion},
        weights: weights,
        excludedCriteria: excludedCriteria,
        decisionKey: raw['decision_key']?.toString(),
        analysisNote: raw['analysis_note']?.toString(),
      );
    } catch (_) {
      return null;
    }
  }
}
