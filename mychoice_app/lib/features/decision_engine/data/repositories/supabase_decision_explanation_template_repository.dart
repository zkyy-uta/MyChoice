import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/repositories/decision_explanation_template_repository.dart';

/// Membaca template penjelasan dari `decision_explanation_templates`.
///
/// Tabel ini hanya berisi teks yang sudah disetujui. Aplikasi tidak menulis
/// ke tabel ini. Semua kegagalan (belum login, tabel belum ada, jaringan)
/// menghasilkan null supaya alur keputusan tetap berjalan.
class SupabaseDecisionExplanationTemplateRepository
    implements DecisionExplanationTemplateRepository {
  const SupabaseDecisionExplanationTemplateRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<String?> findExplanation({
    required String subcategory,
    required String prioritySignature,
  }) async {
    try {
      final row = await _client
          .from('decision_explanation_templates')
          .select('explanation')
          .eq('subcategory', subcategory.trim().toLowerCase())
          .eq('priority_signature', prioritySignature)
          .maybeSingle();
      final text = row?['explanation'] as String?;
      if (text == null || text.trim().isEmpty) return null;
      return text.trim();
    } on PostgrestException {
      return null;
    } catch (_) {
      return null;
    }
  }
}
