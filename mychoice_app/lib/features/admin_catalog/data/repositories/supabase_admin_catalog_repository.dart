import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../category_selection/data/datasources/supabase_subcategory_lookup.dart';
import '../../domain/entities/admin_catalog_data.dart';
import '../../domain/repositories/admin_catalog_repository.dart';

class SupabaseAdminCatalogRepository implements AdminCatalogRepository {
  SupabaseAdminCatalogRepository(this._client);

  final SupabaseClient _client;

  Future<int> _subcategoryId(String category, String subcategory) =>
      SupabaseSubcategoryLookup.getId(
        _client,
        category: category,
        subcategory: subcategory,
      );

  @override
  Future<List<AdminSuggestedCriterion>> loadSuggestedCriteria({
    required String category,
    required String subcategory,
  }) async {
    final subcategoryId = await _subcategoryId(category, subcategory);

    try {
      final rows = await _client.rpc(
        'admin_suggested_criteria',
        params: {'p_subcategory_id': subcategoryId},
      );

      return (rows as List<dynamic>).map((row) {
        final item = Map<String, dynamic>.from(row as Map);
        return AdminSuggestedCriterion(
          name: item['nama_kriteria'] as String,
          users: (item['jumlah_users'] as num).toInt(),
        );
      }).toList();
    } on PostgrestException catch (error) {
      throw Exception(
        'Failed to load suggested criteria: ${error.message}',
      );
    }
  }

  @override
  Future<AdminSubcategoryCatalog> loadSubcategory({
    required String category,
    required String subcategory,
  }) async {
    final subcategoryId = await _subcategoryId(category, subcategory);
    try {
      final criteriaRows = await _client
          .from('criteria')
          .select('id_kriteria,nama_kriteria,jenis_kriteria,satuan,atribut_key')
          .eq('id_sub_kategori', subcategoryId)
          .order('nama_kriteria');
      final optionRows = await _client
          .from('catalog_options')
          .select('id_pilihan_katalog,nama_pilihan,atribut,harga')
          .eq('id_sub_kategori', subcategoryId)
          .order('nama_pilihan');

      final criteria = (criteriaRows as List<dynamic>).map((row) {
        final item = Map<String, dynamic>.from(row as Map);
        return AdminCatalogCriterion(
          id: (item['id_kriteria'] as num).toInt(),
          name: item['nama_kriteria'] as String,
          type: item['jenis_kriteria'] == 'cost' ? 'Cost' : 'Benefit',
          unit: item['satuan'] as String? ?? '',
          attributeKey: item['atribut_key'] as String?,
        );
      }).toList();
      final options = (optionRows as List<dynamic>).map((row) {
        final item = Map<String, dynamic>.from(row as Map);
        final attributes = item['atribut'];
        return AdminCatalogOption(
          id: item['id_pilihan_katalog'] as String,
          name: item['nama_pilihan'] as String,
          attributes: attributes is Map
              ? Map<String, dynamic>.from(attributes)
              : const {},
          price: (item['harga'] as num?)?.toDouble(),
        );
      }).toList();
      return AdminSubcategoryCatalog(criteria: criteria, options: options);
    } on PostgrestException catch (error) {
      throw Exception(
        'Failed to load the subcategory catalog: ${error.message}',
      );
    }
  }

