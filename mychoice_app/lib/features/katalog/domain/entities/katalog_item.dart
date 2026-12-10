/// Entitas domain untuk item katalog / barang (tabel pilihan_katalog di Supabase).
class KatalogItem {
  const KatalogItem({
    required this.id,
    required this.idSubKategori,
    required this.namaSubKategori,
    required this.namaKategori,
    required this.namaPilihan,
    this.harga,
    this.spesifikasi,
    this.rating,
    this.atribut = const {},
    this.mataUang,
    this.sumberUrl,
    this.lisensiData,
    this.brand,
    this.releaseYear,
    this.sourceMarketplace,
    this.sourceStoreName,
    this.sourceProductUrl,
    this.priceCheckedAt,
    this.priceVerificationStatus,
    this.priceNote,
  });

  final String id; // id_pilihan_katalog
  final int idSubKategori;
  final String namaSubKategori;
  final String namaKategori;
  final String namaPilihan;
  final double? harga;
  final String? spesifikasi;
  final double? rating;
  final Map<String, dynamic> atribut;
  final String? mataUang;
  final String? sumberUrl;
  final String? lisensiData;
  final String? brand;
  final int? releaseYear;
  final String? sourceMarketplace;
  final String? sourceStoreName;
  final String? sourceProductUrl;
  final DateTime? priceCheckedAt;

  /// `verified` bila harga dibaca dari halaman produk official store merek,
  /// `unverified` bila angka masih estimasi katalog.
  final String? priceVerificationStatus;

  /// Catatan verifikasi, mis. varian resmi yang dipakai sebagai acuan harga.
  final String? priceNote;

  /// True ketika harga sudah diambil dari official store (bukan harga seed).
  /// Baris lama tanpa kolom status tetap dianggap terverifikasi bila punya
  /// `price_checked_at`.
  bool get hasVerifiedPrice {
    if (harga == null) return false;
    final status = priceVerificationStatus;
    if (status == null) return priceCheckedAt != null;
    return status == 'verified' && priceCheckedAt != null;
  }

  /// True ketika ada angka harga tetapi belum diverifikasi ke official store.
  bool get isPriceUnverified => harga != null && !hasVerifiedPrice;

  /// Label sumber ringkas, mis. "Shopee · adidas Official Store".
  String? get sourceLabel {
    final parts = [
      if ((sourceMarketplace ?? '').trim().isNotEmpty)
        sourceMarketplace!.trim(),
      if ((sourceStoreName ?? '').trim().isNotEmpty) sourceStoreName!.trim(),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  factory KatalogItem.fromMap(Map<String, dynamic> m) {
    final rawAtribut = m['atribut'];
    return KatalogItem(
      id: m['id_pilihan_katalog'] as String,
      idSubKategori: (m['id_sub_kategori'] as num).toInt(),
      namaSubKategori: (m['nama_sub_kategori'] ?? '') as String,
      namaKategori: (m['nama_kategori'] ?? '') as String,
      namaPilihan: m['nama_pilihan'] as String,
      harga: m['harga'] == null ? null : (m['harga'] as num).toDouble(),
      spesifikasi: m['spesifikasi'] as String?,
      rating: m['rating'] == null ? null : (m['rating'] as num).toDouble(),
      atribut: rawAtribut is Map
          ? Map<String, dynamic>.from(rawAtribut)
          : const {},
      mataUang: m['mata_uang'] as String?,
      sumberUrl: m['sumber_url'] as String?,
      lisensiData: m['lisensi_data'] as String?,
      brand: m['brand'] as String?,
      releaseYear: (m['release_year'] as num?)?.toInt(),
      sourceMarketplace: m['source_marketplace'] as String?,
      sourceStoreName: m['source_store_name'] as String?,
      sourceProductUrl: m['source_product_url'] as String?,
      priceCheckedAt: DateTime.tryParse(m['price_checked_at'] as String? ?? ''),
      priceVerificationStatus: m['price_verification_status'] as String?,
      priceNote: m['price_note'] as String?,
    );
  }

  @override
  String toString() =>
      'KatalogItem($namaPilihan [$namaSubKategori / $namaKategori])';
}
