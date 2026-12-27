import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/features/alternative_management/domain/entities/alternative.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/decision_engine/data/datasources/saw_calculator.dart';
import 'package:mychoice_app/features/decision_engine/data/services/ai_analysis_service.dart';
import 'package:mychoice_app/features/decision_engine/data/services/decision_explanation_service.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_explanation.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/decision_engine/domain/repositories/decision_explanation_template_repository.dart';

/// Verifikasi jalur AI yang sebenarnya: HTTP request dikirim ke proxy
/// Supabase (`AI_PROXY_URL`), bukan ke fungsi palsu di dalam test.
///
/// Jalankan dengan server mock (atau proxy nyata):
///
/// ```
/// flutter test test/ai_analysis_live_test.dart \
///   --dart-define=AI_PROXY_URL=http://127.0.0.1:8799/ai-proxy \
///   --dart-define=AI_ACCESS_TOKEN=test-token
/// ```
///
/// Tanpa kedua `--dart-define` itu, test ini di-skip supaya `flutter test`
/// biasa tetap lulus.
void main() {
  final liveUrl = const String.fromEnvironment('AI_PROXY_URL');
  final liveToken = const String.fromEnvironment('AI_ACCESS_TOKEN');
  final configured = liveUrl.isNotEmpty && liveToken.isNotEmpty;
  final skipReason = configured
      ? false
      : 'AI proxy is not configured for this test. Pass '
            '--dart-define=AI_PROXY_URL and --dart-define=AI_ACCESS_TOKEN.';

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
      aiService: AiAnalysisService(endpoint: liveUrl, accessToken: liveToken),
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
      expect(request['authorization'], 'Bearer $liveToken');
      expect(request['path'], '/ai-proxy');

      final body = request['body'] as Map<String, dynamic>;
      expect(body['task'], 'explain');
      expect(body['indonesian'], false);
      expect(body['topName'], 'Option A');
      final computed = (body['computedLines'] as List).join('\n');
      // Data SAW harus benar, bukan angka karangan.
      expect(computed, contains('Option A'));
      expect(computed, contains('10000000'));
      expect(computed, contains('normalized'));
      expect(computed, contains('weight 50.0%'));
      // Prompt dan API key provider tidak pernah dikirim dari aplikasi.
      expect(body.containsKey('messages'), isFalse);
      expect(request.toString(), isNot(contains('sk-')));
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
      aiService: AiAnalysisService(endpoint: liveUrl, accessToken: liveToken),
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
