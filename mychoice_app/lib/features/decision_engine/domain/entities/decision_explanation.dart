/// Sumber teks penjelasan hasil keputusan.
enum DecisionExplanationSource {
  /// Teks dari template database yang cocok dengan set prioritas pengguna.
  template,

  /// Teks dari AI, dipanggil otomatis setelah hasil SAW siap.
  ai,

  /// Teks deterministik dari angka SAW, tanpa AI dan tanpa token.
  prepared,
}

/// Status penjelasan untuk layar hasil: teks yang sudah siap atau masih
/// disiapkan. Dipakai supaya layar Detailed Analysis ikut berubah saat
/// template/AI selesai, tanpa memanggil ulang AI.
class DecisionExplanationState {
  const DecisionExplanationState({this.explanation, this.loading = false});

  final DecisionExplanation? explanation;
  final bool loading;
}

/// Penjelasan hasil SAW beserta sumbernya.
class DecisionExplanation {
  const DecisionExplanation({required this.text, required this.source});

  final String text;
  final DecisionExplanationSource source;
}
