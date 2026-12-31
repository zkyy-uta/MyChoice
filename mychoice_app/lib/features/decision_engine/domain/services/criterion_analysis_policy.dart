/// Aturan kriteria mana yang masuk akal untuk dianalisis dengan SAW.
///
/// Kriteria hanya dianalisis bila arah nilainya jelas: makin besar makin baik
/// (benefit) atau makin kecil makin baik (cost). Label deskriptif tidak punya
/// arah seperti itu, jadi tidak dihitung dan tidak diberi bobot.
///
/// Contoh: `Level` hanya menandakan tingkat kesulitan (Beginner, Advanced),
/// bukan mutu, jadi tidak masuk analisis. `Study duration`, `Exam fee`, dan
/// `Validity period` punya arah yang jelas, jadi tetap dianalisis.
class CriterionAnalysisPolicy {
  CriterionAnalysisPolicy._();

  /// Kunci atribut katalog yang isinya label pilihan, bukan angka yang bisa
  /// dibandingkan.
  static const _descriptiveKeys = {
    'level',
    'type',
    'language',
    'format',
    'certificate',
    'notable_programs',
    'tracks',
    'isa',
    'socket',
    'panel',
    'color',
    'style',
    'fit',
    'origin',
    'care_instructions',
    'features',
    'fill',
    'material',
    'location',
    // Peringkat di katalog memakai skala campur ("#1 Indonesia", "Top 10
    // Indonesia", "Top 5 World"), jadi tidak bisa dibandingkan langsung.
    'ranking',
    'materials',
    'learning_materials',
    'curriculum',
    'study_program',
    'field',
    'cluster',
    'accreditation',
  };

  /// Nama kriteria (tanpa spasi, huruf kecil) yang hanya deskriptif.
  static const _descriptiveNames = {
    'level',
    'type',
    'shoetype',
    'jewelrytype',
    'institutiontype',
    'language',
    'format',
    'certificate',
    'featuredprogram',
    'learningtrack',
    'instructionset',
    'socket',
    'paneltype',
    'color',
    'colour',
    'style',
    'fit',
    'origin',
    'careinstructions',
    'features',
    'fillmaterial',
    'material',
    'location',
    'ranking',
    'size',
    'materials',
    'learningmaterials',
    'curriculum',
    'studyprogram',
    'field',
    'cluster',
    'accreditation',
  };

  /// `true` bila kriteria [name] punya nilai yang bisa dibandingkan.
  ///
  /// [attributeKey] hanya dipakai bila tersedia (dari tabel `criteria`).
  static bool canAnalyze({required String name, String? attributeKey}) {
    if (_descriptiveKeys.contains(_normalize(attributeKey))) return false;
    return !_descriptiveNames.contains(_normalize(name));
  }

  static String _normalize(String? value) =>
      (value ?? '').toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
}
