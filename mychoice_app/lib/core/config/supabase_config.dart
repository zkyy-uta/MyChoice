/// Public Supabase project settings.
///
/// The Supabase URL and publishable key are not secrets. They identify the
/// project and are safe to ship in the app; row level security and the edge
/// functions protect the data.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String url = 'https://mwthzxveegbjpiujolzb.supabase.co';
  static const String publishableKey =
      'sb_publishable_O5K1gJ3di3RIf17TJ48rFg_Mfo87PJn';
}
