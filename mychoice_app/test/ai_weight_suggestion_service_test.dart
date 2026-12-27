import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mychoice_app/features/decision_engine/data/services/ai_weight_suggestion_service.dart';

void main() {
  test('parses the recommendation and keeps the criterion order', () async {
    final client = MockClient((request) async {
      expect(
        request.url.toString(),
        'https://example.test/functions/v1/ai-proxy',
      );
      expect(request.headers['Authorization'], 'Bearer test-token');
      expect(request.headers['apikey'], isNotEmpty);
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['task'], 'suggest');
      expect(body['category'], 'Technology');
      expect(body['subcategory'], 'Laptop');
      expect(body['purpose'], 'Work outside the office');
      expect(body['decisionKey'], 'decision-1');
      expect(body['language'], 'id');
      expect(body['criteria'], [
        {'name': 'Price', 'type': 'Cost'},
        {'name': 'Battery life', 'type': 'Benefit'},
      ]);
      // The app never sends provider prompts, model names or API keys.
      expect(body.containsKey('messages'), isFalse);
      expect(body.containsKey('model'), isFalse);
      expect(request.body, isNot(contains('sk-')));
      return http.Response(
        jsonEncode({
          'suggestionQuota': {'remaining': 1, 'limit': 2},
          'choices': [
            {
              'message': {
                'content': jsonEncode({
                  'summary': 'Balanced for daily use.',
                  'explanation':
                      'Battery life is high because the purpose is work '
                      'outside the office; price stays lower to keep the budget.',
                  'weights': [
                    {
                      'criterion': 'Battery life',
                      'weight': 60,
                      'reason': 'Long battery life is the main need.',
                    },
                    {
                      'criterion': 'Price (Cost)',
                      'weight': 40,
                      'reason': 'Keep the cost within budget.',
                    },
                  ],
                }),
              },
            },
          ],
        }),
        200,
      );
    });
    final service = AiWeightSuggestionService(
      client: client,
      endpoint: 'https://example.test/functions/v1/ai-proxy',
      accessToken: 'test-token',
    );

    final suggestion = await service.suggest(
      category: 'Technology',
      subcategory: 'Laptop',
      criteria: const ['Price', 'Battery life'],
      purpose: 'Work outside the office',
      decisionKey: 'decision-1',
      language: 'id',
    );

    expect(suggestion.weights.map((w) => w.criterion), [
      'Price',
      'Battery life',
    ]);
    expect(suggestion.weights.map((w) => w.weight), [40, 60]);
    expect(suggestion.summary, 'Balanced for daily use.');
    expect(suggestion.explanation, contains('Battery life is high'));
    expect(suggestion.remainingRetries, 1);
    expect(suggestion.maxRetries, 1);
  });

  test('rejects a total that is not 100', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'choices': [
            {
              'message': {
                'content': jsonEncode({
                  'summary': 'Wrong total.',
                  'weights': [
                    {'criterion': 'Price', 'weight': 50, 'reason': 'x'},
                    {'criterion': 'RAM', 'weight': 20, 'reason': 'y'},
                  ],
                }),
              },
            },
          ],
        }),
        200,
      );
    });
    final service = AiWeightSuggestionService(
      client: client,
      endpoint: 'https://example.test/functions/v1/ai-proxy',
      accessToken: 'test-token',
    );

    await expectLater(
      service.suggest(
        category: 'Technology',
        subcategory: 'Laptop',
        criteria: const ['Price', 'RAM'],
      ),
      throwsA(isA<AiWeightSuggestionException>()),
    );
  });

  test('asks the user to sign in when there is no session token', () async {
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      return http.Response('{}', 500);
    });
    final service = AiWeightSuggestionService(
      client: client,
      endpoint: 'https://example.test/functions/v1/ai-proxy',
      accessToken: '',
    );

    await expectLater(
      service.suggest(
        category: 'Technology',
        subcategory: 'Laptop',
        criteria: const ['Price', 'RAM'],
      ),
      throwsA(
        isA<AiWeightSuggestionException>().having(
          (e) => e.message,
          'message',
          contains('Sign in'),
        ),
      ),
    );
    expect(calls, 0);
  });

  test(
    'shows the server error message when the proxy rejects a request',
    () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'error': 'Daily AI limit reached. Try again tomorrow.'}),
          429,
          headers: {'content-type': 'application/json'},
        );
      });
      final service = AiWeightSuggestionService(
        client: client,
        endpoint: 'https://example.test/functions/v1/ai-proxy',
        accessToken: 'test-token',
      );

      await expectLater(
        service.suggest(
          category: 'Technology',
          subcategory: 'Laptop',
          criteria: const ['Price', 'RAM'],
        ),
        throwsA(
          isA<AiWeightSuggestionException>().having(
            (e) => e.message,
            'message',
            'Daily AI limit reached. Try again tomorrow.',
          ),
        ),
      );
    },
  );

  test('rejects extra or missing criteria from the AI', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'choices': [
            {
              'message': {
                'content': jsonEncode({
                  'weights': [
                    {'criterion': 'Price', 'weight': 50, 'reason': 'x'},
                    {'criterion': 'Weight', 'weight': 50, 'reason': 'y'},
                  ],
                }),
              },
            },
          ],
        }),
        200,
      );
    });
    final service = AiWeightSuggestionService(
      client: client,
      endpoint: 'https://example.test/functions/v1/ai-proxy',
      accessToken: 'test-token',
    );

    await expectLater(
      service.suggest(
        category: 'Technology',
        subcategory: 'Laptop',
        criteria: const ['Price', 'RAM'],
      ),
      throwsA(isA<AiWeightSuggestionException>()),
    );
  });
}
