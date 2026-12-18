import '../entities/what_if_quota.dart';
import '../entities/what_if_simulation_result.dart';
import '../entities/what_if_usage_summary.dart';

/// Mengatur kuota What-If Simulation per keputusan (Basic 1x, Premium 3x)
/// dan menyimpan hasil simulasi untuk detail riwayat keputusan.
abstract class WhatIfUsageRepository {
  /// Sisa kuota tanpa memakai jatah.
  Future<WhatIfQuota> getQuota(String decisionKey);

  /// Pakai satu jatah simulasi. `allowed` bernilai false bila kuota habis.
  Future<WhatIfQuota> reserveSimulation(String decisionKey);

  /// Simpan bobot dan peringkat hasil simulasi setelah perhitungan selesai.
  Future<void> saveSimulationResult({
    required String simulationId,
    required Map<String, double> originalWeights,
    required Map<String, double> simulatedWeights,
    required List<Map<String, dynamic>> originalRanking,
    required List<Map<String, dynamic>> simulatedRanking,
  });

  /// Tautkan semua simulasi untuk [decisionKey] ke riwayat keputusan.
  Future<void> linkSimulationsToDecision({
    required String decisionKey,
    required String decisionHistoryId,
  });

  /// Ambil hasil What-If milik satu riwayat keputusan.
  Future<List<WhatIfSimulationResult>> getResultsForDecision(
    String decisionHistoryId,
  );

  /// Ringkasan penggunaan What-If milik user yang sedang login.
  Future<WhatIfUsageSummary> getUsageSummary();
}
