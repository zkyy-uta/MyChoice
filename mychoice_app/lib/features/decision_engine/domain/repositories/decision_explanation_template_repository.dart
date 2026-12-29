/// Akses template penjelasan yang disimpan di database.
abstract class DecisionExplanationTemplateRepository {
  /// Cari teks penjelasan untuk subkategori dan set prioritas yang sama.
  ///
  /// [prioritySignature] dibuat dari nama kriteria dan bobot yang sudah
  /// dinormalisasi, mis. `price=31.25|ram=25`. Urutannya selalu sama.
  /// Mengembalikan null bila tidak ada template yang cocok.
  Future<String?> findExplanation({
    required String subcategory,
    required String prioritySignature,
  });
}
