/// Konfigurasi AI untuk penjelasan hasil keputusan di halaman Detailed
/// Analysis.
///
/// AI dipanggil otomatis setelah hasil SAW siap, tetapi hanya bila tidak ada
/// template database yang cocok dengan set prioritas pengguna. Template
/// dipakai lebih dulu supaya token tidak terpakai. Bila AI tidak dikonfigurasi
/// atau gagal, penjelasan prepared dari angka SAW tetap tampil.
///
/// Kunci disimpan di build lewat `--dart-define`:
///
/// ```
/// flutter run \
///   --dart-define=AI_API_BASE_URL=https://contoh-provider/v1 \
///   --dart-define=AI_API_KEY=xxxx \
///   --dart-define=AI_MODEL=nama-model
/// ```
///
/// Tanpa `--dart-define`, `isConfigured` bernilai false dan aplikasi berjalan
/// seperti biasa memakai data katalog di Supabase.
class AiConfig {
  const AiConfig._();

  static const String baseUrl = String.fromEnvironment('AI_API_BASE_URL');
  static const String apiKey = String.fromEnvironment('AI_API_KEY');
  static const String model = String.fromEnvironment('AI_MODEL');

  static bool get isConfigured => baseUrl.isNotEmpty && apiKey.isNotEmpty;

  /// Endpoint chat/completion, mis. `<baseUrl>/chat/completions`.
  static String get chatCompletionsUrl =>
      '${baseUrl.replaceAll(RegExp(r'/+$'), '')}/chat/completions';
}
