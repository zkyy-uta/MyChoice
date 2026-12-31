import '../entities/criterion.dart';

/// Menentukan tipe data sebuah kriteria dari nama dan `atribut_key`-nya.
///
/// Pengguna tidak perlu memilih tipe data. Aplikasi membaca nama kriteria dan
/// memakai aturan di bawah. Bila tidak ada yang cocok, kriteria dianggap
/// numeric (perilaku lama).
class CriterionDataTypeClassifier {
  CriterionDataTypeClassifier._();

  static const Set<String> _categoricalKeys = {
    'method',
    'learning_method',
    'format',
    'material',
    'style',
    'type',
    'fit',
    'color',
    'colors',
    'colour',
    'size',
    'sizes',
    'dimensions',
    'origin',
    'care_instructions',
    'features',
    'fill',
    'language',
    'tracks',
    'location',
    'materials',
    'learning_materials',
    'panel',
    'socket',
    'level',
    'gender',
    'curriculum',
    'study_program',
    'field',
    'cluster',
    'accreditation',
  };

  static const Set<String> _categoricalNames = {
    'learningmethod',
    'metodepembelajaran',
    'format',
    'material',
    'bahan',
    'style',
    'gaya',
    'design',
    'desain',
    'type',
    'jenis',
    'jenissepatu',
    'jenisperhiasan',
    'jenisinstitusi',
    'fit',
    'potongan',
    'color',
    'colors',
    'colour',
    'warna',
    'size',
    'sizes',
    'ukuran',
    'dimensions',
    'origin',
    'asalproduk',
    'careinstructions',
    'petunjukperawatan',
    'features',
    'fitur',
    'language',
    'bahasa',
    'tracks',
    'jalurbelajar',
    'location',
    'lokasi',
    'paneltype',
    'socket',
    'level',
    'gender',
    'curriculum',
    'studyprogram',
    'field',
    'cluster',
    'accreditation',
    'materials',
    'learningmaterials',
  };

  static const Set<String> _booleanKeys = {
    'certificate',
    'isa',
    'scholarship',
  };

  static const Set<String> _booleanNames = {
    'certificate',
    'sertifikat',
    'isacertificate',
    'isa',
    'scholarship',
    'beasiswa',
  };

  static const Set<String> _ratingKeys = {
    'rating',
    'comfort',
    'durability',
    'quality',
    'satisfaction',
    'safety',
    'warmth',
    'finishing',
    'elasticity',
    'water_resistance',
    'instructor_experience',
    'curriculum_quality',
    'job_placement',
    'job_placement_rate',
    'campus_safety',
    'student_satisfaction',
  };

  static const Set<String> _ratingNames = {
    'rating',
    'comfort',
    'kenyamanan',
    'durability',
    'ketahanan',
    'quality',
    'kualitas',
    'satisfaction',
    'kepuasan',
    'safety',
    'keamanan',
    'warmth',
    'kehangatan',
    'finishing',
    'elasticity',
    'elastisitas',
    'waterresistance',
    'ketahananair',
    'instructorexperience',
    'curriculumquality',
    'jobplacement',
    'jobplacementrate',
    'campussafety',
    'studentsatisfaction',
    'kualitasjahitan',
    'kenyamananbahan',
  };

  /// Kriteria categorical yang boleh dinilai lewat preferensi pengguna.
  /// Gender tetap menjadi filter/deskriptif. Warna, ukuran, bahan, potongan,
  /// dan jenis dipakai saat untuk Fashion, karena datanya memang berupa pilihan
  /// pengguna. Kriteria tetap opsional dan hanya tampil bila ada variasi.
  static const Set<String> _preferenceEligibleKeys = {
    'material',
    'style',
    'care_instructions',
    'fit',
    'color',
    'colors',
    'colour',
    'size',
    'sizes',
    'dimensions',
    'method',
    'learning_method',
    // Kriteria Education yang dipetakan dari data katalog.
    'format',
    'type',
    'level',
    'location',
    'materials',
    'learning_materials',
    'curriculum',
    'study_program',
    'field',
    'cluster',
    'accreditation',
  };

  static const Set<String> _preferenceEligibleNames = {
    'material',
    'bahan',
    'style',
    'gaya',
    'design',
    'desain',
    'careinstructions',
    'petunjukperawatan',
    'fit',
    'potongan',
    'color',
    'colors',
    'colour',
    'warna',
    'size',
    'sizes',
    'ukuran',
    'dimensions',
    'learningmethod',
    'metodepembelajaran',
    'format',
    'type',
    'jenis',
    'jenissepatu',
    'jenisperhiasan',
    'level',
    'location',
    'materials',
    'learningmaterials',
    'curriculum',
    'studyprogram',
    'field',
    'cluster',
    'accreditation',
  };

  /// True bila kriteria bisa dinilai dengan value mapping preferensi.
  static bool supportsPreference(String name, {String? attributeKey}) {
    if (typeFor(name, attributeKey: attributeKey) !=
        CriterionDataType.categorical) {
      return false;
    }
    final key = _normalizeKey(attributeKey);
    final text = _normalize(name);
    return _preferenceEligibleKeys.contains(key) ||
        _preferenceEligibleNames.contains(text);
  }

  static CriterionDataType typeFor(String name, {String? attributeKey}) {
    final key = _normalizeKey(attributeKey);
    final text = _normalize(name);

    if (_booleanKeys.contains(key) || _booleanNames.contains(text)) {
      return CriterionDataType.boolean;
    }
    if (_categoricalKeys.contains(key) || _categoricalNames.contains(text)) {
      return CriterionDataType.categorical;
    }
    if (_ratingKeys.contains(key) || _ratingNames.contains(text)) {
      return CriterionDataType.rating;
    }
    return CriterionDataType.numeric;
  }

  /// True bila nama kriteria menunjuk metode pembelajaran.
  static bool isLearningMethod(String name, {String? attributeKey}) {
    final text = _normalize(name);
    final key = _normalizeKey(attributeKey);
    return key == 'learning_method' ||
        text == 'learningmethod' ||
        text == 'metodepembelajaran' ||
        key == 'method' ||
        key == 'format' ||
        text == 'format';
  }

  static String _normalize(String? value) =>
      (value ?? '').toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  /// Kunci atribut memakai garis bawah (mis. `study_program`), jadi garis
  /// bawah dipertahankan agar cocok dengan daftar kunci.
  static String _normalizeKey(String? value) => (value ?? '')
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
}
