// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/app.dart';
import 'package:mychoice_app/features/alternative_management/data/datasources/alternative_datasource.dart';
import 'package:mychoice_app/features/category_selection/data/datasources/category_datasource.dart';
import 'package:mychoice_app/screens/decision/create_decision_screen.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyChoiceApp());

    // Verify that splash screen is shown initially
    expect(find.text('MyChoice'), findsOneWidget);
  });

  testWidgets('catalog has options for every category subcategory', (
    WidgetTester tester,
  ) async {
    final categories = await MockCategoryDataSource().getCategories();
    final dataSource = MockAlternativeDataSource();

    for (final category in categories) {
      for (final subcategory in category.subcategories) {
        final options = await dataSource.getCatalogAlternatives(subcategory.id);
        expect(
          options,
          isNotEmpty,
          reason: 'No options found for ${category.name} / ${subcategory.name}',
        );
      }
    }
  });

  testWidgets('Basic decision blocks a fourth option and shows upgrade popup', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(const MaterialApp(home: CreateDecisionScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Technology'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Laptop'));
    await tester.pumpAndSettle();

    for (var index = 0; index < 3; index++) {
      await tester.tap(find.text('+ Add').first);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('+ Add').first);
    await tester.pumpAndSettle();

    expect(find.text('Options Compared (3)'), findsOneWidget);
    expect(find.text('Batas pilihan tercapai'), findsOneWidget);
    expect(
      find.text(
        'Paket Basic hanya dapat membandingkan maksimal 3 pilihan. '
        'Untuk menambahkan pilihan ke-4, diperlukan paket Premium. '
        'Hapus salah satu pilihan atau upgrade ke Premium.',
      ),
      findsOneWidget,
    );
    expect(find.text('3 pilihan'), findsOneWidget);
    expect(find.text('Hingga 10'), findsOneWidget);
    expect(find.text('Upgrade Premium'), findsOneWidget);

    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('options follow the selected category and subcategory', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(const MaterialApp(home: CreateDecisionScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Education'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Course'));
    await tester.pumpAndSettle();
    expect(find.text('Coursera ML Specialization'), findsOneWidget);

    await tester.ensureVisible(find.text('Certification'));
    await tester.tap(find.text('Certification'));
    await tester.pumpAndSettle();
    expect(find.text('AWS Solutions Architect'), findsOneWidget);
    expect(find.text('Coursera ML Specialization'), findsNothing);

    await tester.ensureVisible(find.text('Bootcamp'));
    await tester.tap(find.text('Bootcamp'));
    await tester.pumpAndSettle();
    expect(find.text('Hacktiv8'), findsOneWidget);
    expect(find.text('AWS Solutions Architect'), findsNothing);

    await tester.ensureVisible(find.text('Technology'));
    await tester.tap(find.text('Technology'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Laptop'));
    await tester.tap(find.text('Laptop'));
    await tester.pumpAndSettle();
    expect(find.text('Dell XPS 13'), findsOneWidget);
    expect(find.text('Hacktiv8'), findsNothing);

    await tester.ensureVisible(find.text('Fashion'));
    await tester.tap(find.text('Fashion'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Shoes'));
    await tester.tap(find.text('Shoes'));
    await tester.pumpAndSettle();
    expect(find.text('Nike Air Max'), findsOneWidget);
    expect(find.text('Dell XPS 13'), findsNothing);

    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('decision creation reviews, processes, and opens results', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    await tester.pumpWidget(const MaterialApp(home: CreateDecisionScreen()));

    final makeDecisionButton = find.text('Make a Decision');
    await tester.ensureVisible(makeDecisionButton);
    await tester.tap(makeDecisionButton);
    await tester.pumpAndSettle();

    expect(find.text('Almost done! 🎉'), findsOneWidget);
    await tester.tap(find.text('Start Calculation'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 3500));
    await tester.pump();

    expect(find.text('Decision Results'), findsOneWidget);
    await tester.tap(find.text('Decision Results').last);
    await tester.pumpAndSettle();

    expect(find.text('Decision Results'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Decision'), findsOneWidget);

    await tester.binding.setSurfaceSize(null);
  });
}
