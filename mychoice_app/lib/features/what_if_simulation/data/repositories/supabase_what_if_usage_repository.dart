import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/what_if_quota.dart';
import '../../domain/entities/what_if_simulation_result.dart';
import '../../domain/entities/what_if_usage_summary.dart';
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
      throw const FormatException('Invalid What-If quota response.');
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
      throw const FormatException('Invalid What-If quota response.');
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
      throw const FormatException('Invalid What-If result response.');
    }
    return response
        .whereType<Map>()
        .map(
          (row) =>
              WhatIfSimulationResult.fromMap(Map<String, dynamic>.from(row)),
        )
        .toList();
  }

  /// Hitung pemakaian What-If langsung dari tabel `what_if_simulations`.
  /// Hanya baris yang sudah punya hasil peringkat yang dihitung sebagai
  /// simulasi selesai, sehingga angka yang tampil adalah data nyata.
  @override
  Future<WhatIfUsageSummary> getUsageSummary() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return const WhatIfUsageSummary.empty();

    final rows = await _client
        .from('what_if_simulations')
        .select(
          'id, decision_key, decision_history_id, simulated_ranking, created_at',
        )
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    var totalRuns = 0;
    final decisions = <String>{};
    DateTime? latestAt;
    for (final row in rows) {
      final ranking = row['simulated_ranking'];
      if (ranking == null) continue;
      if (ranking is List && ranking.isEmpty) continue;
      totalRuns++;
      final decisionId =
          row['decision_history_id']?.toString() ??
          row['decision_key']?.toString() ??
          row['id'].toString();
      decisions.add(decisionId);
      final createdAt = DateTime.tryParse(
        row['created_at']?.toString() ?? '',
      );
      if (createdAt != null &&
          (latestAt == null || createdAt.isAfter(latestAt))) {
        latestAt = createdAt;
      }
    }

    return WhatIfUsageSummary(
      totalRuns: totalRuns,
      decisionCount: decisions.length,
      latestAt: latestAt,
    );
  }
}
