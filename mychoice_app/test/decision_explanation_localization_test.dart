import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mychoice_app/features/alternative_management/domain/entities/alternative.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/decision_engine/data/datasources/saw_calculator.dart';
import 'package:mychoice_app/features/decision_engine/data/services/ai_analysis_service.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/decision_engine/domain/services/decision_explanation_localizer.dart';

void main() {
  group('DecisionExplanationLocalizer', () {
    test('translates every stored template and keeps all placeholders', () {
      final files = [
        'supabase/migrations/20261213000000_seed_decision_explanation_templates.sql',
        'supabase/migrations/20261222000000_seed_equal_priority_decision_explanation_templates.sql',
      ];
      final templates = <String>[];
      for (final path in files) {
        final sql = File(path).readAsStringSync();
        final matches = RegExp(
          r"'(\{\{summary\}\}[^']*)'",
        ).allMatches(sql);
        templates.addAll(matches.map((m) => m.group(1)!));
      }

      expect(templates.length, 36);
      for (final template in templates) {
        final translated = DecisionExplanationLocalizer.translate(template);
        expect(translated, isNotNull, reason: template);
        for (final placeholder in [
          '{{summary}}',
          '{{head_to_head}}',
          '{{top}}',
          '{{key_insight}}',
        ]) {
          expect(translated, contains(placeholder), reason: template);
        }
        expect(translated, isNot(contains('With equal priorities')));
        expect(translated, isNot(contains('For a ')));
        expect(translated, contains('dan {{top}}'));
      }
    });

    test('translates the equal-priority laptop template', () {
      final translated = DecisionExplanationLocalizer.translate(
        '{{summary}} {{head_to_head}} With equal priorities, price, memory, '
        'storage, processor class, battery life and weight count the same for '
        'a laptop, and {{top}} has the best overall balance across those '
        'criteria. {{key_insight}}',
      );
      expect(translated, isNotNull);
      expect(translated, contains('Dengan prioritas sama, harga, memori'));
      expect(translated, contains('daya tahan baterai, dan berat'));
      expect(translated, contains('untuk laptop'));
    });

    test('unknown custom template is left unchanged (returns null)', () {
      expect(
        DecisionExplanationLocalizer.translate('{{top}} wins. {{summary}}'),
        isNull,
      );
    });
  });

  group('AiAnalysisService language', () {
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

    test('sends an Indonesian explain task to the proxy', () async {
      final captured = <Map<String, dynamic>>[];
      String? authHeader;
      final client = MockClient((request) async {
        captured.add(jsonDecode(request.body) as Map<String, dynamic>);
        authHeader = request.headers['Authorization'];
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'content': 'Jawaban Indonesia.'},
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final ai = AiAnalysisService(
        client: client,
        endpoint: 'https://example.test/functions/v1/ai-proxy',
        accessToken: 'test-token',
      );

      final text = await ai.explain(
        result: result,
        matrix: matrix,
        criteriaMap: criteriaMap,
        weights: weights,
        category: 'Technology',
        subcategory: 'Laptop',
        indonesian: true,
      );

      expect(text, 'Jawaban Indonesia.');
      expect(authHeader, 'Bearer test-token');
      final payload = captured.single;
      expect(payload['task'], 'explain');
      expect(payload['indonesian'], isTrue);
      expect(payload['topName'], 'Option A');
      final lines = (payload['computedLines'] as List).join('\n');
      expect(lines, contains('Option A'));
      expect(lines, contains('10000000'));
      // The app never sends provider prompts, model names or API keys.
      expect(payload.containsKey('messages'), isFalse);
      expect(payload.containsKey('model'), isFalse);
      expect(payload.toString(), isNot(contains('sk-')));
    });

    test('sends English explain task by default', () async {
      Map<String, dynamic>? capturedBody;
      final client = MockClient((request) async {
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'content': 'English answer.'},
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final ai = AiAnalysisService(
        client: client,
        endpoint: 'https://example.test/functions/v1/ai-proxy',
        accessToken: 'test-token',
      );

      await ai.explain(
        result: result,
        matrix: matrix,
        criteriaMap: criteriaMap,
        weights: weights,
        category: 'Technology',
        subcategory: 'Laptop',
      );

      expect(capturedBody?['task'], 'explain');
      expect(capturedBody?['indonesian'], isFalse);
    });

    test('is not configured without a proxy URL', () {
      const ai = AiAnalysisService(endpoint: '');
      expect(ai.isConfigured, isFalse);
    });

    test('asks the user to sign in without a session token', () async {
      const ai = AiAnalysisService(
        endpoint: 'https://example.test/functions/v1/ai-proxy',
        accessToken: '',
      );
      await expectLater(
        ai.explain(
          result: result,
          matrix: matrix,
          criteriaMap: criteriaMap,
          weights: weights,
          category: 'Technology',
          subcategory: 'Laptop',
        ),
        throwsA(
          isA<AiAnalysisException>().having(
            (e) => e.message,
            'message',
            contains('Sign in'),
          ),
        ),
      );
    });
  });
}
