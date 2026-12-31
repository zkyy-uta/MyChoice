import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:mychoice_app/core/config/ai_config.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/criteria_selection/domain/services/criterion_data_type_classifier.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_result.dart';
import 'package:mychoice_app/features/decision_engine/domain/services/learning_method_info.dart';
import 'package:mychoice_app/features/decision_engine/domain/services/preference_info.dart';

/// Klien AI untuk penjelasan hasil SAW.
///
/// Dipanggil otomatis oleh DecisionExplanationService setelah hasil SAW siap,
/// dan hanya bila tidak ada template database yang cocok dengan set prioritas
/// pengguna. Tidak ada tombol generate di UI.
///
/// Prompt berisi angka hasil SAW (bobot, normalisasi, kontribusi). Model
/// diminta menjelaskan angka itu, bukan menghitung ulang atau mengarang nilai.
class AiAnalysisService {
  const AiAnalysisService({http.Client? client}) : _client = client;

  final http.Client? _client;

  bool get isConfigured => AiConfig.isConfigured;

  /// Menyusun prompt penjelasan dari angka SAW dan preferensi pengguna.
  /// Dipisah agar isi prompt bisa diuji tanpa memanggil jaringan.
  static String buildPrompt({
    required DecisionResult result,
    required DecisionMatrix matrix,
    required Map<String, Criterion> criteriaMap,
    required String category,
    required String subcategory,
    Map<String, String>? preferences,
  }) {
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

    final prefEntries = (preferences ?? const <String, String>{})
        .entries
        .where((entry) => entry.value.trim().isNotEmpty)
        .toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final preferenceBlock = prefEntries.isEmpty
        ? ''
        : '\nUser preferences for categorical criteria: '
              '${prefEntries.map((entry) => '${entry.key} = ${entry.value.trim()}').join(', ')}. '
              'These criteria were converted to match scores (matching choice = 5, '
              'other choices = 1, always benefit) before normalization. '
              'The raw values above are these mapped scores.\n';
    final hasLearningMethodPreference = prefEntries.any(
      (entry) => CriterionDataTypeClassifier.isLearningMethod(entry.key),
    );
    final methodBlock = hasLearningMethodPreference
        ? '\nLearning method descriptions (use these meanings):\n'
              '${LearningMethodInfo.descriptions.entries.map((entry) => '- ${entry.key}: ${entry.value}').join('\n')}\n'
        : '';
    final otherPrefEntries = prefEntries
        .where(
          (entry) =>
              !CriterionDataTypeClassifier.isLearningMethod(entry.key),
        )
        .toList();
    final preferenceMeanings = otherPrefEntries.isEmpty
        ? ''
        : '\nPreference meanings for this decision (use these meanings):\n'
              '${otherPrefEntries.map((entry) {
                final description = PreferenceInfo.descriptionFor(entry.key);
                return '- ${entry.key} = ${entry.value.trim()}:'
                    ' ${description ?? 'user-selected preference.'}';
              }).join('\n')}\n';
    final preferenceRule = prefEntries.isEmpty
        ? ''
        : "- Explain how the user's preference changed the categorical score "
              'and the ranking. Do not change the preference or the weights.';
    final methodRule = hasLearningMethodPreference
        ? '\n- Explain that Learning Method is an optional criterion the user selected based on their needs; it is not required.'
              "\n- Explain why the user's preferred learning method fits their needs, using the descriptions above."
              "\n- For the Learning Method criterion, raw score 5 means the option matches the user's preferred method and raw score 1 means it does not. Explain which alternatives match the preference and how that changed their score and ranking. Do not invent the method of a non-matching option."
        : '';
    final otherPreferenceRule = otherPrefEntries.isEmpty
        ? ''
        : '\n- For ${otherPrefEntries.map((entry) => entry.key).join(', ')}, raw score 5 means the option matches the preference and raw score 1 means it does not. Explain which alternatives match each preference and how that changed their score and ranking. Do not invent a value for a non-matching option.';

    return '''
You explain a completed Simple Additive Weighting (SAW) decision.
Category: $category. Subcategory: $subcategory.
Method: benefit criteria normalized as value / maximum; cost criteria as minimum / value. Final score = sum(normalized * weight) * 100.
$preferenceBlock$methodBlock$preferenceMeanings
Computed result:
${lines.join('\n')}

User question: why is ${top.alternative.name} recommended, and why were the other options not recommended?

Rules:
- Use only the numbers above. Do not invent specifications or prices.
- Explain the strongest criteria of ${top.alternative.name} and where the other options lose points.
$preferenceRule$methodRule$otherPreferenceRule
- Answer in English only, 4 short paragraphs or fewer, no markdown table.
- Mention that this is an explanation of the SAW result, not a new calculation.
''';
  }

  Future<String> explain({
    required DecisionResult result,
    required DecisionMatrix matrix,
    required Map<String, Criterion> criteriaMap,
    required Map<String, double> weights,
    required String category,
    required String subcategory,
    Map<String, String>? preferences,
  }) async {
    if (!isConfigured) {
      throw const AiAnalysisException(
        'AI analysis is not configured for this build.',
      );
    }

    final prompt = buildPrompt(
      result: result,
      matrix: matrix,
      criteriaMap: criteriaMap,
      category: category,
      subcategory: subcategory,
      preferences: preferences,
    );

    final payload = {
      'model': AiConfig.model.isEmpty ? 'gpt-4o-mini' : AiConfig.model,
      'temperature': 0.2,
      // Reasoning models (mis. deepseek-v4-flash) ikut memakai token untuk
      // proses berpikir, jadi batas ini diberi ruang lebih.
      'max_tokens': 900,
      'messages': [
        {
          'role': 'system',
          'content':
              'You explain decision results from a weighted scoring method. '
              'You never add data that is not in the provided numbers.',
        },
        {'role': 'user', 'content': prompt},
      ],
    };

    try {
      final response = await (_client ?? http.Client())
          .post(
            Uri.parse(AiConfig.chatCompletionsUrl),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${AiConfig.apiKey}',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AiAnalysisException(
          'AI request failed (HTTP ${response.statusCode}).',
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

  static String _number(double? value) {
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