  @override
  Future<AdminCatalogCriterion> addCriterion({
    required String category,
    required String subcategory,
    required String name,
    required String type,
    required String unit,
  }) async {
    final subcategoryId = await _subcategoryId(category, subcategory);
    final normalizedName = name.trim();
    if (normalizedName.isEmpty || normalizedName.length > 150) {
      throw ArgumentError('Criterion name must contain 1 to 150 characters.');
    }

    try {
      final attributeKey = _attributeKey(normalizedName);
      final row = await _client
          .from('criteria')
          .insert({
            'id_sub_kategori': subcategoryId,
            'nama_kriteria': normalizedName,
            'jenis_kriteria': type.toLowerCase(),
            'satuan': unit.trim().isEmpty ? null : unit.trim(),
            'atribut_key': attributeKey,
          })
          .select('id_kriteria,nama_kriteria,jenis_kriteria,satuan,atribut_key')
          .single();
      final item = Map<String, dynamic>.from(row);
      return AdminCatalogCriterion(
        id: (item['id_kriteria'] as num).toInt(),
        name: item['nama_kriteria'] as String,
        type: item['jenis_kriteria'] == 'cost' ? 'Cost' : 'Benefit',
        unit: item['satuan'] as String? ?? '',
        attributeKey: item['atribut_key'] as String?,
      );
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw StateError('This criterion already exists in this subcategory.');
      }
      throw Exception('Failed to save the criterion: ${error.message}');
    }
  }

  // Update only the criterion metadata; keep its ID and attribute key intact.
  @override
  Future<AdminCatalogCriterion> updateCriterion({
    required String category,
    required String subcategory,
    required int id,
    required String name,
    required String type,
    required String unit,
  }) async {
    final subcategoryId = await _subcategoryId(category, subcategory);
    final normalizedName = name.trim();
    if (normalizedName.isEmpty || normalizedName.length > 150) {
      throw ArgumentError('Criterion name must contain 1 to 150 characters.');
    }

    final normalizedType = type.trim().toLowerCase();
    if (normalizedType != 'benefit' && normalizedType != 'cost') {
      throw ArgumentError('Criterion type must be Benefit or Cost.');
    }

    try {
      final existing = await _client
          .from('criteria')
          .select('nama_kriteria,atribut_key')
          .eq('id_kriteria', id)
          .eq('id_sub_kategori', subcategoryId)
          .maybeSingle();
      if (existing == null) {
        throw StateError('The criterion was not found in this subcategory.');
      }

      // Legacy criteria without an attribute key can use their name as a
      // storage key. Renaming one without migrating option data is unsafe.
      final existingName = existing['nama_kriteria'] as String;
      final existingKey = existing['atribut_key'] as String?;
      if ((existingKey == null || existingKey.trim().isEmpty) &&
          existingName != normalizedName) {
        throw StateError(
          'This criterion has no attribute key. Rename requires a data migration.',
        );
      }

      final row = await _client
          .from('criteria')
          .update({
            'nama_kriteria': normalizedName,
            'jenis_kriteria': normalizedType,
            'satuan': unit.trim().isEmpty ? null : unit.trim(),
          })
          .eq('id_kriteria', id)
          .eq('id_sub_kategori', subcategoryId)
          .select('id_kriteria,nama_kriteria,jenis_kriteria,satuan,atribut_key')
          .maybeSingle();
      if (row == null) {
        throw StateError('The criterion was not found in this subcategory.');
      }

      final item = Map<String, dynamic>.from(row);
      return AdminCatalogCriterion(
        id: (item['id_kriteria'] as num).toInt(),
        name: item['nama_kriteria'] as String,
        type: item['jenis_kriteria'] == 'cost' ? 'Cost' : 'Benefit',
        unit: item['satuan'] as String? ?? '',
        attributeKey: item['atribut_key'] as String?,
      );
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw StateError('This criterion already exists in this subcategory.');
      }
      throw Exception('Failed to update the criterion: ${error.message}');
    }
  }

  // Deleting a criterion only removes the criteria row. Existing option
  // attribute JSON is left untouched; the database FK blocks deletion when
  // the criterion is referenced by decision_criteria.
  @override
  Future<void> deleteCriterion({
    required String category,
    required String subcategory,
    required int id,
  }) async {
    final subcategoryId = await _subcategoryId(category, subcategory);
    try {
      final deletedRows = await _client
          .from('criteria')
          .delete()
          .eq('id_kriteria', id)
          .eq('id_sub_kategori', subcategoryId)
          .select('id_kriteria');

      if (deletedRows.isEmpty) {
        throw StateError('The criterion was not found or cannot be deleted.');
      }
    } on PostgrestException catch (error) {
      if (error.code == '23503') {
        throw StateError(
          'This criterion is used in a user decision and cannot be deleted.',
        );
      }
      throw Exception('Failed to delete the criterion: ${error.message}');
    }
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
  }) async {
    final subcategoryId = await _subcategoryId(category, subcategory);
    final normalizedName = name.trim();
    if (normalizedName.isEmpty || normalizedName.length > 200) {
      throw ArgumentError('Option name must contain 1 to 200 characters.');
    }

    final attributes = <String, dynamic>{};
    final specifications = <String>[];
    double? price;
    String? currency;
    double? rating;
    for (final criterion in criteria) {
      final value = values[criterion.name]?.trim() ?? '';
      if (unavailable.contains(criterion.name)) {
        attributes[criterion.attributeKey ?? _attributeKey(criterion.name)] =
            'N/A';
        specifications.add('${criterion.name}: N/A');
        continue;
      }
      if (value.isEmpty) continue;

      final key = criterion.attributeKey ?? _attributeKey(criterion.name);
      if (key == 'harga' || criterion.name.toLowerCase() == 'price') {
        final parsed = double.tryParse(
          value.replaceAll(RegExp(r'[^0-9.]'), ''),
        );
        if (parsed != null) {
          price = parsed;
          currency = criterion.unit.toLowerCase().contains('rp') ? 'IDR' : null;
        }
        attributes[key] = value;
      } else {
        attributes[key] = value;
        if (criterion.name.toLowerCase() == 'rating') {
          rating = double.tryParse(value);
        }
      }
      specifications.add('${criterion.name}: $value');
    }

    try {
      if (id == null) {
        final payload = _optionPayload(
          subcategoryId: subcategoryId,
          name: normalizedName,
          price: price,
          rating: rating,
          specifications: specifications,
          attributes: attributes,
          currency: currency,
        );
        final row = await _client
            .from('catalog_options')
            .insert(payload)
            .select('id_pilihan_katalog')
            .single();
        return row['id_pilihan_katalog'] as String;
      }

      final existingRow = await _client
          .from('catalog_options')
          .select('atribut,harga,rating,mata_uang,spesifikasi')
          .eq('id_pilihan_katalog', id)
          .eq('id_sub_kategori', subcategoryId)
          .maybeSingle();
      if (existingRow == null) {
        throw StateError('The catalog option was not found.');
      }

      final existingAttributes = existingRow['atribut'];
      final mergedAttributes = existingAttributes is Map
          ? Map<String, dynamic>.from(existingAttributes)
          : <String, dynamic>{};
      mergedAttributes.addAll(attributes);

      // Clearing a value in Edit Option must also clear its stored value.
      // Keep unrelated attribute keys untouched.
      for (final criterion in criteria) {
        final value = values[criterion.name]?.trim() ?? '';
        if (values.containsKey(criterion.name) &&
            !unavailable.contains(criterion.name) &&
            value.isEmpty) {
          final key = criterion.attributeKey ?? _attributeKey(criterion.name);
          mergedAttributes.remove(key);
          mergedAttributes.remove(criterion.name); // Legacy name-based keys.
          if (key == 'harga' || criterion.name.toLowerCase() == 'price') {
            mergedAttributes.remove('price'); // Legacy price fallback.
          }
        }
      }

      // The edit form submits every criterion, including cleared values.
      // Other callers may submit only some criteria; preserve all the rest.
      final changedCriteria = criteria
          .where(
            (criterion) =>
                unavailable.contains(criterion.name) ||
                values.containsKey(criterion.name),
          )
          .map((criterion) => criterion.name.trim().toLowerCase())
          .toSet();
      final existingSpecifications =
          (existingRow['spesifikasi'] as String? ?? '')
              .split(';')
              .map((item) => item.trim())
              .where((item) {
                final separator = item.indexOf(':');
                if (separator <= 0) return item.isNotEmpty;
                final criterionName = item
                    .substring(0, separator)
                    .trim()
                    .toLowerCase();
                return !changedCriteria.contains(criterionName);
              });
      final priceWasCleared = criteria.any((criterion) {
        final key = criterion.attributeKey ?? _attributeKey(criterion.name);
        return (key == 'harga' || criterion.name.toLowerCase() == 'price') &&
            (unavailable.contains(criterion.name) ||
                (values.containsKey(criterion.name) &&
                    (values[criterion.name]?.trim().isEmpty ?? true)));
      });
      final ratingWasCleared = criteria.any(
        (criterion) =>
            criterion.name.toLowerCase() == 'rating' &&
            (unavailable.contains(criterion.name) ||
                (values.containsKey(criterion.name) &&
                    (values[criterion.name]?.trim().isEmpty ?? true))),
      );
      final payload = _optionPayload(
        subcategoryId: subcategoryId,
        name: normalizedName,
        price: priceWasCleared
            ? null
            : price ?? (existingRow['harga'] as num?)?.toDouble(),
        rating: ratingWasCleared
            ? null
            : rating ?? (existingRow['rating'] as num?)?.toDouble(),
        specifications: [...existingSpecifications, ...specifications],
        attributes: mergedAttributes,
        currency: priceWasCleared
            ? null
            : price == null
            ? existingRow['mata_uang'] as String?
            : currency,
      );
      final row = await _client
          .from('catalog_options')
          .update(payload)
          .eq('id_pilihan_katalog', id)
          .select('id_pilihan_katalog')
          .maybeSingle();
      if (row == null) {
        throw StateError('The catalog option was not found.');
      }
      return row['id_pilihan_katalog'] as String;
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw StateError('An option with this name already exists here.');
      }
      throw Exception('Failed to save the option: ${error.message}');
    }
  }

  Map<String, dynamic> _optionPayload({
    required int subcategoryId,
    required String name,
    required double? price,
    required double? rating,
    required Iterable<String> specifications,
    required Map<String, dynamic> attributes,
    required String? currency,
  }) => {
    'id_sub_kategori': subcategoryId,
    'nama_pilihan': name,
    'harga': price,
    'rating': rating,
    'spesifikasi': specifications.join('; '),
    'atribut': attributes,
    'mata_uang': currency,
  };

  @override
  Future<void> deleteOption({required String id}) async {
    try {
      final rows = await _client
          .from('catalog_options')
          .delete()
          .eq('id_pilihan_katalog', id)
          .select('id_pilihan_katalog');
      if ((rows as List<dynamic>).isEmpty) {
        throw StateError('The catalog option was not found.');
      }
    } on PostgrestException catch (error) {
      throw Exception('Failed to delete the option: ${error.message}');
    }
  }

  String _attributeKey(String name) {
    if (name.trim().toLowerCase() == 'price') return 'harga';
    return name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
  }
}
