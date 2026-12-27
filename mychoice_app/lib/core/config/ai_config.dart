import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_config.dart';

/// AI configuration for the decision explanation and the AI weight
/// suggestion (AI Suggestion) before SAW is calculated.
///
/// The AI provider API key and provider URL are NOT stored in the app and
/// are NOT passed with `--dart-define`. Both stay on the server as secrets of
/// the Supabase Edge Function `ai-proxy` (`AI_API_KEY`, `AI_API_BASE_URL`,
/// `AI_MODEL`). The app only knows the public Supabase proxy URL and calls it
/// with the signed-in user's Supabase access token.
///
/// Tests can set `AI_PROXY_URL` with `--dart-define` to point at a local mock
/// server; that is a URL, not a secret.
///
/// Without a login session, no token is sent. AI Suggestion asks the user to
/// sign in, and the SAW explanation falls back to template/prepared text, so
/// the rest of the app still works.
class AiConfig {
  const AiConfig._();

  /// Supabase Edge Function endpoint. Not a secret.
  static const String proxyUrl = String.fromEnvironment(
    'AI_PROXY_URL',
    defaultValue: '${SupabaseConfig.url}/functions/v1/ai-proxy',
  );

  /// Public Supabase key required by the Edge Function gateway.
  static const String publishableKey = SupabaseConfig.publishableKey;

  static bool get isConfigured => proxyUrl.trim().isNotEmpty;

  /// Access token of the signed-in Supabase user, or null for guests/unittest.
  static String? currentAccessToken() {
    try {
      return Supabase.instance.client.auth.currentSession?.accessToken;
    } catch (_) {
      return null;
    }
  }
}
