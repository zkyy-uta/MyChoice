import 'package:supabase_flutter/supabase_flutter.dart';

/// Menyimpan status onboarding guide tour per akun di database.
///
/// Status disimpan pada `public.users.tour_completed_at` lewat RPC
/// `is_guided_tour_completed` dan `complete_guided_tour`, sehingga konsisten
/// di semua browser dan perangkat.
abstract class GuidedTourStatusRepository {
  /// True bila panduan milik user yang login sudah selesai atau dilewati.
  Future<bool> isCompleted();

  /// Tandai panduan selesai. Aman dipanggil berulang kali.
  Future<void> markCompleted();
}

class SupabaseGuidedTourStatusRepository
    implements GuidedTourStatusRepository {
  SupabaseGuidedTourStatusRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<bool> isCompleted() async {
    final result = await _client.rpc('is_guided_tour_completed');
    return result == true;
  }

  @override
  Future<void> markCompleted() async {
    await _client.rpc('complete_guided_tour');
  }
}
