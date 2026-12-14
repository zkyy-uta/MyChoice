/// Satu baris tabel `criteria`: kriteria milik sebuah subkategori katalog.
class KatalogCriterion {
  const KatalogCriterion({
    required this.name,
    this.attributeKey,
    this.isCost = false,
  });

  /// Nama kriteria yang ditampilkan ke pengguna, mis. `Battery life`.
  final String name;

  /// Kunci nilai di `catalog_options.atribut`, mis. `battery`.
  final String? attributeKey;

  /// True bila nilai yang lebih kecil lebih baik (harga, durasi, berat).
  final bool isCost;

  @override
  String toString() => 'KatalogCriterion($name, $attributeKey, cost: $isCost)';
}
