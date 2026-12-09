/// Satu baris peringkat (nama alternatif + skor) di dalam hasil simulasi.
class WhatIfRankingEntry {
  const WhatIfRankingEntry({
    required this.rank,
    required this.name,
    required this.score,
  });

  final int rank;
  final String name;
  final double score;

  factory WhatIfRankingEntry.fromMap(Map<String, dynamic> map) {
    return WhatIfRankingEntry(
      rank: (map['rank'] as num?)?.toInt() ?? 0,
      name: (map['name'] as String?) ?? '',
      score: (map['score'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Hasil satu simulasi What-If yang tersimpan di server.
/// Dipakai di detail riwayat keputusan untuk membandingkan prioritas asli
/// dengan prioritas yang dicoba user.
class WhatIfSimulationResult {
  const WhatIfSimulationResult({
    required this.id,
    required this.createdAt,
    this.originalWeights = const {},
    this.simulatedWeights = const {},
    this.originalRanking = const [],
    this.simulatedRanking = const [],
  });

  final String id;
  final DateTime createdAt;
  final Map<String, double> originalWeights;
  final Map<String, double> simulatedWeights;
  final List<WhatIfRankingEntry> originalRanking;
  final List<WhatIfRankingEntry> simulatedRanking;

  factory WhatIfSimulationResult.fromMap(Map<String, dynamic> map) {
    return WhatIfSimulationResult(
      id: (map['id'] as String?) ?? '',
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
      originalWeights: _weights(map['original_weights']),
      simulatedWeights: _weights(map['simulated_weights']),
      originalRanking: _ranking(map['original_ranking']),
      simulatedRanking: _ranking(map['simulated_ranking']),
    );
  }

  static Map<String, double> _weights(dynamic value) {
    if (value is! Map) return const {};
    return value.map(
      (key, weight) => MapEntry(
        key.toString(),
        (weight as num?)?.toDouble() ?? 0,
      ),
    );
  }

  static List<WhatIfRankingEntry> _ranking(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map(
          (row) => WhatIfRankingEntry.fromMap(Map<String, dynamic>.from(row)),
        )
        .toList();
  }
}
