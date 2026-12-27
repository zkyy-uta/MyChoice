import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _codeOnly(String source, {String commentPrefix = '//'}) {
  return source
      .split('\n')
      .where((line) => !line.trimLeft().startsWith(commentPrefix))
      .join('\n');
}

void main() {
  test('client Dart code has no AI provider key or provider URL', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    expect(files, isNotEmpty);
    for (final file in files) {
      final code = _codeOnly(file.readAsStringSync());
      expect(code, isNot(contains('AI_API_KEY')), reason: file.path);
      expect(code, isNot(contains('ai.sumopod.com')), reason: file.path);
      expect(code, isNot(contains('api-services.sumopod.com')), reason: file.path);
      expect(code, isNot(contains('AI_API_BASE_URL')), reason: file.path);
      // No direct provider chat endpoint anywhere in the app.
      expect(code, isNot(contains('chat/completions')), reason: file.path);
      expect(
        RegExp(r'sk-[A-Za-z0-9]{8,}').hasMatch(code),
        isFalse,
        reason: file.path,
      );
    }
  });

  test('app only reads public AI proxy URL from the build environment', () {
    final keys = <String>{};
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    for (final file in files) {
      final code = _codeOnly(file.readAsStringSync());
      for (final match in RegExp(
        r'''String\.fromEnvironment\(\s*['"]([^'"]+)['"]''',
      ).allMatches(code)) {
        keys.add(match.group(1)!);
      }
    }
    expect(keys, contains('AI_PROXY_URL'));
    expect(keys, isNot(contains('AI_API_KEY')));
    expect(keys, isNot(contains('AI_API_BASE_URL')));
    expect(keys, isNot(contains('AI_MODEL')));
  });

  test('AI services send requests only to the configured proxy', () {
    for (final path in [
      'lib/features/decision_engine/data/services/ai_analysis_service.dart',
      'lib/features/decision_engine/data/services/ai_weight_suggestion_service.dart',
    ]) {
      final code = _codeOnly(File(path).readAsStringSync());
      expect(code, contains('Uri.parse(_proxyUrl)'), reason: path);
      expect(code, isNot(contains('http://')), reason: path);
      expect(code, isNot(contains('https://')), reason: path);
      expect(code, isNot(contains('chat/completions')), reason: path);
    }
  });

  test('example env has no AI provider key or provider URL', () {
    final example = _codeOnly(
      File('.env.example').readAsStringSync(),
      commentPrefix: '#',
    );
    expect(example, isNot(contains('AI_API_KEY')));
    expect(example, isNot(contains('AI_API_BASE_URL')));
    expect(example, isNot(contains('sumopod')));
    expect(RegExp(r'sk-[A-Za-z0-9]{8,}').hasMatch(example), isFalse);
  });

  test('edge function keeps provider key on the server', () {
    final fn = File('supabase/functions/ai-proxy/index.ts').readAsStringSync();
    expect(fn, contains('Deno.env.get("AI_API_KEY")'));
    expect(fn, contains('auth'));
    expect(fn, contains('getUser(accessToken)'));
    expect(fn, contains('consume_ai_quota'));
    expect(fn, contains('checkMinuteLimit'));
  });
}
