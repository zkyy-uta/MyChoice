import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_criterion.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_item.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_overview.dart';
import 'package:mychoice_app/features/katalog/domain/repositories/katalog_repository.dart';
import 'package:mychoice_app/screens/user/decision/create_decision_screen.dart';
import 'package:provider/provider.dart';

KatalogItem _phone(String id, String name) => KatalogItem(
  id: id,
  idSubKategori: 2,
  namaSubKategori: 'Smartphone',
  namaKategori: 'Technology',
  namaPilihan: name,
);

class _PhoneKatalogRepository implements KatalogRepository {
  _PhoneKatalogRepository(this.items);

  final List<KatalogItem> items;

  @override
  Future<List<KatalogItem>> getKatalog({
    String? kategori,
    String? subKategori,
  }) async => items;

  @override
  Future<List<KatalogItem>> getBySubKategori(String namaSubKategori) async =>
      items;

  @override
  Future<KatalogOverview> getOverview() async =>
      const KatalogOverview(categories: [], subcategories: []);

  @override
  Future<List<KatalogCriterion>> getCriteria(String namaSubKategori) async =>
      const [];

  @override
  Future<KatalogItem?> getById(String idPilihanKatalog) async {
    for (final item in items) {
      if (item.id == idPilihanKatalog) return item;
    }
    return null;
  }

  @override
  Future<Map<String, int>> reseedKatalog({
    required List<Map<String, dynamic>> kategori,
    required List<Map<String, dynamic>> subKategori,
    required List<Map<String, dynamic>> pilihanKatalog,
  }) async => const {};
}

void main() {
  testWidgets('lists catalog phones even when curated labels differ', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      Provider<KatalogRepository>.value(
        value: _PhoneKatalogRepository([
          _phone('phone-s24-ultra', 'Samsung Galaxy S24 Ultra'),
          _phone('phone-s23', 'Samsung Galaxy S23'),
          _phone('phone-iphone-15-pro', 'iPhone 15 Pro'),
        ]),
        child: const MaterialApp(
          home: CreateDecisionScreen(
            initialCategory: 'Technology',
            initialSubcategory: 'Smartphone',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The curated S24 Ultra stays, and models that only exist in the catalog
    // (or differ from the curated label) are no longer hidden.
    expect(find.text('Samsung Galaxy S24 Ultra'), findsOneWidget);
    expect(find.text('Samsung Galaxy S23'), findsOneWidget);
    expect(find.text('iPhone 15 Pro'), findsOneWidget);
  });
}
