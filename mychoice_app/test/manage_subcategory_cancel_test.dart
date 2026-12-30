import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/features/admin_catalog/domain/entities/admin_catalog_data.dart';
import 'package:mychoice_app/features/admin_catalog/domain/repositories/admin_catalog_repository.dart';
import 'package:mychoice_app/screens/admin/catalogue/manage_subcategory_screen.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('cancelling an option sheet keeps the management screen usable', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(500, 900));
    await tester.pumpWidget(_managementApp());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('+ Add Option'));
    await tester.tap(find.text('+ Add Option'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Test option');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Test option'), findsNothing);
    expect(find.text('+ Add Option'), findsOneWidget);

    await tester.ensureVisible(find.text('+ Add Criteria'));
    await tester.tap(find.text('+ Add Criteria'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Test criteria');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Test criteria'), findsNothing);

    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('Save Changes sends edited criterion to the fake repository', (
    WidgetTester tester,
  ) async {
    final repository = _FakeAdminCatalogRepository(withTestCriterion: true);
    await tester.binding.setSurfaceSize(const Size(500, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_managementApp(repository: repository));
    await tester.pumpAndSettle();

    // The criterion card is tappable; no pencil icon is needed.
    await tester.ensureVisible(find.text('RAM'));
    await tester.tap(find.text('RAM'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Criteria'), findsOneWidget);

    final sheet = find.byType(BottomSheet);
    final fields = find.descendant(
      of: sheet,
      matching: find.byType(TextField),
    );
    expect(fields, findsNWidgets(2));

    await tester.enterText(fields.at(0), 'RAM Test');
    await tester.enterText(fields.at(1), 'score');

    // Test all three editable fields: name, Benefit/Cost, and unit.
    final costChoice = find.descendant(
      of: sheet,
      matching: find.text('Cost'),
    );
    await tester.ensureVisible(costChoice);
    await tester.tap(costChoice);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save Changes'));
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    // Nothing must be saved before confirming the second dialog.
    expect(find.text('Save criteria changes?'), findsOneWidget);
    expect(repository.lastUpdatedId, isNull);

    await tester.tap(find.widgetWithText(FilledButton, 'Save Changes'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(repository.lastUpdatedId, 1);
    expect(repository.lastUpdatedCategory, 'Technology');
    expect(repository.lastUpdatedSubcategory, 'Laptop');
    expect(repository.lastUpdatedName, 'RAM Test');
    expect(repository.lastUpdatedType, 'Cost');
    expect(repository.lastUpdatedUnit, 'score');

    // After reloading, the fake catalog returns the updated criterion.
    expect(repository.criteria.single.name, 'RAM Test');
    expect(repository.criteria.single.type, 'Cost');
    expect(repository.criteria.single.unit, 'score');
    expect(repository.criteria.single.attributeKey, 'ram');
    expect(find.text('RAM Test'), findsOneWidget);
  });

  testWidgets('confirm Delete Criteria removes a fake criterion', (
    WidgetTester tester,
  ) async {
    final repository = _FakeAdminCatalogRepository(withTestCriterion: true);
    await tester.binding.setSurfaceSize(const Size(500, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_managementApp(repository: repository));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('RAM'));
    await tester.tap(find.text('RAM'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Criteria'), findsOneWidget);

    await tester.tap(find.text('Delete Criteria'));
    await tester.pumpAndSettle();

    // Pressing the button in the sheet only opens a confirmation dialog.
    expect(find.text('Delete Criteria?'), findsOneWidget);
    expect(repository.lastDeletedId, isNull);
    expect(repository.criteria, hasLength(1));

    await tester.tap(find.widgetWithText(TextButton, 'Delete Criteria'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(repository.lastDeletedId, 1);
    expect(repository.lastDeletedCategory, 'Technology');
    expect(repository.lastDeletedSubcategory, 'Laptop');
    expect(repository.criteria, isEmpty);
    expect(find.text('RAM'), findsNothing);
  });

  testWidgets('back button returns from category management', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      Provider<AdminCatalogRepository>.value(
        value: _FakeAdminCatalogRepository(),
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ManageSubcategoryScreen(
                          subcategory: 'Laptop',
                        ),
                      ),
                    );
                  },
                  child: const Text('Open management'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open management'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Open management'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Widget _managementApp({_FakeAdminCatalogRepository? repository}) =>
    Provider<AdminCatalogRepository>.value(
      value: repository ?? _FakeAdminCatalogRepository(),
      child: const MaterialApp(
        home: ManageSubcategoryScreen(subcategory: 'Laptop'),
      ),
    );

class _FakeAdminCatalogRepository implements AdminCatalogRepository {
  _FakeAdminCatalogRepository({bool withTestCriterion = false}) {
    if (withTestCriterion) {
      _criteria.add(
        AdminCatalogCriterion(
          id: 1,
          name: 'RAM',
          type: 'Benefit',
          unit: 'GB',
          attributeKey: 'ram',
        ),
      );
    }
  }

  final List<AdminCatalogCriterion> _criteria = [];
  List<AdminCatalogCriterion> get criteria =>
      List<AdminCatalogCriterion>.unmodifiable(_criteria);

  int? lastUpdatedId;
  String? lastUpdatedCategory;
  String? lastUpdatedSubcategory;
  String? lastUpdatedName;
  String? lastUpdatedType;
  String? lastUpdatedUnit;

  int? lastDeletedId;
  String? lastDeletedCategory;
  String? lastDeletedSubcategory;

  @override
  Future<AdminCatalogCriterion> addCriterion({
    required String category,
    required String subcategory,
    required String name,
    required String type,
    required String unit,
  }) async => throw UnimplementedError();

  @override
  Future<void> deleteOption({required String id}) async {}

  @override
  Future<AdminSubcategoryCatalog> loadSubcategory({
    required String category,
    required String subcategory,
  }) async => AdminSubcategoryCatalog(
    criteria: List<AdminCatalogCriterion>.from(_criteria),
    options: const [],
  );

  @override
  Future<List<AdminSuggestedCriterion>> loadSuggestedCriteria({
    required String category,
    required String subcategory,
  }) async => const <AdminSuggestedCriterion>[];

  // Fake persistence: mutate only the local list, never Supabase.
  @override
  Future<AdminCatalogCriterion> updateCriterion({
    required String category,
    required String subcategory,
    required int id,
    required String name,
    required String type,
    required String unit,
  }) async {
    lastUpdatedId = id;
    lastUpdatedCategory = category;
    lastUpdatedSubcategory = subcategory;
    lastUpdatedName = name;
    lastUpdatedType = type;
    lastUpdatedUnit = unit;

    final index = _criteria.indexWhere((criterion) => criterion.id == id);
    if (index == -1) {
      throw StateError('Test criterion not found');
    }

    final original = _criteria[index];
    final updated = AdminCatalogCriterion(
      id: original.id,
      name: name,
      type: type,
      unit: unit,
      attributeKey: original.attributeKey,
    );
    _criteria[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteCriterion({
    required String category,
    required String subcategory,
    required int id,
  }) async {
    lastDeletedId = id;
    lastDeletedCategory = category;
    lastDeletedSubcategory = subcategory;
    _criteria.removeWhere((criterion) => criterion.id == id);
  }

  @override
  Future<String> saveOption({
    required String category,
    required String subcategory,
    String? id,
    required String name,
    required Map<String, String> values,
    required Set<String> unavailable,
    required List<AdminCatalogCriterion> criteria,
  }) async => 'option-id';
}
