import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/calculation_breakdown.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_result.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/saw_configuration.dart';

/// Klien edge function `calculate-saw`.
///
/// Mengembalikan null bila function belum di-deploy, tidak bisa dihubungi,
/// atau menjawab dengan format yang salah. Pemanggil lalu memakai perhitungan
/// lokal dengan rumus yang sama.
class SawBackendClient {
  const SawBackendClient(this._client, {this.timeout = const Duration(seconds: 4)});

  final SupabaseClient _client;
  final Duration timeout;

  Future<DecisionResult?> calculate({
    required DecisionMatrix matrix,
    required Map<String, Criterion> criteriaMap,
    required Map<String, double> weights,
  }) async {
    final criteria = <Map<String, dynamic>>[
      for (final entry in weights.entries)
        if (criteriaMap[entry.key] != null)
          {
            'id': entry.key,
            'name': criteriaMap[entry.key]!.name,
            'type': criteriaMap[entry.key]!.type == CriterionType.cost
                ? 'cost'
                : 'benefit',
            'weight': entry.value,
          },
    ];
    if (criteria.isEmpty) return null;

    try {
      final response = await _client.functions
          .invoke(
            'calculate-saw',
            body: {
              'alternatives': [
                for (final alt in matrix.alternatives)
                  {
                    'id': alt.id,
                    'name': alt.name,
                    'values': {
                      for (final criterion in criteria)
                        criterion['id'] as String:
                            matrix.getValue(alt.id, criterion['id'] as String) ??
                                0,
                    },
                  },
              ],
              'criteria': criteria,
            },
          )
          .timeout(timeout);

      if (response.status != 200 || response.data is! Map) return null;
      final data = Map<String, dynamic>.from(response.data as Map);
      return _parse(data, matrix);
    } catch (_) {
      return null;
    }
  }

  DecisionResult? _parse(Map<String, dynamic> data, DecisionMatrix matrix) {
    final rawRanking = data['ranking'];
    final rawBreakdown = data['breakdown'];
    if (rawRanking is! List || rawBreakdown is! List) return null;

    final alternativesById = {
      for (final alt in matrix.alternatives) alt.id: alt,
    };

    final ranking = <RankedAlternative>[];
    for (final raw in rawRanking) {
      if (raw is! Map) return null;
      final id = raw['alternative_id']?.toString();
      final alt = id == null ? null : alternativesById[id];
      final score = (raw['score'] as num?)?.toDouble();
      final rank = (raw['rank'] as num?)?.toInt();
      if (alt == null || score == null || rank == null) return null;
      ranking.add(
        RankedAlternative(
          rank: rank,
          alternative: alt,
          compositeScore: score,
        ),
      );
    }

    final breakdown = <String, CalculationBreakdown>{};
    for (final raw in rawBreakdown) {
      if (raw is! Map) return null;
      final id = raw['alternative_id']?.toString();
      final alt = id == null ? null : alternativesById[id];
      final score = (raw['score'] as num?)?.toDouble();
      final rows = raw['criteria'];
      if (alt == null || score == null || rows is! List) return null;

      final criteria = <String, NormalizedScore>{};
      for (final row in rows) {
        if (row is! Map) continue;
        final criterionId = row['criterion_id']?.toString();
        final normalized = (row['normalized'] as num?)?.toDouble();
        final weight = (row['weight'] as num?)?.toDouble();
        final weighted = (row['weighted'] as num?)?.toDouble();
        if (criterionId == null ||
            normalized == null ||
            weight == null ||
            weighted == null) {
          continue;
        }
        criteria[criterionId] = NormalizedScore(
          normalized: normalized,
          weight: weight / 100,
          weighted: weighted,
        );
      }
      breakdown[alt.id] = CalculationBreakdown(
        alternativeId: alt.id,
        criteria: criteria,
        compositeScore: score,
      );
    }

    if (ranking.isEmpty || breakdown.isEmpty) return null;

    return DecisionResult(
      ranking: ranking,
      breakdown: breakdown,
      algorithmVersion:
          data['algorithm_version']?.toString() ?? 'saw-linear-max-min-1.0',
      calculatedAt:
          DateTime.tryParse(data['calculated_at']?.toString() ?? '') ??
              DateTime.now(),
      config: SAWConfiguration.defaultConfig(),
    );
  }
}
