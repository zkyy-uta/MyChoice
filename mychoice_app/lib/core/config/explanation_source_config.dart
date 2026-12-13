import 'package:flutter/foundation.dart';

/// Saklar tampilan label sumber penjelasan di Detailed Analysis.
///
/// Label menunjukkan apakah teks penjelasan berasal dari template database,
/// AI, atau teks prepared dari angka SAW.
///
/// - Build debug: label selalu tampil.
/// - Build profile/release: label tampil hanya bila build memakai
///   `--dart-define=SHOW_EXPLANATION_SOURCE=true`. Tanpa itu, label tidak
///   ikut ke aplikasi.
class ExplanationSourceConfig {
  const ExplanationSourceConfig._();

  /// Nama flag build. Dipakai ulang oleh test dan dokumentasi.
  static const String flagName = 'SHOW_EXPLANATION_SOURCE';

  static const bool showLabel = kDebugMode || bool.fromEnvironment(flagName);

  /// Awalan teks label. Di build debug dipakai "DEBUG ·" supaya jelas bahwa
  /// label ini alat bantu, bukan bagian dari penjelasan.
  static String get labelPrefix =>
      kDebugMode ? 'DEBUG · explanation source: ' : 'Explanation source: ';
}
