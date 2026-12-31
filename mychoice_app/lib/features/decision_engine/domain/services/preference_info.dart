import 'package:mychoice_app/features/decision_engine/domain/services/learning_method_info.dart';
import 'package:mychoice_app/features/criteria_selection/domain/services/criterion_data_type_classifier.dart';

/// Deskripsi tetap untuk kriteria yang memakai preferensi pengguna.
/// Dipakai UI, teks penjelasan cadangan, dan prompt AI supaya kalimatnya sama.
class PreferenceInfo {
  PreferenceInfo._();

  /// Deskripsi per jenis kriteria. Kunci memakai nama kanonis.
  static const Map<String, String> descriptions = {
    'material': 'Best for users who prefer this material.',
    'fit': 'Best for users who prefer this fit.',
    'color': 'Best for users who prefer this color.',
    'size': 'Best for users who prefer this size.',
    'type': 'Best for users who prefer this type.',
    'style': 'Best for users who prefer this style.',
    'care_instructions': 'Best for users who prefer this care instruction.',
    'level': 'Best for users who prefer this level.',
    'location': 'Best for users who prefer this location.',
    'study_program': 'Best for users who prefer this study program.',
    'field': 'Best for users who prefer this field.',
    'cluster': 'Best for users who prefer this cluster.',
    'accreditation': 'Best for users who prefer this accreditation.',
    'curriculum': 'Best for users who prefer this curriculum.',
    'materials': 'Best for users who prefer these learning materials.',
    'learning_method':
        'Best for users who need a learning method that fits their needs.',
  };

  /// Deskripsi untuk kriteria, mis. `Fit` atau `Warna`. Null bila tidak
  /// dikenali.
  static String? descriptionFor(String criterion, {String? attributeKey}) {
    if (CriterionDataTypeClassifier.isLearningMethod(
      criterion,
      attributeKey: attributeKey,
    )) {
      return descriptions['learning_method'];
    }
    final key = _canonicalKey(criterion, attributeKey);
    if (key == null) return null;
    if (key == 'learning_method') return descriptions['learning_method'];
    return descriptions[key];
  }

  /// Deskripsi per nilai pilihan. Saat ini hanya metode pembelajaran yang
  /// punya deskripsi khusus tiap nilai.
  static String? valueDescription(
    String criterion,
    String value, {
    String? attributeKey,
  }) {
    if (!CriterionDataTypeClassifier.isLearningMethod(
      criterion,
      attributeKey: attributeKey,
    )) {
      return null;
    }
    return LearningMethodInfo.descriptionFor(value);
  }

  static String? _canonicalKey(String criterion, String? attributeKey) {
    final key = _normalizeKey(attributeKey);
    final name = _normalizeKey(criterion);
    for (final candidate in [key, name]) {
      if (candidate.isEmpty) continue;
      final mapped = _aliases[candidate];
      if (mapped != null) return mapped;
      if (descriptions.containsKey(candidate)) return candidate;
    }
    return null;
  }

  static const Map<String, String> _aliases = {
    'bahan': 'material',
    'materials': 'materials',
    'learning_materials': 'materials',
    'learningmaterials': 'materials',
    'potongan': 'fit',
    'warna': 'color',
    'colors': 'color',
    'colour': 'color',
    'ukuran': 'size',
    'sizes': 'size',
    'dimensions': 'size',
    'jenis': 'type',
    'jenis_sepatu': 'type',
    'jenissepatu': 'type',
    'jenis_perhiasan': 'type',
    'jenisperhiasan': 'type',
    'gaya': 'style',
    'design': 'style',
    'desain': 'style',
    'petunjuk_perawatan': 'care_instructions',
    'petunjukperawatan': 'care_instructions',
    'metode_pembelajaran': 'learning_method',
    'metodepembelajaran': 'learning_method',
    'learningmethod': 'learning_method',
    'format': 'learning_method',
    'method': 'learning_method',
    'studyprogram': 'study_program',
    'study_program_major': 'study_program',
    'studyprogrammajor': 'study_program',
  };

  static String _normalizeKey(String? value) => (value ?? '')
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
}
