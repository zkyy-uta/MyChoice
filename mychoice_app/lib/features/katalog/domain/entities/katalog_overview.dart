/// Shared catalogue categories and subcategories for public and signed-in screens.
class KatalogCategory {
  const KatalogCategory({
    required this.id,
    required this.name,
    this.description,
  });

  final int id;
  final String name;
  final String? description;

  factory KatalogCategory.fromMap(Map<String, dynamic> row) {
    return KatalogCategory(
      id: (row['id_kategori'] as num).toInt(),
      name: row['nama_kategori'] as String,
      description: row['deskripsi'] as String?,
    );
  }
}

class KatalogSubcategory {
  const KatalogSubcategory({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.optionCount,
  });

  final int id;
  final int categoryId;
  final String name;
  final int optionCount;

  factory KatalogSubcategory.fromMap(Map<String, dynamic> row) {
    return KatalogSubcategory(
      id: (row['id_sub_kategori'] as num).toInt(),
      categoryId: (row['id_kategori'] as num).toInt(),
      name: row['nama_sub_kategori'] as String,
      optionCount: (row['catalog_options'] as List).length,
    );
  }
}

class KatalogOverview {
  const KatalogOverview({
    required this.categories,
    required this.subcategories,
  });

  final List<KatalogCategory> categories;
  final List<KatalogSubcategory> subcategories;

  KatalogCategory categoryFor(KatalogSubcategory sub) =>
      categories.firstWhere((category) => category.id == sub.categoryId);

  /// Temporary proxy: catalogue coverage, NOT measured user popularity.
  List<KatalogSubcategory> popularSubcategories(int limit) {
    final ranked = subcategories.where((sub) => sub.optionCount > 0).toList()
      ..sort((a, b) {
        final byCount = b.optionCount.compareTo(a.optionCount);
        return byCount != 0 ? byCount : a.id.compareTo(b.id);
      });
    return ranked.take(limit).toList();
  }
}
