/// Konfigurasi AI opsional untuk pemeliharaan katalog.
///
/// AI TIDAK dipakai di alur normal aplikasi karena biaya token. Kunci hanya
/// disimpan di build lokal lewat `--dart-define`, dan dipakai bila suatu saat
/// detail barang katalog perlu diperiksa ulang:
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
