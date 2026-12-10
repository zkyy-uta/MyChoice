import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/what_if_quota.dart';
import '../../domain/entities/what_if_simulation_result.dart';
import '../../domain/repositories/what_if_usage_repository.dart';

/// Kuota What-If dihitung di server lewat RPC, sehingga batas Basic (1x) dan
/// Premium (3x) tidak bisa dilewati dari aplikasi. Hasil simulasi juga
/// disimpan agar bisa ditampilkan di detail riwayat keputusan.
class SupabaseWhatIfUsageRepository implements WhatIfUsageRepository {
  SupabaseWhatIfUsageRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<WhatIfQuota> getQuota(String decisionKey) async {
    final response = await _client.rpc(
      'get_user_what_if_quota',
      params: {'p_decision_key': decisionKey},
    );
    if (response is! Map) {
      throw const FormatException('Respons kuota What-If tidak valid.');
    }
    return WhatIfQuota.fromMap(Map<String, dynamic>.from(response));
  }

  @override
  Future<WhatIfQuota> reserveSimulation(String decisionKey) async {
    final response = await _client.rpc(
      'reserve_user_what_if_simulation',
      params: {'p_decision_key': decisionKey},
    );
    if (response is! Map) {
      throw const FormatException('Respons kuota What-If tidak valid.');
    }
    return WhatIfQuota.fromMap(Map<String, dynamic>.from(response));
  }

  @override
  Future<void> saveSimulationResult({
    required String simulationId,
    required Map<String, double> originalWeights,
    required Map<String, double> simulatedWeights,
    required List<Map<String, dynamic>> originalRanking,
    required List<Map<String, dynamic>> simulatedRanking,
  }) async {
    await _client.rpc(
      'save_user_what_if_result',
      params: {
        'p_simulation_id': simulationId,
        'p_original_weights': originalWeights,
        'p_simulated_weights': simulatedWeights,
        'p_original_ranking': originalRanking,
        'p_simulated_ranking': simulatedRanking,
      },
    );
  }

  @override
  Future<void> linkSimulationsToDecision({
    required String decisionKey,
    required String decisionHistoryId,
  }) async {
    await _client.rpc(
      'link_user_what_if_simulations',
      params: {
        'p_decision_key': decisionKey,
        'p_decision_history_id': decisionHistoryId,
      },
    );
  }

  @override
  Future<List<WhatIfSimulationResult>> getResultsForDecision(
    String decisionHistoryId,
  ) async {
    final response = await _client.rpc(
      'get_user_what_if_results',
      params: {'p_decision_history_id': decisionHistoryId},
    );
    if (response is! List) {
      throw const FormatException('Respons hasil What-If tidak valid.');
    }
    return response
        .whereType<Map>()
        .map(
          (row) =>
              WhatIfSimulationResult.fromMap(Map<String, dynamic>.from(row)),
        )
        .toList();
  }
}
