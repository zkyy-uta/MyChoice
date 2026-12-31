import '../../decision_engine/domain/services/value_mapping_engine.dart';
import '../domain/entities/katalog_item.dart';

/// Presentation rules for the Education and Fashion catalogues.
///
/// Only information that exists in `catalog_options` is shown. A filter or a
/// variant is displayed when at least one item of the selected subcategory
/// has a value for it; nothing is generated from the item name or price.
class CatalogPresentation {
  CatalogPresentation._();

  static const String education = 'Education';
  static const String fashion = 'Fashion';

  static const Map<String, String> subcategoryDescriptions = {
    // Education
    'Course': 'Self-paced or instructor-led courses with flexible schedules.',
    'Certification': 'Professional certifications and official exams.',
    'Bootcamp': 'Intensive, career-focused programs with practical projects.',
    'University': 'Universities, colleges, and degree programs.',
    'Training Program': 'Workplace and professional training programs.',
    // Fashion
    'Dress': 'Dresses for casual, formal, and special occasions.',
    'Shoes': 'Sneakers, running shoes, boots, and everyday footwear.',
    'Accessories': 'Belts, sunglasses, scarves, wallets, and more.',
    'Bags': 'Totes, backpacks, shoulder bags, and luggage.',
    'Jewelry': 'Rings, bracelets, necklaces, and watches.',
    'Outerwear': 'Jackets, coats, and weather-ready layers.',
    'Upperwear': 'T-shirts, shirts, tops, and other upper-body clothing.',
    'Lowerwear': 'Trousers, jeans, shorts, and skirts.',
    // Technology
    'Laptop': 'Laptops for study, work, gaming, and daily use.',
    'Smartphone': 'Phones for daily use, photography, and mobile gaming.',
    'Tablet': 'Tablets for note-taking, reading, and entertainment.',
    'Monitor': 'Displays for work, design, and gaming setups.',
    'Gaming PC': 'Desktop PCs built for gaming and heavy workloads.',
    'Processor': 'Desktop processors for new builds and upgrades.',
    'Graphics Card': 'Graphics cards for gaming, creation, and acceleration.',
  };

  /// Filters allowed for each Fashion subcategory. The order controls the UI.
  /// Only fields that have data in the selected subcategory are shown.
  static const Map<String, List<String>> fashionFiltersBySubcategory = {
    'Shoes': ['size', 'color', 'material', 'brand'],
    'Dress': ['size', 'color', 'material', 'fit', 'style', 'brand'],
    'Bags': ['type', 'color', 'material', 'brand'],
    'Upperwear': ['size', 'color', 'material', 'fit', 'brand'],
    'Lowerwear': ['size', 'color', 'fit', 'style', 'material', 'brand'],
    'Jewelry': ['type', 'material', 'color', 'brand'],
    'Accessories': ['type', 'material', 'color', 'brand'],
    'Outerwear': ['size', 'color', 'material', 'fit', 'style', 'brand'],
  };

  static const Map<String, String> filterLabels = {
    'gender': 'Gender',
    'size': 'Size',
    'color': 'Color',
    'brand': 'Brand',
    'type': 'Type',
    'style': 'Style',
    'material': 'Material',
    'fit': 'Fit',
  };

