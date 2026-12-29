import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/features/alternative_management/domain/entities/alternative.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/decision_engine/data/datasources/saw_calculator.dart';
import 'package:mychoice_app/features/decision_engine/data/services/ai_analysis_service.dart';
import 'package:mychoice_app/features/decision_engine/data/services/decision_explanation_service.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_explanation.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_result.dart';
import 'package:mychoice_app/features/decision_engine/domain/repositories/decision_explanation_template_repository.dart';

void main() {
  setUp(DecisionExplanationService.clearCache);

  test('a saved template is used and AI is not called', () async {
    final fixture = _fixture();
    final template = _FakeTemplateRepository(
      '{{top}} scored {{top_score}}. {{summary}}',
    );
    final ai = _FakeAiService(configured: true, text: 'AI answer');
    final service = DecisionExplanationService(
      templateRepository: template,
      aiService: ai,
    );

    final explanation = await service.prepare(
      result: fixture.result,
      matrix: fixture.matrix,
      criteriaMap: fixture.criteriaMap,
      weights: fixture.weights,
      category: 'Technology',
      subcategory: 'Laptop',
    );

    expect(explanation.source, DecisionExplanationSource.template);
    expect(explanation.text, contains('Option A'));
    expect(template.calls, 1);
    expect(ai.calls, 0);
  });

  test('without a template AI is called automatically', () async {
    final fixture = _fixture();
    final ai = _FakeAiService(configured: true, text: 'AI answer');
    final service = DecisionExplanationService(
      templateRepository: _FakeTemplateRepository(null),
      aiService: ai,
    );

    final explanation = await service.prepare(
      result: fixture.result,
      matrix: fixture.matrix,
      criteriaMap: fixture.criteriaMap,
      weights: fixture.weights,
      category: 'Technology',
      subcategory: 'Smartphone',
    );

    expect(explanation.source, DecisionExplanationSource.ai);
    expect(explanation.text, 'AI answer');
    expect(ai.calls, 1);
  });

  test('AI failure falls back to the prepared explanation', () async {
    final fixture = _fixture();
    final service = DecisionExplanationService(
      templateRepository: _FakeTemplateRepository(null),
      aiService: _FakeAiService(configured: true, fail: true),
    );

    final explanation = await service.prepare(
      result: fixture.result,
      matrix: fixture.matrix,
      criteriaMap: fixture.criteriaMap,
      weights: fixture.weights,
      category: 'Technology',
      subcategory: 'Tablet',
    );

    expect(explanation.source, DecisionExplanationSource.prepared);
    expect(explanation.text, contains('Option A'));
  });

  test('builds a stable priority signature', () {
    final fixture = _fixture();
    final signature = DecisionExplanationService.buildSignature(
      criteriaMap: fixture.criteriaMap,
      weights: fixture.weights,
    );
    expect(signature, 'price=50|ram=50');
  });

  test('signature uses the user priorities, not normalized weights', () {
    final fixture = _fixture();
    final signature = DecisionExplanationService.buildSignature(
      criteriaMap: fixture.criteriaMap,
      weights: fixture.weights,
      priorities: {'Price': 25, 'Screen Size': 20, 'RAM': 55},
    );
    expect(signature, 'price=25|ram=55|screen_size=20');
  });

  test('template lookup receives the priority signature', () async {
    final fixture = _fixture();
    final template = _FakeTemplateRepository('{{top}} wins. {{key_insight}}');
    final service = DecisionExplanationService(
      templateRepository: template,
      aiService: _FakeAiService(configured: true, text: 'AI answer'),
    );

    final explanation = await service.prepare(
      result: fixture.result,
      matrix: fixture.matrix,
      criteriaMap: fixture.criteriaMap,
      weights: fixture.weights,
      category: 'Technology',
      subcategory: 'Laptop',
      priorities: {'Price': 30, 'RAM': 70},
    );

    expect(explanation.source, DecisionExplanationSource.template);
    expect(template.lastSignature, 'price=30|ram=70');
  });
}

class _FakeTemplateRepository implements DecisionExplanationTemplateRepository {
  _FakeTemplateRepository(this.text);

  final String? text;
  int calls = 0;
  String? lastSignature;

  @override
  Future<String?> findExplanation({
    required String subcategory,
    required String prioritySignature,
  }) async {
    calls++;
    lastSignature = prioritySignature;
    return text;
  }
}

class _FakeAiService extends AiAnalysisService {
  _FakeAiService({
    required this.configured,
    this.text = 'prepared',
    this.fail = false,
  });

  final bool configured;
  final String text;
  final bool fail;
  int calls = 0;

  @override
  bool get isConfigured => configured;

  @override
  Future<String> explain({
    required DecisionResult result,
    required DecisionMatrix matrix,
    required Map<String, Criterion> criteriaMap,
    required Map<String, double> weights,
    required String category,
    required String subcategory,
  }) async {
    calls++;
    if (fail) throw const AiAnalysisException('boom');
    return text;
  }
}

class _Fixture {
  _Fixture({
    required this.result,
    required this.matrix,
    required this.criteriaMap,
    required this.weights,
  });

  final DecisionResult result;
  final DecisionMatrix matrix;
  final Map<String, Criterion> criteriaMap;
  final Map<String, double> weights;
}

_Fixture _fixture() {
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
  return _Fixture(
    result: result,
    matrix: matrix,
    criteriaMap: criteriaMap,
    weights: weights,
  );
}
