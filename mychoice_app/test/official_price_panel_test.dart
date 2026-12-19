import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_criterion.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_item.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_overview.dart';
import 'package:mychoice_app/features/katalog/domain/repositories/katalog_repository.dart';
import 'package:mychoice_app/screens/user/decision/create_decision_screen.dart';
import 'package:provider/provider.dart';

/// Seeded and synced values produced by the sync-catalog-prices E2E run for
/// Adidas Ultraboost.
final _initialItem = KatalogItem.fromMap({
  'id_pilihan_katalog': 'f47d7e4b-a93f-4e7e-b03a-3bc5a3d6549b',
  'id_sub_kategori': 17,
  'nama_sub_kategori': 'Shoes',
  'nama_kategori': 'Fashion',
  'nama_pilihan': 'Adidas Ultraboost',
  'harga': 3040000,
  'spesifikasi': 'Knit upper; Boost midsole',
  'rating': 4.6,
  'atribut': {'weight': '310 g'},
  'mata_uang': 'IDR',
  'brand': 'Adidas',
  'release_year': 2024,
  'source_marketplace': 'Shopee',
  'source_store_name': 'adidas Official Store',
});

final _syncedItem = KatalogItem.fromMap({
  'id_pilihan_katalog': 'f47d7e4b-a93f-4e7e-b03a-3bc5a3d6549b',
  'id_sub_kategori': 17,
  'nama_sub_kategori': 'Shoes',
  'nama_kategori': 'Fashion',
  'nama_pilihan': 'Adidas Ultraboost',
  'harga': 1899000,
  'spesifikasi': 'Knit upper; Boost midsole',
  'rating': 4.6,
  'atribut': {'weight': '310 g'},
  'mata_uang': 'IDR',
  'brand': 'Adidas',
  'release_year': 2024,
  'source_marketplace': 'Shopee',
  'source_store_name': 'adidas Official Store',
  'source_product_url': 'https://shopee.co.id/adidas-ultraboost-e2e',
  'price_checked_at': '2026-12-02T10:00:00+00:00',
});

class _FakeKatalogRepository implements KatalogRepository {
  _FakeKatalogRepository(this.item);

  KatalogItem item;

  @override
  Future<List<KatalogItem>> getKatalog({
    String? kategori,
    String? subKategori,
  }) async => [item];

  @override
  Future<List<KatalogItem>> getBySubKategori(String namaSubKategori) async =>
      namaSubKategori.toLowerCase() == 'shoes' ? [item] : const [];

  @override
  Future<List<KatalogCriterion>> getCriteria(String namaSubKategori) async =>
      const [];

  @override
  Future<KatalogOverview> getOverview() async =>
      const KatalogOverview(categories: [], subcategories: []);

  @override
  Future<KatalogItem?> getById(String idPilihanKatalog) async => item;

  @override
  Future<Map<String, int>> reseedKatalog({
    required List<Map<String, dynamic>> kategori,
    required List<Map<String, dynamic>> subKategori,
    required List<Map<String, dynamic>> pilihanKatalog,
  }) async => const {};
}

void main() {
  testWidgets('detail panel updates to the synced official price and store', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repository = _FakeKatalogRepository(_initialItem);
    await tester.pumpWidget(
      Provider<KatalogRepository>.value(
        value: repository,
        child: const MaterialApp(
          home: CreateDecisionScreen(
            initialCategory: 'Fashion',
            initialSubcategory: 'Shoes',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final option = find.text('Adidas Ultraboost');
    expect(option, findsWidgets);
    await tester.ensureVisible(option.first);
    await tester.tap(option.first);
    await tester.pumpAndSettle();

    // Seeded state before the official-store sync runs.
    expect(find.text('Unverified price'), findsOneWidget);
    expect(find.text('IDR 3.040.000'), findsWidgets);
    expect(
      find.text(
        'Reference source: Shopee · adidas Official Store '
        '(price not checked against the official store).',
      ),
      findsOneWidget,
    );
    expect(find.text('Official price'), findsNothing);
    expect(find.text('Lowest price'), findsOneWidget);

    // Simulate the admin sync writing the new official-store row, then close
    // and reopen the panel. Opening a detail always revalidates it, so the new
    // official price must appear without pressing the refresh button.
    repository.item = _syncedItem;
    await tester.ensureVisible(option.first);
    await tester.pumpAndSettle();
    await tester.tap(option.first);
    await tester.pumpAndSettle();
    expect(find.text('Official price'), findsNothing);

    await tester.ensureVisible(option.first);
    await tester.pumpAndSettle();
    await tester.tap(option.first);
    await tester.pumpAndSettle();

    expect(find.text('Official price'), findsOneWidget);
    expect(find.text('Unverified price'), findsNothing);
    expect(find.text('IDR 1.899.000'), findsWidgets);
    expect(find.text('Source: Shopee · adidas Official Store'), findsOneWidget);
    expect(find.text('Last checked: 2/12/2026'), findsOneWidget);
    expect(find.text('Lowest price'), findsOneWidget);
    expect(find.text('Copy source link'), findsOneWidget);
    expect(find.textContaining('unverified'), findsNothing);
    expect(find.text('IDR 3.040.000'), findsNothing);
  });
}
