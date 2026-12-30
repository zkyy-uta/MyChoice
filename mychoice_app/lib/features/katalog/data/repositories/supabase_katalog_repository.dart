import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/katalog_criterion.dart';
import '../../domain/entities/katalog_item.dart';
import '../../domain/entities/katalog_overview.dart';
import '../../domain/repositories/katalog_repository.dart';

/// Implementasi katalog menggunakan Supabase.
class SupabaseKatalogRepository implements KatalogRepository {
  SupabaseKatalogRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<KatalogOverview> getOverview() async {
    final categoryRows = await _client
        .from('categories')
        .select('id_kategori, nama_kategori, deskripsi')
        .order('id_kategori', ascending: true);
    final subcategoryRows = await _client
        .from('subcategories')
        .select('id_sub_kategori, id_kategori, nama_sub_kategori, '
            'catalog_options(id_pilihan_katalog)')
        .order('id_sub_kategori', ascending: true);

    final categories = categoryRows.map(KatalogCategory.fromMap).toList();
    final categoryIds = categories.map((category) => category.id).toSet();
    final subcategories = subcategoryRows
        .map(KatalogSubcategory.fromMap)
        .where((sub) => categoryIds.contains(sub.categoryId))
        .toList();

    final popularIds = <int>[];
    try {
      final rows = await _client.rpc('get_popular_subcategories');
      for (final row in rows as List<dynamic>) {
        popularIds.add((row['id_sub_kategori'] as num).toInt());
      }
    } catch (_) {
      // Keep catalogue browsing available; never substitute fake popularity.
      popularIds.clear();
    }
    return KatalogOverview(
      categories: categories,
      subcategories: subcategories,
      popularSubcategoryIds: List<int>.unmodifiable(popularIds),
    );
  }

  List<KatalogItem> _mapRows(List<dynamic> rows) {
    return rows.map((r) {
      final m = Map<String, dynamic>.from(r as Map);
      final sub = m['subcategories'] as Map?;
      final namaSubKategori = sub?['nama_sub_kategori'] as String?;
      final kategori = sub?['categories'] as Map?;
      final namaKategori = kategori?['nama_kategori'] as String?;
      return KatalogItem.fromMap({
        ...m,
        'nama_sub_kategori': namaSubKategori,
        'nama_kategori': namaKategori,
      });
    }).toList();
  }

  static const _catalogColumns = '''
            id_pilihan_katalog,
            id_sub_kategori,
            nama_pilihan,
            harga,
            spesifikasi,
            rating,
            atribut,
            mata_uang,
            sumber_url,
            lisensi_data,
            brand,
            release_year,
            source_marketplace,
            source_store_name,
            source_product_url,
            price_checked_at,
            price_verification_status,
            price_note,
            subcategories!inner(nama_sub_kategori, categories!inner(nama_kategori))
          ''';

  @override
  Future<List<KatalogItem>> getKatalog({String? kategori, String? subKategori}) async {
    try {
      var query = _client.from('catalog_options').select(_catalogColumns);
      if (kategori != null && kategori.isNotEmpty) {
        query = query.eq('subcategories.categories.nama_kategori', kategori);
      }
      if (subKategori != null && subKategori.isNotEmpty) {
        query = query.eq('subcategories.nama_sub_kategori', subKategori);
      }
      // Fetch all matching rows in batches below the Data API row limit.
      const pageSize = 500;
      final items = <KatalogItem>[];
      var offset = 0;

      while (true) {
        final response = await query
            .order('nama_pilihan', ascending: true)
            .order('id_pilihan_katalog', ascending: true)
            .range(offset, offset + pageSize - 1);

        if (response.isEmpty) break;
        items.addAll(_mapRows(response));
        offset += response.length;
        if (response.length < pageSize) break;
      }
      return items;
    } on PostgrestException catch (e) {
      throw Exception('Failed to load catalog: ${e.message}');
    } catch (e) {
      throw Exception('Failed to load catalog: $e');
    }
  }

  @override
  Future<List<KatalogItem>> getBySubKategori(String namaSubKategori) async {
    return getKatalog(subKategori: namaSubKategori);
  }

  @override
  Future<List<KatalogCriterion>> getCriteria(String namaSubKategori) async {
    try {
      final rows = await _client
          .from('criteria')
          .select(
            'nama_kriteria,atribut_key,jenis_kriteria,subcategories!inner(nama_sub_kategori)',
          )
          .eq('subcategories.nama_sub_kategori', namaSubKategori)
          .order('nama_kriteria');
      return (rows as List<dynamic>).map((row) {
        final item = Map<String, dynamic>.from(row as Map);
        final key = item['atribut_key'] as String?;
        return KatalogCriterion(
          name: item['nama_kriteria'] as String,
          attributeKey: key == null || key.trim().isEmpty ? null : key.trim(),
          isCost: item['jenis_kriteria'] == 'cost',
        );
      }).toList();
    } on PostgrestException catch (e) {
      throw Exception('Failed to load criteria: ${e.message}');
    } catch (e) {
      throw Exception('Failed to load criteria: $e');
    }
  }

  @override
  Future<KatalogItem?> getById(String idPilihanKatalog) async {
    try {
      final response = await _client.from('catalog_options')
          .select(_catalogColumns)
          .eq('id_pilihan_katalog', idPilihanKatalog)
          .maybeSingle();
      if (response == null) return null;
      return _mapRows([response])[0];
    } on PostgrestException catch (e) {
      throw Exception('Failed to load item details: ${e.message}');
    } catch (e) {
      throw Exception('Failed to load item details: $e');
    }
  }

  @override
  Future<Map<String, int>> reseedKatalog({
    required List<Map<String, dynamic>> kategori,
    required List<Map<String, dynamic>> subKategori,
    required List<Map<String, dynamic>> pilihanKatalog,
  }) async {
    try {
      final response = await _client.functions.invoke('seed-catalog', body: {
        'kategori': kategori,
        'sub_kategori': subKategori,
        'pilihan_katalog': pilihanKatalog,
        'reseed': true,
      });
      final body = response.data;
      if (body is! Map || body['detail'] is! Map) {
        throw const FormatException('Invalid catalog seeding response.');
      }
      final detail = body['detail'] as Map;
      final result = <String, int>{};
      for (final entry in detail.entries) {
        if (entry.key is! String || entry.value is! num) {
          throw const FormatException(
            'Invalid catalog seeding response detail.',
          );
        }
        result[entry.key as String] = (entry.value as num).toInt();
      }
      return result;
    } catch (e) {
      throw Exception('Failed to run catalog seeding: $e');
    }
  }
}
