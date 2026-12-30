/// Shared catalogue categories and subcategories for public and signed-in screens.
class KatalogCategory {
  const KatalogCategory({required this.id, required this.name, this.description});
  final int id;
  final String name;
  final String? description;

  factory KatalogCategory.fromMap(Map<String, dynamic> row) => KatalogCategory(
    id: (row['id_kategori'] as num).toInt(),
    name: row['nama_kategori'] as String,
    description: row['deskripsi'] as String?,
  );
}

class KatalogSubcategory {
  const KatalogSubcategory({required this.id, required this.categoryId,
    required this.name, required this.optionCount});
  final int id;
  final int categoryId;
  final String name;
  final int optionCount;

  factory KatalogSubcategory.fromMap(Map<String, dynamic> row) => KatalogSubcategory(
    id: (row['id_sub_kategori'] as num).toInt(),
    categoryId: (row['id_kategori'] as num).toInt(),
    name: row['nama_sub_kategori'] as String,
    optionCount: (row['catalog_options'] as List).length,
  );
}

class KatalogOverview {
  const KatalogOverview({required this.categories, required this.subcategories,
    this.popularSubcategoryIds = const <int>[]});
  final List<KatalogCategory> categories;
  final List<KatalogSubcategory> subcategories;
  /// Ordered by the decision-history RPC, not catalogue coverage.
  final List<int> popularSubcategoryIds;

  KatalogCategory categoryFor(KatalogSubcategory sub) =>
      categories.firstWhere((category) => category.id == sub.categoryId);

  List<KatalogSubcategory> popularSubcategories(int limit) {
    if (limit <= 0) return <KatalogSubcategory>[];
    final byId = {for (final sub in subcategories) sub.id: sub};
    final ranked = <KatalogSubcategory>[];
    final seen = <int>{};
    for (final id in popularSubcategoryIds) {
      final sub = byId[id];
      if (sub != null && seen.add(id)) ranked.add(sub);
      if (ranked.length >= limit) break;
    }
    return ranked;
  }
}
