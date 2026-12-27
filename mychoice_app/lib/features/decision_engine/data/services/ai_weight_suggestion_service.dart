import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:mychoice_app/core/config/ai_config.dart';
import 'package:mychoice_app/features/criteria_selection/domain/services/criterion_classifier.dart';

/// One criterion and the weight that the AI recommends for it.
class AiCriterionWeight {
  const AiCriterionWeight({
    required this.criterion,
    required this.weight,
    required this.reason,
  });

  final String criterion;
  final int weight;
  final String reason;
}

/// Result of the AI Suggestion: a recommended weight (percent) for every
/// criterion the user selected. The weights always total 100.
///
/// [explanation] explains why the highest criterion is high, why the other
/// criteria are lower, and why this set of weights fits the user's purpose.
class AiWeightSuggestion {
  const AiWeightSuggestion({
    required this.weights,
    required this.summary,
    this.explanation = '',
    this.remainingRetries,
    this.maxRetries,
  });

  final List<AiCriterionWeight> weights;
  final String summary;
  final String explanation;

  /// Retries still available for this decision, when the server reports it.
  final int? remainingRetries;

  /// Total retries allowed for this decision (Basic 1, Premium 3).
  final int? maxRetries;
}

class _ProxyAnswer {
  const _ProxyAnswer(this.content, {this.remainingRetries, this.maxRetries});

  final String content;
  final int? remainingRetries;
  final int? maxRetries;
}

class AiWeightSuggestionException implements Exception {
  const AiWeightSuggestionException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Asks the AI for a recommended priority weight for each criterion the user
/// selected, before the SAW calculation.
///
/// The AI does not calculate SAW, does not rank alternatives and does not
/// change the criterion type (Benefit/Cost). The answer is checked before it
/// is shown: only the selected criteria, positive integer weights, total 100.
class AiWeightSuggestionService {
  const AiWeightSuggestionService({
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

  String? get _token => _accessToken ?? AiConfig.currentAccessToken();

  bool get isConfigured => _proxyUrl.trim().isNotEmpty;

  Future<AiWeightSuggestion> suggest({
    required String category,
    required String subcategory,
    required List<String> criteria,
    String? purpose,
    String? budget,
    String? decisionKey,
    String? language,
  }) async {
    if (!isConfigured) {
      throw const AiWeightSuggestionException(
        'AI Suggestion is not available.',
      );
    }
    if (criteria.isEmpty) {
      throw const AiWeightSuggestionException(
        'Select at least one criterion first.',
      );
    }
    final token = _token;
    if (token == null || token.trim().isEmpty) {
      throw const AiWeightSuggestionException('Sign in to use AI Suggestion.');
    }

    // The server builds the prompt and holds the provider key. The app only
    // sends the structured request; no API key is present in the app.
    // decisionKey lets the server count the retry limit for this decision.
    final payload = <String, dynamic>{
      'task': 'suggest',
      'category': category,
      'subcategory': subcategory.trim(),
      'criteria': criteria.map((name) {
        final type = CriterionClassifier.classify(name).isCost
            ? 'Cost'
            : 'Benefit';
        return {'name': name, 'type': type};
      }).toList(),
      'purpose': (purpose ?? '').trim(),
      'budget': (budget ?? '').trim(),
      'decisionKey': (decisionKey ?? '').trim(),
      // Answer language comes from the app language setting ('en' or 'id').
      'language': (language ?? '').trim(),
    };

    Object? lastError;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final answer = await _request(payload, token);
        return _parseAndValidate(
          answer.content,
          criteria,
          remainingRetries: answer.remainingRetries,
          maxRetries: answer.maxRetries,
        );
      } on AiWeightSuggestionException catch (error) {
        lastError = error;
      } on TimeoutException {
        throw const AiWeightSuggestionException(
          'AI request timed out. Try again.',
        );
      } catch (error) {
        lastError = AiWeightSuggestionException('AI request failed: $error');
      }
    }
    if (lastError is AiWeightSuggestionException) throw lastError;
    throw const AiWeightSuggestionException('AI returned an invalid answer.');
  }

