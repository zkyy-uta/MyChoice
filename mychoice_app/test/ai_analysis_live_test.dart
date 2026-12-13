import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/core/config/ai_config.dart';
import 'package:mychoice_app/features/alternative_management/domain/entities/alternative.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/decision_engine/data/datasources/saw_calculator.dart';
import 'package:mychoice_app/features/decision_engine/data/services/ai_analysis_service.dart';
import 'package:mychoice_app/features/decision_engine/data/services/decision_explanation_service.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_explanation.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/decision_engine/domain/repositories/decision_explanation_template_repository.dart';

/// Verifikasi jalur AI yang sebenarnya: HTTP request dikirim ke
/// `AI_API_BASE_URL`, bukan ke fungsi palsu di dalam test.
///
/// Jalankan dengan server mock (atau provider nyata):
///
/// ```
/// flutter test test/ai_analysis_live_test.dart \
///   --dart-define=AI_API_BASE_URL=http://127.0.0.1:8799/v1 \
///   --dart-define=AI_API_KEY=test-key \
///   --dart-define=AI_MODEL=mock-model
/// ```
///
/// Tanpa `--dart-define`, test ini di-skip supaya `flutter test` biasa tetap
/// lulus.
void main() {
  final configured = AiConfig.isConfigured;
  final skipReason = configured
      ? false
      : 'AI is not configured for this build. Pass --dart-define=AI_API_BASE_URL, '
            'AI_API_KEY and AI_MODEL to run this test.';

  test('AI explanation is generated automatically over HTTP', () async {
    DecisionExplanationService.clearCache();

    final price = Criterion(
      id: 'price',
      name: 'Price',
      type: CriterionType.cost,
      source: 'suggested',
    );
    final ram = Criterion(
      id: 'ram',
      name: 'RAM',
      type: CriterionType.benefit,
      source: 'suggested',
    );
    final criteriaMap = {price.id: price, ram.id: ram};
    final matrix = DecisionMatrix(
      alternatives: const [
        Alternative(id: 'a', name: 'Option A', source: 'catalog'),
        Alternative(id: 'b', name: 'Option B', source: 'catalog'),
      ],
      criteria: [price, ram],
      values: const {
        'a': {'price': 10000000, 'ram': 16},
        'b': {'price': 12000000, 'ram': 8},
      },
    );
    final weights = {'price': 50.0, 'ram': 50.0};
    final result = SAWCalculator.calculate(
      matrix: matrix,
      criteriaMap: criteriaMap,
      weights: weights,
    );

    // Tidak ada template repository: aplikasi harus memanggil AI otomatis,
    // tanpa tombol.
    final service = DecisionExplanationService(
      aiService: const AiAnalysisService(),
    );
    final explanation = await service.prepare(
      result: result,
      matrix: matrix,
      criteriaMap: criteriaMap,
      weights: weights,
      category: 'Technology',
      subcategory: 'Laptop',
    );

    expect(explanation.source, DecisionExplanationSource.ai);
    expect(explanation.text, isNotEmpty);

    // Bila server mock menyimpan request ke file, periksa isi request.
    final capturePath = Platform.environment['MOCK_AI_CAPTURE'];
    if (capturePath != null && File(capturePath).existsSync()) {
      final captured = File(capturePath).readAsStringSync().trim();
      expect(captured, isNotEmpty);
      final request = jsonDecode(captured) as Map<String, dynamic>;
      expect(request['authorization'], 'Bearer ${AiConfig.apiKey}');
      expect(request['path'], '/v1/chat/completions');

      final body = request['body'] as Map<String, dynamic>;
      expect(body['model'], AiConfig.model);
      final prompt = ((body['messages'] as List).last
          as Map<String, dynamic>)['content'] as String;
      // Prompt harus berisi angka SAW yang benar, bukan angka karangan.
      expect(prompt, contains('Option A'));
      expect(prompt, contains('10000000'));
      expect(prompt, contains('normalized'));
      expect(prompt, contains('weight 50.0%'));
    }
  }, skip: skipReason);

  test('a matching template is used and AI is never called', () async {
    DecisionExplanationService.clearCache();

    final price = Criterion(
      id: 'price',
      name: 'Price',
      type: CriterionType.cost,
      source: 'suggested',
    );
    final criteriaMap = {price.id: price};
    final matrix = DecisionMatrix(
      alternatives: const [
        Alternative(id: 'a', name: 'Option A', source: 'catalog'),
        Alternative(id: 'b', name: 'Option B', source: 'catalog'),
      ],
      criteria: [price],
      values: const {
        'a': {'price': 10000000},
        'b': {'price': 12000000},
      },
    );
    final weights = {'price': 100.0};
    final result = SAWCalculator.calculate(
      matrix: matrix,
      criteriaMap: criteriaMap,
      weights: weights,
    );

    final service = DecisionExplanationService(
      templateRepository: _FixedTemplateRepository('Saved {{top}} template'),
      aiService: const AiAnalysisService(),
    );
    final explanation = await service.prepare(
      result: result,
      matrix: matrix,
      criteriaMap: criteriaMap,
      weights: weights,
      category: 'Technology',
      subcategory: 'Laptop',
    );

    expect(explanation.source, DecisionExplanationSource.template);
    expect(explanation.text, 'Saved Option A template');
  }, skip: skipReason);
}

class _FixedTemplateRepository
    implements DecisionExplanationTemplateRepository {
  _FixedTemplateRepository(this.text);
  final String text;

  @override
  Future<String?> findExplanation({
    required String subcategory,
    required String prioritySignature,
  }) async => text;
}
