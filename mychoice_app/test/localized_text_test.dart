import 'package:flutter/material.dart' hide Text;
import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/core/localization/app_language.dart';
import 'package:mychoice_app/core/localization/localized_text.dart';

void main() {
  Widget app(AppLanguage language, Widget child) {
    return AppLanguageScope(
      language: language,
      child: MaterialApp(home: Scaffold(body: child)),
    );
  }

  testWidgets('English keeps the source text', (tester) async {
    await tester.pumpWidget(app(AppLanguage.english, const Text('Log In')));
    expect(find.text('Log In'), findsOneWidget);
  });

  testWidgets('Indonesian translates every Text widget', (tester) async {
    await tester.pumpWidget(
      app(
        AppLanguage.indonesian,
        const Column(
          children: [
            Text('Log In'),
            Text('Detailed Analysis'),
            Text('Total: 100%'),
            Text('Options Compared (2)'),
            Text('3 options'),
          ],
        ),
      ),
    );
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Analisis Detail'), findsOneWidget);
    expect(find.text('Total: 100%'), findsOneWidget);
    expect(find.text('Opsi Dibandingkan (2)'), findsOneWidget);
    expect(find.text('3 opsi'), findsOneWidget);
  });
}
