import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/decision_history.dart';
import '../../domain/repositories/decision_history_repository.dart';
import '../models/decision_history_model.dart';

/// Implementasi repository riwayat keputusan menggunakan Supabase.
class SupabaseDecisionHistoryRepository implements DecisionHistoryRepository {
  SupabaseDecisionHistoryRepository(this._client);

  final SupabaseClient _client;

  /// ID user yang sedang login (diambil dari sesi Supabase Auth).
  String get _currentUserId {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw AuthenticationError(message: 'User is not logged in.');
    }
    return user.id;
  }

  @override
  Future<bool> canCreateDecisionToday() async {
    try {
      final response = await _client.rpc('can_create_user_decision_today');
      if (response is! bool) {
        throw const FormatException(
          'Invalid daily decision limit response.',
        );
      }
      return response;
    } on PostgrestException catch (error) {
      throw Exception(
        'Failed to check the daily decision limit: ${error.message}',
      );
    }
  }

  @override
  Future<DecisionHistory> createDecisionHistory({
    required String category,
    String? subcategory,
    required String title,
    required double score,
    String? finalOption,
    DateTime? decisionDate,
    Map<String, dynamic>? priorities,
    Map<String, dynamic>? resultPayload,
  }) async {
    try {
      final params = {
        'p_category': category,
        'p_subcategory': subcategory,
        'p_title': title,
        'p_score': score,
        'p_final_option': finalOption,
        'p_decision_date': (decisionDate ?? DateTime.now()).toIso8601String(),
        'p_priorities': priorities ?? const {},
        'p_result_payload': resultPayload ?? const {},
      };
      Map response;
      try {
        final rpcResponse = await _client.rpc(
          'create_user_decision_history',
          params: params,
        );
        if (rpcResponse is! Map) {
          throw const FormatException(
            'Invalid decision save response.',
          );
        }
        response = rpcResponse;
      } on PostgrestException catch (error) {
        // Sebelum migration 20261218000000 dijalankan, RPC lama belum punya
        // parameter result_payload. Tetap simpan keputusan tanpa payload.
        if (!error.message.contains('p_result_payload')) rethrow;
        final fallbackParams = Map<String, dynamic>.from(params)
          ..remove('p_result_payload');
        final rpcResponse = await _client.rpc(
          'create_user_decision_history',
          params: fallbackParams,
        );
        if (rpcResponse is! Map) {
          throw const FormatException(
            'Invalid decision save response.',
          );
        }
        response = rpcResponse;
      }
      return DecisionHistoryModel.fromJson(
        Map<String, dynamic>.from(response),
      ).toEntity();
    } on PostgrestException catch (error) {
      if (error.message.contains('BASIC_DAILY_DECISION_LIMIT')) {
        throw PlanLimitExceededException(
          message:
              'The Basic plan can only save one decision per day (WIB).',
          feature: 'daily_decisions',
          limit: 1,
          attempted: 2,
          code: 'BASIC_DAILY_DECISION_LIMIT',
          originalError: error,
        );
      }
      throw Exception('Failed to save decision history: ${error.message}');
    }
  }

  @override
  Future<List<DecisionHistory>> getDecisionHistories() async {
    try {
      // RPC ini sekaligus menghapus riwayat yang melewati batas paket:
      // Basic 7 hari, Premium/Admin 30 hari.
      final response = await _client.rpc('get_user_decision_histories');
      if (response is! List) {
        throw const FormatException('Invalid decision history response.');
      }
      return response
          .map(
            (row) => DecisionHistoryModel.fromJson(
              Map<String, dynamic>.from(row as Map),
            ).toEntity(),
          )
          .toList();
    } on PostgrestException catch (e) {
      throw Exception('Failed to load decision history: ${e.message}');
    } on Object catch (e) {
      throw Exception('Failed to load decision history: $e');
    }
  }

  @override
  Future<DecisionHistory?> getDecisionHistoryById(String id) async {
    try {
      final response = await _client.rpc(
        'get_user_decision_history',
        params: {'p_id': id},
      );
      if (response is! List) {
        throw const FormatException('Invalid history detail response.');
      }
      if (response.isEmpty) return null;
      return DecisionHistoryModel.fromJson(
        Map<String, dynamic>.from(response.first as Map),
      ).toEntity();
    } on PostgrestException catch (e) {
      throw Exception('Failed to load history detail: ${e.message}');
    } on Object catch (e) {
      throw Exception('Failed to load history detail: $e');
    }
  }

  @override
  Future<void> updateReviewAndRating({
    required String decisionHistoryId,
    required int rating,
    String? review,
  }) async {
    final userId = _currentUserId;

    if (rating < 1 || rating > 5) {
      throw Exception('Rating must be between 1 and 5 stars.');
    }

    try {
      // Cek apakah ulasan sudah ada untuk riwayat ini
      final existing = await _client
          .from('decision_history_reviews')
          .select('id')
          .eq('decision_history_id', decisionHistoryId)
          .eq('user_id', userId)
          .maybeSingle();

      final payload = {
        'rating': rating,
        'review': review,
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (existing == null) {
        // Buat ulasan baru
        await _client.from('decision_history_reviews').insert({
          'decision_history_id': decisionHistoryId,
          'user_id': userId,
          ...payload,
        });
      } else {
        // Perbarui ulasan yang sudah ada
        await _client
            .from('decision_history_reviews')
            .update(payload)
            .eq('id', existing['id'] as String)
            .eq('user_id', userId);
      }

      // Perbarui updated_at pada decision_histories juga
      await _client
          .from('decision_histories')
          .update({'updated_at': DateTime.now().toIso8601String()})
          .eq('id', decisionHistoryId)
          .eq('user_id', userId);
    } on PostgrestException catch (e) {
      throw Exception('Failed to save review and rating: ${e.message}');
    } on Object catch (e) {
      throw Exception('Failed to save review and rating: $e');
    }
  }

  @override
  Future<void> deleteDecisionHistory(String id) async {
    final userId = _currentUserId;

    try {
      await _client
          .from('decision_histories')
          .delete()
          .eq('id', id)
          .eq('user_id', userId);
    } on PostgrestException catch (e) {
      throw Exception('Failed to delete decision history: ${e.message}');
    } on Object catch (e) {
      throw Exception('Failed to delete decision history: $e');
    }
  }
}