  Future<_ProxyAnswer> _request(
    Map<String, dynamic> payload,
    String token,
  ) async {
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
      throw AiWeightSuggestionException(
        _errorMessage(response, 'AI request failed.'),
      );
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = body['choices'];
    if (choices is! List || choices.isEmpty) {
      throw const AiWeightSuggestionException('AI returned an empty answer.');
    }
    final message = (choices.first as Map)['message'];
    final content = message is Map ? message['content'] : null;
    if (content is! String || content.trim().isEmpty) {
      throw const AiWeightSuggestionException('AI returned an empty answer.');
    }
    int? remainingRetries;
    int? maxRetries;
    final quota = body['suggestionQuota'];
    if (quota is Map) {
      final remaining = quota['remaining'];
      final limit = quota['limit'];
      if (remaining is num) remainingRetries = remaining.toInt();
      if (limit is num && limit > 0) maxRetries = limit.toInt() - 1;
    }
    return _ProxyAnswer(
      content.trim(),
      remainingRetries: remainingRetries,
      maxRetries: maxRetries,
    );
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

  static AiWeightSuggestion _parseAndValidate(
    String content,
    List<String> criteria, {
    int? remainingRetries,
    int? maxRetries,
  }) {
    var text = content.trim();
    if (text.startsWith('```')) {
      text = text
          .replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '');
    }
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start < 0 || end <= start) {
      throw const AiWeightSuggestionException(
        'AI returned an invalid answer. Try again.',
      );
    }

    final Map<String, dynamic> decoded;
    try {
      decoded =
          jsonDecode(text.substring(start, end + 1)) as Map<String, dynamic>;
    } catch (_) {
      throw const AiWeightSuggestionException(
        'AI returned an invalid answer. Try again.',
      );
    }

    final rawWeights = decoded['weights'];
    if (rawWeights is! List || rawWeights.isEmpty) {
      throw const AiWeightSuggestionException(
        'AI returned an invalid answer. Try again.',
      );
    }

    final expectedByKey = <String, String>{
      for (final name in criteria) name.trim().toLowerCase(): name,
    };
    final seen = <String>{};
    final weights = <AiCriterionWeight>[];
    var total = 0;

    for (final item in rawWeights) {
      if (item is! Map) {
        throw const AiWeightSuggestionException(
          'AI returned an invalid answer. Try again.',
        );
      }
      final rawName = (item['criterion'] ?? item['name'] ?? '')
          .toString()
          .trim();
      // Models sometimes repeat the type, e.g. "Price (Cost)". Strip it.
      final key = rawName
          .toLowerCase()
          .replaceFirst(
            RegExp(r'\s*[\(\[]?\s*(cost|benefit)\s*[\)\]]?\s*$'),
            '',
          )
          .trim();
      final name = expectedByKey[key];
      final rawWeight = item['weight'];
      final weight = rawWeight is num ? rawWeight.toDouble() : null;
      if (name == null ||
          !seen.add(key) ||
          weight == null ||
          weight <= 0 ||
          weight != weight.roundToDouble()) {
        throw const AiWeightSuggestionException(
          'AI returned an invalid answer. Try again.',
        );
      }
      final reason = (item['reason'] ?? '').toString().trim();
      weights.add(
        AiCriterionWeight(
          criterion: name,
          weight: weight.toInt(),
          reason: reason,
        ),
      );
      total += weight.toInt();
    }

    if (seen.length != expectedByKey.length || total != 100) {
      throw const AiWeightSuggestionException(
        'AI returned weights that do not add up to 100%. Try again.',
      );
    }

    weights.sort(
      (a, b) => criteria
          .indexOf(a.criterion)
          .compareTo(criteria.indexOf(b.criterion)),
    );

    return AiWeightSuggestion(
      weights: weights,
      summary: (decoded['summary'] ?? '').toString().trim(),
      explanation: (decoded['explanation'] ?? '').toString().trim(),
      remainingRetries: remainingRetries,
      maxRetries: maxRetries,
    );
  }
}
