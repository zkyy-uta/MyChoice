import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_criterion.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_item.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_overview.dart';
import 'package:mychoice_app/features/katalog/domain/repositories/katalog_repository.dart';
import 'package:mychoice_app/features/katalog/presentation/catalog_presentation.dart';
import 'package:mychoice_app/screens/user/decision/create_decision_screen.dart';
import 'package:provider/provider.dart';

KatalogItem _item({
  String name = 'Test item',
  String category = 'Fashion',
  String subcategory = 'Upperwear',
  double? price,
  String? brand,
  String? description,
  Map<String, dynamic> atribut = const {},
}) {
  return KatalogItem(
    id: name,
    idSubKategori: 1,
    namaSubKategori: subcategory,
    namaKategori: category,
    namaPilihan: name,
    harga: price,
    spesifikasi: description,
    brand: brand,
    atribut: atribut,
  );
}

class _FakeEducationRepository implements KatalogRepository {
  _FakeEducationRepository(this.items);

  final List<KatalogItem> items;

  @override
  Future<List<KatalogItem>> getKatalog({
    String? kategori,
    String? subKategori,
  }) async => items;

  @override
  Future<List<KatalogItem>> getBySubKategori(String namaSubKategori) async =>
      items.where((item) => item.namaSubKategori == namaSubKategori).toList();

  @override
  Future<List<KatalogCriterion>> getCriteria(String namaSubKategori) async =>
      const [];

  @override
  Future<KatalogOverview> getOverview() async => const KatalogOverview(
    categories: [],
    subcategories: [],
  );

  @override
  Future<KatalogItem?> getById(String idPilihanKatalog) async => null;

  @override
  Future<Map<String, int>> reseedKatalog({
    required List<Map<String, dynamic>> kategori,
    required List<Map<String, dynamic>> subKategori,
    required List<Map<String, dynamic>> pilihanKatalog,
  }) async => const {};
}

