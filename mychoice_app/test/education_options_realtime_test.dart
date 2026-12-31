import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_criterion.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_item.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_overview.dart';
import 'package:mychoice_app/features/katalog/domain/repositories/katalog_repository.dart';
import 'package:mychoice_app/screens/user/decision/create_decision_screen.dart';
import 'package:provider/provider.dart';

KatalogItem _educationItem(String id, String name, {String sub = 'Course'}) =>
    KatalogItem(
      id: id,
      idSubKategori: 8,
      namaSubKategori: sub,
      namaKategori: 'Education',
      namaPilihan: name,
      brand: 'Provider',
      atribut: const {'format': 'Online', 'duration': '6 jam'},
    );

class _EducationRepository implements KatalogRepository {
  _EducationRepository({this.items = const [], this.criteria = const []});

  final List<KatalogItem> items;
  final List<KatalogCriterion> criteria;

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
      criteria;

  @override
  Future<KatalogOverview> getOverview() async => const KatalogOverview(
    categories: [KatalogCategory(id: 2, name: 'Education')],
    subcategories: [
      KatalogSubcategory(
        id: 8,
        categoryId: 2,
        name: 'Course',
        optionCount: 99,
      ),
      KatalogSubcategory(
        id: 99,
        categoryId: 2,
        name: 'Micro Course',
        optionCount: 0,
      ),
    ],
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
  testWidgets('Education count follows the catalog rows from the database', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 2200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repository = _EducationRepository(
      items: [
        _educationItem('1', 'Belajar Data'),
        _educationItem('2', 'Belajar Desain'),
      ],
      criteria: const [
        KatalogCriterion(name: 'Price', attributeKey: 'harga', isCost: true),
        KatalogCriterion(name: 'Certificate', attributeKey: 'certificate'),
      ],
    );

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

    // Jumlah di kartu memakai baris katalog yang tampil (2), bukan 99 dari
    // overview. Subkategori baru dari database juga ikut tampil.
    expect(find.text('2 programs'), findsOneWidget);
    expect(find.text('99 programs'), findsNothing);
    expect(find.text('Micro Course'), findsOneWidget);
    expect(find.text('Belajar Data'), findsOneWidget);
    expect(find.text('Belajar Desain'), findsOneWidget);
  });

  testWidgets('Education shows no bundled options when the database is empty', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 2200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      Provider<KatalogRepository>.value(
        value: _EducationRepository(),
        child: const MaterialApp(
          home: CreateDecisionScreen(
            initialCategory: 'Education',
            initialSubcategory: 'Course',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('0 programs'), findsWidgets);
    expect(
      find.text('No alternatives are available for this subcategory yet.'),
      findsOneWidget,
    );
    // Daftar bawaan lama tidak boleh muncul saat database kosong.
    expect(
      find.text('Coursera Machine Learning Specialization (DeepLearning.AI)'),
      findsNothing,
    );
  });
}
