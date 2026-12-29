/// Ringkasan penggunaan What-If Simulation milik user.
/// Semua angka berasal dari tabel `what_if_simulations`, bukan data contoh.
class WhatIfUsageSummary {
  const WhatIfUsageSummary({
    required this.totalRuns,
    required this.decisionCount,
    this.latestAt,
  });

  const WhatIfUsageSummary.empty()
    : totalRuns = 0,
      decisionCount = 0,
      latestAt = null;

  /// Jumlah simulasi yang selesai disimpan (punya hasil peringkat).
  final int totalRuns;

  /// Jumlah keputusan berbeda yang pernah memakai What-If.
  final int decisionCount;

  final DateTime? latestAt;
}
