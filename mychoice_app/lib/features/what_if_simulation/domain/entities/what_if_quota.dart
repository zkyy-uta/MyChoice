/// Sisa kuota What-If Simulation untuk satu keputusan.
/// Basic: 1 simulasi, Premium: 3 simulasi.
class WhatIfQuota {
  const WhatIfQuota({
    required this.allowed,
    required this.used,
    required this.limit,
    required this.remaining,
    this.plan = 'basic',
    this.simulationId,
  });

  final bool allowed;
  final int used;
  final int limit;
  final int remaining;

  /// Plan efektif menurut server: 'basic', 'premium', atau 'admin'.
  final String plan;

  /// ID baris simulasi yang baru dipakai (hanya saat reserve berhasil).
  final String? simulationId;

  bool get isPremium => plan == 'premium' || plan == 'admin';

  factory WhatIfQuota.fromMap(Map<String, dynamic> map) {
    return WhatIfQuota(
      allowed: map['allowed'] == true,
      used: (map['used'] as num?)?.toInt() ?? 0,
      limit: (map['limit'] as num?)?.toInt() ?? 0,
      remaining: (map['remaining'] as num?)?.toInt() ?? 0,
      plan: (map['plan'] as String?) ?? 'basic',
      simulationId: map['simulation_id'] as String?,
    );
  }
}