  static String? _clean(Object? value) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty) return null;
    final lower = text.toLowerCase();
    if (lower == 'n/a' || lower == 'null' || lower == '-') return null;
    return text;
  }

  /// Reads an attribute from `atribut` using a case-insensitive key match.
  static String? attr(KatalogItem item, List<String> keys) {
    for (final key in keys) {
      final direct = _clean(item.atribut[key]);
      if (direct != null) return direct;
    }
    final lowerKeys = keys.map((key) => key.toLowerCase()).toSet();
    for (final entry in item.atribut.entries) {
      if (!lowerKeys.contains(entry.key.toLowerCase())) continue;
      final value = _clean(entry.value);
      if (value != null) return value;
    }
    return null;
  }

  /// Brand, provider, or organizer of the item, in that order.
  static String? provider(KatalogItem item) {
    return _clean(item.brand) ??
        attr(item, const ['provider', 'organizer', 'issuer', 'institution']);
  }

  /// Raw price text when `harga` is empty, e.g. "Free (selective)".
  static String? rawPrice(KatalogItem item) {
    return attr(item, const ['price', 'tuition', 'exam_fee', 'tuition_fee']);
  }

  /// Normalizes the gender classification to Men, Women, or Unisex.
  static String? gender(KatalogItem item) {
    final raw = attr(item, const ['gender', 'for', 'target_gender']);
    if (raw == null) return null;
    final text = raw.toLowerCase();
    if (text.contains('unisex')) return 'Unisex';
    if (text.contains('women') ||
        text.contains('woman') ||
        text.contains('female')) {
      return 'Women';
    }
    if (text.contains('men') || text.contains('man') || text.contains('male')) {
      return 'Men';
    }
    return null;
  }

  static String? brand(KatalogItem item) =>
      _clean(item.brand) ?? attr(item, const ['brand']);

  /// Splits a multi-value attribute such as "Black; Blue" into single values.
  static List<String> splitValues(String? raw) {
    if (raw == null) return const [];
    return raw
        .split(';')
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList();
  }

  /// Sizes recorded for the product, e.g. ["S–XXL"] or ["M", "L"].
  static List<String> sizes(KatalogItem item) {
    final raw = attr(item, const ['sizes', 'size', 'available_sizes']);
    return splitValues(raw);
  }

  /// Colors recorded for the product.
  static List<String> colors(KatalogItem item) {
    final raw = attr(item, const ['colors', 'color', 'available_colors']);
    return splitValues(raw);
  }

  static String? style(KatalogItem item) =>
      attr(item, const ['style']) ?? attr(item, const ['type']);

  static String? type(KatalogItem item) => attr(item, const ['type']);

  static String? material(KatalogItem item) => attr(item, const ['material']);

  static String? fit(KatalogItem item) => attr(item, const ['fit']);

  /// Values used to filter [item] by [filterKey]. Empty when not available.
  static List<String> filterValues(KatalogItem item, String filterKey) {
    switch (filterKey) {
      case 'gender':
        final value = gender(item);
        return value == null ? const [] : [value];
      case 'size':
        return sizes(item);
      case 'color':
        return colors(item);
      case 'brand':
        final value = brand(item);
        return value == null ? const [] : [value];
      case 'style':
        final value = style(item);
        return value == null ? const [] : [value];
      case 'type':
        final value = type(item);
        return value == null ? const [] : [value];
      case 'material':
        final value = material(item);
        return value == null ? const [] : [value];
      case 'fit':
        final value = fit(item);
        return value == null ? const [] : [value];
      default:
        final value = attr(item, [filterKey]);
        return value == null ? const [] : [value];
    }
  }

  /// Learning method derived from the recorded format/location fields.
  /// Returns Self-paced, Live online, Computer-based exam, a neutral mode
  /// (Online, On-campus, Hybrid), or null when nothing is recorded.
  static String? learningMethod(KatalogItem item) {
    final explicit = attr(item, const [
      'method',
      'learning_method',
      'delivery',
      'mode',
      'learning_mode',
    ]);
    if (explicit != null) {
      final normalized = _normalizeMethod(explicit);
      if (normalized != null) return normalized;
    }
    final parts = <String>[];
    for (final key in const ['format', 'schedule']) {
      final value = attr(item, [key]);
      if (value != null) parts.add(value);
    }
    final location = attr(item, const ['location', 'campus']);
    if (location != null) {
      final lower = location.toLowerCase();
      final locationIsOnline =
          lower.contains('online') || lower.contains('remote');
      if (!locationIsOnline) parts.add('offline on-campus');
    }
    if ((item.spesifikasi ?? '').trim().isNotEmpty) {
      parts.add(item.spesifikasi!.trim());
    }
    if (parts.isEmpty) return null;
    return _normalizeMethod(parts.join(' '));
  }

  /// Learning method from a raw text such as `Format: Online` or
  /// `Online + On-campus`. Null when no method keyword is found.
  static String? learningMethodFromText(String? raw) =>
      _normalizeMethod(raw ?? '');

  static String? _normalizeMethod(String raw) =>
      ValueMappingEngine.learningMethodOf(raw);

  static String? _value(KatalogItem item, List<String> keys) =>
      attr(item, keys);

  /// Detail rows for the selected Education subcategory. Only fields with a
  /// value in the database are returned.
  static List<MapEntry<String, String>> educationDetailFields(
    KatalogItem item,
    String subcategory, {
    required String priceText,
  }) {
    final rows = <MapEntry<String, String>>[];
    void add(String label, String? value) {
      final clean = _clean(value);
      if (clean != null) rows.add(MapEntry(label, clean));
    }

    String? priceValue() {
      if (item.harga != null) {
        final text = _clean(priceText);
        if (text != null && text != '-') return text;
      }
      // Baris dengan harga teks saja (mis. "USD 100" atau "Rp 0").
      return rawPrice(item) ??
          _value(item, const ['exam_fee', 'tuition', 'fee', 'price']);
    }

    switch (subcategory) {
      case 'Course':
        add('Provider', provider(item));
        add('Price', priceValue());
        add('Duration', _value(item, const ['duration']));
        add('Level', _value(item, const ['level']));
        add('Certificate availability', _value(item, const ['certificate']));
        add(
          'Learning method',
          learningMethod(item) ?? _value(item, const ['format']),
        );
        add(
          'Learning materials',
          _value(item, const ['materials', 'learning_materials', 'program']),
        );
        add('Workload', _value(item, const ['workload']));
        add('Features', _value(item, const ['features']));
        break;
      case 'Certification':
        add('Issuing organization', provider(item));
        add('Type', _value(item, const ['type']));
        add(
          'Examination or program fee',
          priceValue() ?? _value(item, const ['exam_fee', 'fee', 'price']),
        );
        add('Study duration', _value(item, const ['duration']));
        add(
          'Examination method',
          _value(item, const ['exam_method', 'examination_method', 'format']) ??
              learningMethod(item),
        );
        add('Validity period', _value(item, const ['validity', 'validity_period']));
        add('Description', _value(item, const ['description']));
        add(
          'Requirements',
          _value(item, const [
            'requirements',
            'requirement',
            'prerequisites',
            'eligibility',
          ]),
        );
        break;
      case 'Bootcamp':
        add('Provider', provider(item));
        add('Price', priceValue());
        add('Duration', _value(item, const ['duration']));
        add('Format', _value(item, const ['format']));
        add(
          'Curriculum',
          _value(item, const [
            'curriculum',
            'materials',
            'tracks',
            'program',
            'learning_materials',
          ]),
        );
        add(
          'Projects or practical assignments',
          _value(item, const [
            'projects',
            'practical',
            'practical_assignments',
            'assignments',
          ]),
        );
        add(
          'Learning method',
          learningMethod(item) ?? _value(item, const ['location', 'format']),
        );
        add(
          'Batch schedule',
          _value(item, const ['batch', 'batch_schedule', 'schedule', 'intake']),
        );
        break;
      case 'University':
        add('Institution', provider(item));
        add(
          'Study program / major',
          _value(item, const [
            'study_program',
            'major',
            'programs',
            'notable_programs',
            'program',
          ]),
        );
        add(
          'Education level',
          _value(item, const [
            'education_level',
            'level',
            'degree_level',
            'degree',
          ]),
        );
        add('Field', _value(item, const ['field']));
        add('Cluster', _value(item, const ['cluster']));
        add(
          'Accreditation',
          _value(item, const ['accreditation', 'akreditasi']),
        );
        add('Location', _value(item, const ['location']));
        add(
          'Tuition fees',
          priceValue() ?? _value(item, const ['tuition', 'tuition_fee', 'price']),
        );
        add('Duration', _value(item, const ['duration']));
        add('Description', _value(item, const ['description']));
        break;
      case 'Training Program':
        add('Organizer', provider(item));
        add('Price', priceValue());
        add('Duration', _value(item, const ['duration']));
        add('Type', _value(item, const ['type']));
        add(
          'Learning materials',
          _value(item, const [
            'materials',
            'learning_materials',
            'catalog',
            'program',
          ]),
        );
        add(
          'Learning method',
          learningMethod(item) ?? _value(item, const ['format']),
        );
        add('Certificate availability', _value(item, const ['certificate']));
        break;
      default:
        // Subkategori Education baru dari database tetap menampilkan semua
        // atribut yang tersimpan, tanpa daftar kolom tetap.
        for (final entry in item.atribut.entries) {
          final key = entry.key.toString().trim();
          if (key.isEmpty) continue;
          if (const {
            'price',
            'harga',
            'provider',
            'rating',
            'spesifikasi',
          }.contains(key.toLowerCase())) {
            continue;
          }
          add(key, entry.value?.toString());
        }
        break;
    }
    return rows;
  }

  /// Detail rows for a Fashion product. Only fields with data are returned.
  static List<MapEntry<String, String>> fashionDetailFields(
    KatalogItem item, {
    required String priceText,
  }) {
    final rows = <MapEntry<String, String>>[];
    void add(String label, String? value) {
      final clean = _clean(value);
      if (clean != null) rows.add(MapEntry(label, clean));
    }

    add('Brand', brand(item));
    add('Subcategory', item.namaSubKategori);
    add('Gender', gender(item));
    final price = _clean(priceText);
    add('Price', price == null || price == '-' ? rawPrice(item) : price);
    add('Material', material(item));
    return rows;
  }
}
