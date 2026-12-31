import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/screens/user/decision/create_decision_screen.dart';

void main() {
  testWidgets('Learning Method shows a preference and value mapping preview', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 2200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: CreateDecisionScreen(
          initialCategory: 'Education',
          initialSubcategory: 'Course',
          initialOptions: ['Program A', 'Program B'],
          initialSpecs: {
            'Program A': {
              'Price': '1000000',
              'Learning Method': 'Online self-paced',
            },
            'Program B': {
              'Price': '1500000',
              'Learning Method': 'Online live / online class',
            },
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final methodTile = find.widgetWithText(CheckboxListTile, 'Learning Method');
    await tester.ensureVisible(methodTile);
    await tester.tap(methodTile);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Which learning method do you prioritize?'),
      findsOneWidget,
    );
    expect(find.textContaining('Value mapping preview'), findsNothing);

    final selfPaced = find.byKey(
      const Key('preference-Learning Method-Self-paced'),
    );
    await tester.ensureVisible(selfPaced);
    await tester.tap(selfPaced);
    await tester.pumpAndSettle();

    expect(find.text('Your preference: Self-paced'), findsOneWidget);
    expect(find.text('Value mapping preview'), findsOneWidget);
    // Mapping Self-paced: Program A = 5, Program B = 1.
    expect(find.text('Program A'), findsWidgets);
    expect(find.text('Program B'), findsWidgets);
  });

  testWidgets('Learning Method is hidden when all options use one method', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 2200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: CreateDecisionScreen(
          initialCategory: 'Education',
          initialSubcategory: 'Course',
          initialOptions: ['Program A', 'Program B'],
          initialSpecs: {
            'Program A': {
              'Price': '1000000',
              'Learning Method': 'Online self-paced',
            },
            'Program B': {
              'Price': '1500000',
              'Learning Method': 'Online – self-paced',
            },
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Kedua opsi sama-sama Self-paced: kriteria tidak boleh tampil.
    expect(
      find.widgetWithText(CheckboxListTile, 'Learning Method'),
      findsNothing,
    );
  });

  testWidgets('Learning Method only offers methods present in the options', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 2200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: CreateDecisionScreen(
          initialCategory: 'Education',
          initialSubcategory: 'Course',
          initialOptions: ['Program A', 'Program B'],
          initialSpecs: {
            'Program A': {
              'Price': '1000000',
              'Learning Method': 'Online self-paced',
            },
            'Program B': {
              'Price': '1500000',
              'Learning Method': 'Online live / online class',
            },
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final methodTile = find.widgetWithText(CheckboxListTile, 'Learning Method');
    await tester.ensureVisible(methodTile);
    await tester.tap(methodTile);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('preference-Learning Method-Self-paced')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('preference-Learning Method-Live online')),
      findsOneWidget,
    );
    // Computer-based exam tidak ada di opsi terpilih, jadi tidak ditawarkan.
    expect(
      find.byKey(const Key('preference-Learning Method-Computer-based exam')),
      findsNothing,
    );
  });

  testWidgets('Fashion Color splits variant values and previews the score', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: CreateDecisionScreen(
          initialCategory: 'Fashion',
          initialSubcategory: 'Upperwear',
          initialOptions: ['Outfit A', 'Outfit B'],
          initialSpecs: {
            'Outfit A': {'Price': '200000', 'Color': 'Black; White'},
            'Outfit B': {'Price': '150000', 'Color': 'Black; Blue'},
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final colorTile = find.widgetWithText(CheckboxListTile, 'Color');
    await tester.ensureVisible(colorTile);
    await tester.tap(colorTile);
    await tester.pumpAndSettle();

    // Pilihan dipecah dari "Black; White" menjadi nilai tunggal.
    expect(find.byKey(const Key('preference-Color-White')), findsOneWidget);
    expect(find.byKey(const Key('preference-Color-Blue')), findsOneWidget);
    expect(
      find.byKey(const Key('preference-Color-Black; White')),
      findsNothing,
    );

    final white = find.byKey(const Key('preference-Color-White'));
    await tester.ensureVisible(white);
    await tester.tap(white);
    await tester.pumpAndSettle();

    expect(find.text('Your preference: White'), findsOneWidget);
    expect(find.text('Value mapping preview'), findsOneWidget);
    expect(find.textContaining('Best for users who prefer this color.'),
        findsOneWidget);
  });

  testWidgets('Material stays available when one selected option has no material', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 2600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: CreateDecisionScreen(
          initialCategory: 'Fashion',
          initialSubcategory: 'Upperwear',
          initialOptions: ['Outfit A', 'Outfit B', 'Outfit C'],
          initialSpecs: {
            'Outfit A': {'Price': '200000', 'Material': 'Cotton'},
            'Outfit B': {'Price': '150000', 'Material': 'Polyester'},
            'Outfit C': {'Price': '100000'},
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final materialTile = find.widgetWithText(CheckboxListTile, 'Material');
    expect(materialTile, findsOneWidget);
    await tester.ensureVisible(materialTile);
    await tester.tap(materialTile);
    await tester.pumpAndSettle();

    final cotton = find.byKey(const Key('preference-Material-Cotton'));
    await tester.ensureVisible(cotton);
    await tester.tap(cotton);
    await tester.pumpAndSettle();

    expect(find.text('Your preference: Cotton'), findsOneWidget);
    expect(
      find.textContaining('No material data for Outfit C'),
      findsOneWidget,
    );
    expect(find.text('No data recorded'), findsOneWidget);
  });

  testWidgets('Fashion Color is hidden when all selected options match', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: CreateDecisionScreen(
          initialCategory: 'Fashion',
          initialSubcategory: 'Upperwear',
          initialOptions: ['Outfit A', 'Outfit B'],
          initialSpecs: {
            'Outfit A': {'Price': '200000', 'Color': 'Black'},
            'Outfit B': {'Price': '150000', 'Color': 'black'},
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.widgetWithText(CheckboxListTile, 'Color'), findsNothing);
  });

  testWidgets('Education Level is optional and hidden when all values match', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final screen = const MaterialApp(
      home: CreateDecisionScreen(
        initialCategory: 'Education',
        initialSubcategory: 'Course',
        initialOptions: ['Course A', 'Course B'],
        initialSpecs: {
          'Course A': {'Price': '1000000', 'Level': 'Beginner'},
          'Course B': {'Price': '1500000', 'Level': 'Beginner'},
        },
      ),
    );
    await tester.pumpWidget(screen);
    await tester.pumpAndSettle();

    // Level hanya satu nilai, jadi tidak masuk hitungan SAW.
    expect(find.widgetWithText(CheckboxListTile, 'Level'), findsNothing);
  });

  test('normalizeInitialWeights membuat total bobot awal langsung 100%', () {
    // Preset Price 30 + kriteria katalog Material (sementara 50) = 80.
    final two = normalizeInitialWeights({'Price': 30, 'Material': 50});
    expect(two['Price'], 37.5);
    expect(two['Material'], 62.5);
    expect(two.values.reduce((a, b) => a + b), closeTo(100, 0.001));

    // Preset Price 30 + Weight 10 + kriteria katalog Material (sementara 33.3).
    final three = normalizeInitialWeights({
      'Price': 30,
      'Weight': 10,
      'Material': 100 / 3,
    });
    expect(three.values.reduce((a, b) => a + b), closeTo(100, 0.001));
    // Rasio tetap: Price > Weight, Material tetap terbesar.
    expect(three['Price']! > three['Weight']!, isTrue);
    expect(three['Material']! > three['Price']!, isTrue);

    // Bobot nol semua: bagi rata.
    final zero = normalizeInitialWeights({'A': 0, 'B': 0, 'C': 0});
    expect(zero, {'A': 33.3, 'B': 33.3, 'C': 33.4});
    expect(zero.values.reduce((a, b) => a + b), closeTo(100, 0.001));

    // Bobot yang sudah 100 tidak berubah.
    expect(normalizeInitialWeights({'Price': 60, 'RAM': 40}), {
      'Price': 60.0,
      'RAM': 40.0,
    });
  });
}