void main() {
  test('normalizes gender and splits size/color variant lists', () {
    final item = _item(
      price: 350000,
      atribut: const {
        'gender': 'Women',
        'sizes': 'S; M; L',
        'colors': 'Black; Dark Blue',
      },
    );

    expect(CatalogPresentation.gender(item), 'Women');
    expect(CatalogPresentation.sizes(item), ['S', 'M', 'L']);
    expect(CatalogPresentation.colors(item), ['Black', 'Dark Blue']);
    expect(CatalogPresentation.filterValues(item, 'gender'), ['Women']);
    expect(CatalogPresentation.filterValues(item, 'color'), ['Black', 'Dark Blue']);

    final unisex = _item(atribut: const {'gender': 'Unisex'});
    expect(CatalogPresentation.gender(unisex), 'Unisex');
    expect(CatalogPresentation.sizes(unisex), isEmpty);
  });

  test('fashion detail rows only include fields with real data', () {
    final dress = _item(
      name: 'Summer Dress',
      subcategory: 'Dress',
      price: 250000,
      brand: 'Local Brand',
      atribut: const {'material': 'Cotton'},
    );
    final rows = CatalogPresentation.fashionDetailFields(
      dress,
      priceText: 'Rp 250.000',
    );
    final labels = rows.map((row) => row.key).toList();

    expect(labels, containsAll(['Brand', 'Subcategory', 'Price', 'Material']));
    expect(labels, isNot(contains('Gender')));
  });

  test('education detail rows and learning method use available data', () {
    final course = _item(
      name: 'UI Design Course',
      category: 'Education',
      subcategory: 'Course',
      price: 499000,
      brand: 'Design Academy',
      atribut: const {
        'duration': '12 hours',
        'format': 'Online',
        'certificate': 'Yes',
      },
    );
    final rows = CatalogPresentation.educationDetailFields(
      course,
      'Course',
      priceText: 'Rp 499.000',
    );
    final labels = rows.map((row) => row.key).toList();

    expect(CatalogPresentation.learningMethod(course), 'Online');
    expect(
      labels,
      containsAll([
        'Provider',
        'Price',
        'Duration',
        'Learning method',
        'Certificate availability',
      ]),
    );

    final hybrid = _item(
      category: 'Education',
      subcategory: 'Bootcamp',
      atribut: const {'location': 'Jakarta', 'format': 'Online'},
    );
    expect(CatalogPresentation.learningMethod(hybrid), 'Hybrid');

    final selfPaced = _item(
      category: 'Education',
      subcategory: 'Course',
      atribut: const {'format': 'Online self-paced'},
    );
    expect(CatalogPresentation.learningMethod(selfPaced), 'Self-paced');

    final live = _item(
      category: 'Education',
      subcategory: 'Course',
      atribut: const {'format': 'Online live / online class'},
    );
    expect(CatalogPresentation.learningMethod(live), 'Live online');

    final exam = _item(
      category: 'Education',
      subcategory: 'Certification',
      atribut: const {'format': 'Computer-based exam'},
    );
    expect(
      CatalogPresentation.learningMethod(exam),
      'Computer-based exam',
    );
  });

  test('education detail uses the real database fields for each subcategory', () {
    final certification = _item(
      name: 'Cloud Exam',
      category: 'Education',
      subcategory: 'Certification',
      brand: 'Cloud Provider',
      atribut: const {
        'type': 'Professional Certificate',
        'format': 'Online',
        'duration': '90 menit',
        'price': 'USD 100',
      },
    );
    final certLabels = CatalogPresentation.educationDetailFields(
      certification,
      'Certification',
      priceText: '-',
    ).map((row) => row.key).toList();
    expect(
      certLabels,
      containsAll([
        'Issuing organization',
        'Type',
        'Examination or program fee',
        'Study duration',
        'Examination method',
      ]),
    );

    final university = _item(
      name: 'Teknik — Universitas',
      category: 'Education',
      subcategory: 'University',
      brand: 'Universitas',
      atribut: const {
        'study_program': 'Teknik',
        'level': 'S1',
        'field': 'Teknik',
        'cluster': 'STEM',
        'location': 'Bandung',
      },
    );
    final uniLabels = CatalogPresentation.educationDetailFields(
      university,
      'University',
      priceText: '-',
    ).map((row) => row.key).toList();
    expect(
      uniLabels,
      containsAll([
        'Study program / major',
        'Education level',
        'Field',
        'Cluster',
        'Location',
      ]),
    );
  });

  testWidgets('education catalogue shows cards, detail, and Add Option', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repository = _FakeEducationRepository([
      _item(
        name: 'UI Design Course',
        category: 'Education',
        subcategory: 'Course',
        price: 499000,
        brand: 'Design Academy',
        atribut: const {'duration': '12 hours', 'format': 'Online'},
      ),
      _item(
        name: 'Data Bootcamp',
        category: 'Education',
        subcategory: 'Course',
        price: 2500000,
        brand: 'Data School',
        atribut: const {'duration': '8 weeks', 'format': 'Offline'},
      ),
    ]);

    await tester.pumpWidget(
      Provider<KatalogRepository>.value(
        value: repository,
        child: const MaterialApp(
          home: CreateDecisionScreen(
            initialCategory: 'Education',
            initialSubcategory: 'Course',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Filters exist and no search/filter removes all real items by default.
    expect(find.byKey(const Key('catalog-sort')), findsOneWidget);
    expect(find.text('UI Design Course'), findsOneWidget);

    await tester.tap(find.text('UI Design Course'));
    await tester.pumpAndSettle();

    expect(find.text('Program details'), findsOneWidget);
    expect(find.text('Design Academy'), findsWidgets);

    await tester.ensureVisible(find.byKey(const Key('add-option-from-detail')));
    await tester.tap(find.byKey(const Key('add-option-from-detail')));
    await tester.pumpAndSettle();

    expect(find.text('Added to comparison'), findsOneWidget);
    expect(find.text('Select another option'), findsOneWidget);

    // "Select another option" closes the detail and goes back to the list so
    // the user can pick the next alternative.
    await tester.tap(find.byKey(const Key('select-another-option')));
    await tester.pumpAndSettle();
    expect(find.text('Added to comparison'), findsNothing);
    expect(find.text('Data Bootcamp'), findsOneWidget);
  });

  testWidgets('user search shows empty state when nothing matches', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repository = _FakeEducationRepository([
      _item(
        name: 'UI Design Course',
        category: 'Education',
        subcategory: 'Course',
        price: 499000,
        brand: 'Design Academy',
      ),
    ]);

    await tester.pumpWidget(
      Provider<KatalogRepository>.value(
        value: repository,
        child: const MaterialApp(
          home: CreateDecisionScreen(
            initialCategory: 'Education',
            initialSubcategory: 'Course',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Search for options').first,
      'zzzz no match',
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('catalog-empty-state')), findsOneWidget);
    expect(
      find.text('No alternatives match your search or filters.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('reset-catalog-filters')));
    await tester.pumpAndSettle();
    expect(find.text('UI Design Course'), findsOneWidget);
  });
}
