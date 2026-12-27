import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Scans a compiled Flutter build for AI provider secrets and direct calls.
///
/// Build the web app first, ideally with canary values so the scan can prove
/// that --dart-define secrets are not copied into the build:
///
/// ```bash
/// flutter build web \
///   --dart-define=AI_API_KEY=sk-CANARY1234567890 \
///   --dart-define=AI_API_BASE_URL=https://ai.sumopod.com/v1
/// AI_BUILD_CANARY=sk-CANARY1234567890 flutter test test/ai_security_build_test.dart
/// ```
///
/// Optional `AI_BUILD_DIR` points to another build folder (default `build/web`).
/// The test is skipped when the build folder does not exist.
void main() {
  final buildPath = Platform.environment['AI_BUILD_DIR'] ?? 'build/web';
  final buildDir = Directory(buildPath);
  final canaries = (Platform.environment['AI_BUILD_CANARY'] ?? '')
      .split(',')
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toList();

  final isTextFile = RegExp(
    r'\.(js|mjs|html|json|css|txt|xml|yaml|yml|map)$',
    caseSensitive: false,
  );

  test(
    'compiled build has no AI provider key, provider URL, or direct endpoint',
    () {
      expect(buildDir.existsSync(), isTrue);
      final files = buildDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => isTextFile.hasMatch(file.path))
          .toList();
      expect(files, isNotEmpty);

      final forbidden = <String>[
        'ai.sumopod.com',
        'api-services.sumopod.com',
        'AI_API_KEY',
        'AI_API_BASE_URL',
        'chat/completions',
        ...canaries,
      ];
      final keyPattern = RegExp(r'sk-[A-Za-z0-9_-]{16,}');

      final hits = <String>[];
      for (final file in files) {
        final text = file.readAsStringSync(encoding: latin1);
        for (final needle in forbidden) {
          if (text.contains(needle)) {
            hits.add('${file.path}: contains "$needle"');
          }
        }
        final keyMatch = keyPattern.firstMatch(text);
        if (keyMatch != null) {
          hits.add('${file.path}: contains key-like "${keyMatch.group(0)}"');
        }
      }

      expect(
        hits,
        isEmpty,
        reason: 'Build output must not contain provider secrets or URLs:\n'
            '${hits.join('\n')}',
      );
    },
    skip: buildDir.existsSync()
        ? false
        : 'Build folder $buildPath not found. Run flutter build web first.',
  );
}
