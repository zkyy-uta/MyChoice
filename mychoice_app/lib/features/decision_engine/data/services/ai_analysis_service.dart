import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:mychoice_app/core/config/ai_config.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_result.dart';

/// Klien AI untuk penjelasan hasil SAW.
///
/// Dipanggil otomatis oleh DecisionExplanationService setelah hasil SAW siap,
/// dan hanya bila tidak ada template database yang cocok dengan set prioritas
/// pengguna. Tidak ada tombol generate di UI.
///
/// Prompt berisi angka hasil SAW (bobot, normalisasi, kontribusi). Model
/// diminta menjelaskan angka itu, bukan menghitung ulang atau mengarang nilai.
class AiAnalysisService {
  const AiAnalysisService({
    http.Client? client,
    String? endpoint,
    String? accessToken,
  }) : _client = client,
       _endpoint = endpoint,
       _accessToken = accessToken;

  final http.Client? _client;

  // Optional overrides for tests; when null, values come from AiConfig and
  // the current Supabase user session.
  final String? _endpoint;
  final String? _accessToken;

  String get _proxyUrl => _endpoint ?? AiConfig.proxyUrl;

  bool get isConfigured => _proxyUrl.trim().isNotEmpty;

  Future<String> explain({
    required DecisionResult result,
    required DecisionMatrix matrix,
    required Map<String, Criterion> criteriaMap,
    required Map<String, double> weights,
    required String category,
    required String subcategory,
    bool indonesian = false,
  }) async {
    if (!isConfigured) {
      throw const AiAnalysisException('AI analysis is not available.');
    }
    final token = _accessToken ?? AiConfig.currentAccessToken();
    if (token == null || token.trim().isEmpty) {
      throw const AiAnalysisException('Sign in to use AI analysis.');
    }

    final top = result.ranking.first;
    final lines = <String>[];

    for (final ranked in result.ranking) {
      final breakdown = result.getBreakdownForAlternative(
        ranked.alternative.id,
      );
      final parts = <String>[];
      if (breakdown != null) {
        for (final entry in breakdown.criteria.entries) {
          final name = criteriaMap[entry.key]?.name ?? entry.key;
          final raw = matrix.getValue(ranked.alternative.id, entry.key);
          final weight = entry.value.weight * 100;
          parts.add(
            '$name: raw ${_number(raw)}, normalized '
            '${entry.value.normalized.toStringAsFixed(4)}, '
            'weight ${weight.toStringAsFixed(1)}%, '
            'points ${(entry.value.weighted * 100).toStringAsFixed(2)}',
          );
        }
      }
      lines.add(
        '#${ranked.rank} ${ranked.alternative.name}: '
        '${ranked.compositeScore.toStringAsFixed(2)}/100. '
        '${parts.join('; ')}.',
      );
    }

    // The server builds the prompt and holds the provider key. The app only
    // sends the SAW numbers and the selected language; no API key is present
    // in the app.
    final payload = <String, dynamic>{
      'task': 'explain',
      'category': category,
      'subcategory': subcategory,
      'indonesian': indonesian,
      'topName': top.alternative.name,
      'computedLines': lines,
    };

    try {
      final response = await (_client ?? http.Client())
          .post(
            Uri.parse(_proxyUrl),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
              'apikey': AiConfig.publishableKey,
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 60));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AiAnalysisException(
          _errorMessage(response, 'AI request failed.'),
        );
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final choices = body['choices'];
      if (choices is! List || choices.isEmpty) {
        throw const AiAnalysisException('AI returned an empty answer.');
      }
      final message = (choices.first as Map)['message'];
      final content = message is Map ? message['content'] : null;
      if (content is! String || content.trim().isEmpty) {
        throw const AiAnalysisException('AI returned an empty answer.');
      }
      return content.trim();
    } on TimeoutException {
      throw const AiAnalysisException('AI request timed out. Try again.');
    } on AiAnalysisException {
      rethrow;
    } catch (error) {
      throw AiAnalysisException('AI request failed: $error');
    }
  }

  static String _errorMessage(http.Response response, String fallback) {
    try {
      final body = jsonDecode(response.body);
      if (body is Map && body['error'] is String) {
        final message = (body['error'] as String).trim();
        if (message.isNotEmpty) return message;
      }
    } catch (_) {
      // Ignore a non-JSON error body.
    }
    return '$fallback (HTTP ${response.statusCode}).';
  }

  String _number(double? value) {
    if (value == null) return 'n/a';
    if (value.abs() >= 1000) return value.toStringAsFixed(0);
    return value.toStringAsFixed(2);
  }
}

class AiAnalysisException implements Exception {
  const AiAnalysisException(this.message);
  final String message;

  @override
  String toString() => message;
}
