import '../entities/admin_catalog_data.dart';

abstract class AdminCatalogRepository {
  Future<AdminSubcategoryCatalog> loadSubcategory({
    required String category,
    required String subcategory,
  });

  // Load real user suggestions from Supabase.
  Future<List<AdminSuggestedCriterion>> loadSuggestedCriteria({
    required String category,
    required String subcategory,
  });

  Future<AdminCatalogCriterion> addCriterion({
    required String category,
    required String subcategory,
    required String name,
    required String type,
    required String unit,
  });

  Future<AdminCatalogCriterion> updateCriterion({
    required String category,
    required String subcategory,
    required int id,
    required String name,
    required String type,
    required String unit,
  });

  Future<void> deleteCriterion({
    required String category,
    required String subcategory,
    required int id,
  });

  Future<String> saveOption({
    required String category,
    required String subcategory,
    String? id,
    required String name,
    required Map<String, String> values,
    required Set<String> unavailable,
    required List<AdminCatalogCriterion> criteria,
  });

  Future<void> deleteOption({required String id});
}

class AdminSuggestedCriterion {
  const AdminSuggestedCriterion({
    required this.name,
    required this.users,
  });

  final String name;
  final int users;
}
