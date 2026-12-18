import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../decision_history/data/models/decision_history_model.dart';
import '../../../decision_history/domain/entities/decision_history.dart';
import '../../domain/entities/decision_draft.dart';
import '../../domain/repositories/dashboard_repository.dart';

/// Implementasi dasbor memakai tabel Supabase milik user:
/// `decision_drafts`, `decision_histories`, `what_if_simulations`, dan
/// `decision_history_reviews`.
class SupabaseDashboardRepository implements DashboardRepository {
  SupabaseDashboardRepository(this._client);

  final SupabaseClient _client;

  String get _currentUserId {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw AuthenticationError(message: 'User is not logged in.');
    }
    return user.id;
  }

  @override
  Future<DashboardOverview> loadOverview() async {
    final userId = _currentUserId;
    final drafts = await _loadDrafts(userId);
    final decisions = await _loadRecentDecisions();
    final whatIfCount = await _countRows('what_if_simulations', userId);
    final reviewCount = await _countRows('decision_history_reviews', userId);

    return DashboardOverview(
      decisionCount: decisions.totalCount,
      whatIfCount: whatIfCount,
      reviewCount: reviewCount,
      drafts: drafts,
      recentDecisions: decisions.items,
    );
  }

  Future<List<DecisionDraft>> _loadDrafts(String userId) async {
    try {
      final rows = await _client
          .from('decision_drafts')
          .select()
          .eq('user_id', userId)
          .order('updated_at', ascending: false);
      return rows
          .map((row) => DecisionDraft.fromMap(Map<String, dynamic>.from(row)))
          .toList();
    } on PostgrestException catch (error) {
      throw Exception('Failed to load decision draft: ${error.message}');
    }
  }

  Future<({List<DecisionHistory> items, int totalCount})>
  _loadRecentDecisions() async {
    try {
      final response = await _client.rpc('get_user_decision_histories');
      if (response is! List) {
        throw const FormatException('Invalid decision history response.');
      }
      final histories = response
          .map(
            (row) => DecisionHistoryModel.fromJson(
              Map<String, dynamic>.from(row as Map),
            ).toEntity(),
          )
          .toList();
      return (
        items: histories.take(3).toList(),
        totalCount: histories.length,
      );
    } on PostgrestException catch (error) {
      throw Exception('Failed to load decision history: ${error.message}');
    }
  }

  Future<int> _countRows(String table, String userId) async {
    try {
      final response = await _client
          .from(table)
          .select('id')
          .eq('user_id', userId)
          .count(CountOption.exact);
      return response.count;
    } on PostgrestException {
      // Tabel opsional (mis. migration belum dijalankan): anggap nol.
      return 0;
    }
  }

  @override
  Future<void> saveDraft({
    String? draftId,
    required String category,
    String? subcategory,
    required String title,
    required List<String> options,
    required Map<String, bool> criteria,
    required Map<String, double> priorities,
    required double progress,
    required String stepName,
  }) async {
    final userId = _currentUserId;
    final now = DateTime.now().toIso8601String();
    final payload = {
      'user_id': userId,
      'draft_key': _draftKey(category, subcategory),
      'category': category,
      'subcategory': subcategory,
      'title': title,
      'options': options,
      'criteria': criteria,
      'priorities': priorities,
      'progress': progress.clamp(0.0, 1.0),
      'step_name': stepName,
      'updated_at': now,
    };

    try {
      // Saat melanjutkan draft, perbarui baris yang sama agar ID draft tidak
      // berubah dan tidak ada draft ganda.
      if (draftId != null && draftId.isNotEmpty) {
        final updated = await _client
            .from('decision_drafts')
            .update(payload)
            .eq('id', draftId)
            .eq('user_id', userId)
            .select('id');
        if (updated.isNotEmpty) return;
      }
      await _client.from('decision_drafts').upsert(
        payload,
        onConflict: 'user_id,draft_key',
      );
    } on PostgrestException catch (error) {
      throw Exception('Failed to save decision draft: ${error.message}');
    }
  }

  @override
  Future<void> deleteDraft(String id) async {
    final userId = _currentUserId;
    try {
      await _client
          .from('decision_drafts')
          .delete()
          .eq('id', id)
          .eq('user_id', userId);
    } on PostgrestException catch (error) {
      throw Exception('Failed to delete decision draft: ${error.message}');
    }
  }

  String _draftKey(String category, String? subcategory) =>
      '${category.trim().toLowerCase()}|'
      '${(subcategory ?? '').trim().toLowerCase()}';
}
