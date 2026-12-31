import 'package:mychoice_app/features/decision_engine/domain/services/value_mapping_engine.dart';

/// Deskripsi tetap untuk metode pembelajaran. Dipakai UI, teks penjelasan
/// cadangan, dan prompt AI supaya semua bagian memakai kalimat yang sama.
class LearningMethodInfo {
  LearningMethodInfo._();

  /// Preferensi yang ditawarkan ke pengguna. Mengikuti nilai yang benar-benar
  /// ada di data katalog Education.
  static const List<String> methods = [
    'Self-paced',
    'Live online',
    'Computer-based exam',
  ];

  /// Deskripsi kebutuhan pengguna untuk setiap preferensi.
  static const Map<String, String> descriptions = {
    'Self-paced':
        'Best for users who need flexible learning at their own pace from anywhere.',
    'Live online':
        'Best for users who need scheduled online classes and direct interaction.',
    'Computer-based exam':
        'Best for users who prefer to show their skills through a computer-based exam.',
  };

  /// Deskripsi untuk teks metode (mis. `Self-paced` atau `online self-paced`).
  static String? descriptionFor(String? value) {
    final method = ValueMappingEngine.learningMethodOf(value);
    if (method == null) return null;
    return descriptions[method];
  }
}
