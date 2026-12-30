import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart' hide Text;
import 'package:mychoice_app/core/localization/localized_text.dart';
import 'package:provider/provider.dart';
import 'package:mychoice_app/core/theme/app_colors.dart';
import 'package:mychoice_app/core/theme/app_typography.dart';
import 'package:mychoice_app/core/widgets/mobile_background.dart';
import 'package:mychoice_app/core/widgets/guest_bottom_navigation.dart';
import 'package:mychoice_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:mychoice_app/features/katalog/data/repositories/supabase_katalog_repository.dart';
import 'package:mychoice_app/features/katalog/domain/entities/katalog_item.dart';
import 'package:mychoice_app/features/katalog/domain/repositories/katalog_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Guest catalogue: one reusable screen for every category.
class GuestCategoryDetailScreen extends StatefulWidget {
  final String categoryName;
  final String? subcategoryName;
  final String? alternativeId;

  const GuestCategoryDetailScreen({
    super.key,
    required this.categoryName,
    this.subcategoryName,
    this.alternativeId,
  });

  @override
  State<GuestCategoryDetailScreen> createState() =>
      _GuestCategoryDetailScreenState();
}

class _GuestCategoryDetailScreenState extends State<GuestCategoryDetailScreen> {
  // Same palette as Guest Explore and the approved prototype.
  static const _heading = Color(0xFF581845);
  static const _ink = Color(0xFF60396E);
  static const _muted = Color(0xFF80658F);
  static const _surface = Color(0xFFF1F4F5);
  static const _soft = Color(0xFFE7E1F1);
  static const _bento = Color(0xFFEBE6F3);
  static const _priceSurface = Color(0xFFE2D9F3);
  static const _line = Color(0xFFDCD5E1);
  static const _priceKey = '@price';
  static const _ratingKey = '@rating';

  late final KatalogRepository _repository;
  List<String> _subcategories = [];
  List<KatalogItem> _items = [];
  List<_Criterion> _officialCriteria = [];
  bool _criteriaError = false;
  String? _subcategory;
  final List<String> _activePriorities = [];
  final Map<String, Set<String>> _fashionFilters = {};
  bool get _isFashion => widget.categoryName.trim().toLowerCase() == 'fashion';
  bool get _isEducation => widget.categoryName.trim().toLowerCase() == 'education';
  bool get _isTechnology => widget.categoryName.trim().toLowerCase() == 'technology';
  bool get _supportsFilters => _isFashion || _isEducation || _isTechnology;
  final Set<String> _selectedIds = {};
  bool _loadingCategories = true;
  bool _loadingItems = false;
  bool _categoryError = false;
  bool _itemError = false;
  bool _openingGate = false;
  bool _dropdownOpen = false;
  bool _showUnlockBackdrop = false;
  int _request = 0;
  String? _searchMatchId;
  bool _searchArgumentsRead = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_searchArgumentsRead) return;
    _searchArgumentsRead = true;
    _searchMatchId = widget.alternativeId;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map && args['alternativeId'] is String) {
      _searchMatchId = args['alternativeId'] as String;
    }
  }

  @override
  void initState() {
    super.initState();
    _repository = SupabaseKatalogRepository(Supabase.instance.client);
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final ticket = ++_request;
    setState(() {
      _loadingCategories = true;
      _categoryError = false;
      _loadingItems = false;
      _itemError = false;
    });
    try {
      final overview = await _repository.getOverview();
      final categoryIds = overview.categories
          .where((c) => c.name == widget.categoryName)
          .map((c) => c.id).toSet();
      final subs = overview.subcategories
          .where((s) => categoryIds.contains(s.categoryId)).toList()
        ..sort((a, b) => a.id.compareTo(b.id));
      final names = subs.map((s) => s.name).toSet().toList();
      if (!mounted || ticket != _request) return;
      final previous = _subcategory ?? widget.subcategoryName;
      final next = names.contains(previous) ? previous : null;
      setState(() {
        _subcategories = names;
        _loadingCategories = false;
        if (_subcategory != next) {
          _selectedIds.clear();

          _activePriorities.clear();
          _fashionFilters.clear();
          _items = [];
          _officialCriteria = [];
          _criteriaError = false;
        }
        _subcategory = next;
      });
      if (next != null) await _loadItems(next);
    } catch (error) {
      if (!mounted || ticket != _request) return;
      debugPrint('Guest category overview load failed: $error');
      setState(() {
        _loadingCategories = false;
        _categoryError = true;
      });
    }
  }

  Future<void> _loadItems(String name) async {
    final ticket = ++_request;
    setState(() {
      _loadingItems = true;
      _itemError = false;
    });
    try {
      final rows = await _repository.getKatalog(
        kategori: widget.categoryName,
        subKategori: name,
      );
      final seen = <String>{};
      final items = rows.where((item) =>
          item.namaKategori == widget.categoryName &&
          item.namaSubKategori == name && seen.add(item.id)).toList();
      if (!mounted || ticket != _request) return;
      var official = <_Criterion>[];
      var criteriaFailed = false;
      if (items.isNotEmpty) {
        try {
          official = await _loadOfficialCriteria(items.first.idSubKategori);
        } catch (error) {
          criteriaFailed = true;
          debugPrint('Guest official criteria load failed: $error');
        }
      }
      if (!mounted || ticket != _request) return;
      setState(() {
        _officialCriteria = official;
        _criteriaError = criteriaFailed;
        _items = items;
        _loadingItems = false;
        _selectedIds.retainAll(items.map((item) => item.id).toSet());
        final available = _criteria;
        _fashionFilters.removeWhere((key, values) {
          values.retainAll(_filterChoices(key).keys);
          return values.isEmpty || !available.any((c) => c.key == key);
        });
        _activePriorities.removeWhere((key) => !available.any((c) => c.key == key));
      });
    } catch (error) {
      if (!mounted || ticket != _request) return;
      debugPrint('Guest category options load failed: $error');
      setState(() {
        _loadingItems = false;
        _itemError = true;
      });
    }
  }

  void _chooseSubcategory(String? name) {
    if (name == _subcategory) return;
    ++_request; // Invalidate any older request.
    setState(() {
      _subcategory = name;
      _searchMatchId = null;

          _activePriorities.clear();
          _fashionFilters.clear();
      _selectedIds.clear();
      _items = [];
      _officialCriteria = [];
      _criteriaError = false;
      _loadingItems = false;
      _itemError = false;
    });
    if (name != null) _loadItems(name);
  }

  // Attribute keys are supplied by Supabase. No product/specification values
  // are hardcoded here. Only UI labels and conservative sorting rules.
  Map<String, dynamic> _attributes(KatalogItem item) {
    final result = <String, dynamic>{};
    void visit(Map<dynamic, dynamic> map, [String prefix = '']) {
      for (final entry in map.entries) {
        final key = '$prefix${entry.key}'.trim();
        final value = entry.value;
        if (key.isEmpty || value == null) continue;
        if (value is Map) {
          // Common JSON shape: {value: 16, unit: 'GB'}.
          if (value.containsKey('value') && value['value'] != null) {
            final unit = value['unit']?.toString().trim() ?? '';
            result[key] = unit.isEmpty ? value['value'] : '${value['value']} $unit';
          } else {
            visit(value, '${key}_');
          }
        } else if (value is String && value.trim().isEmpty) {
          continue;
        } else {
          result[key] = value;
        }
      }
    }
    visit(item.atribut);
    return result;
  }

  String _normalized(String key) => key
      .replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]}_${m[2]}')
      .toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

  String _label(String key) {
    if (key == _priceKey) return 'Price';
    if (key == _ratingKey) return 'Rating';
    final normalized = _normalized(key);
    const aliases = {
      'ram_gb': 'RAM', 'ram': 'RAM', 'storage_gb': 'Storage',
      'storage': 'Storage', 'battery_hours': 'Battery',
      'battery_life_hours': 'Battery', 'battery_mah': 'Battery Capacity',
      'battery_capacity_mah': 'Battery Capacity', 'refresh_rate_hz': 'Refresh Rate',
      'weight_kg': 'Weight (kg)', 'weight_g': 'Weight (g)',
      'vram_gb': 'VRAM', 'screen_size_inches': 'Screen Size',
      'colors': 'Color', 'sizes': 'Size', 'fill': 'Fill Material',
      'native_currency': 'Original Currency', 'native_price': 'Original Price',
      'tuition': 'Tuition Fee',
      'exam_fee': 'Exam Fee', 'boost_clock': 'Boost Clock',
      'warna': 'Color', 'ukuran': 'Size', 'bahan': 'Material',
      'durasi': 'Duration', 'berat': 'Weight',
    };
    if (aliases.containsKey(normalized)) return aliases[normalized]!;
    final spaced = key.replaceAllMapped(RegExp(r'([a-z])([A-Z])'),
        (m) => '${m[1]} ${m[2]}');
    return spaced.split(RegExp(r'[_\s-]+')).where((w) => w.isNotEmpty)
        .map((w) => ['ram', 'ssd', 'vram', 'cpu', 'gpu', 'gb', 'mah', 'hz']
            .contains(w.toLowerCase()) ? w.toUpperCase() :
            '${w[0].toUpperCase()}${w.substring(1)}').join(' ');
  }

  String _unitHint(String key) {
    final k = _normalized(key);
    const units = {'gb': 'GB', 'tb': 'TB', 'mah': 'mAh', 'hz': 'Hz',
      'ghz': 'GHz', 'kg': 'kg', 'g': 'g', 'hours': 'hrs',
      'minutes': 'min', 'inches': 'in', 'mm': 'mm', 'cm': 'cm',
      'watts': 'W', 'w': 'W', 'wh': 'Wh'};
    return units[k.split('_').last] ?? '';
  }

  String _numberText(num value) => value % 1 == 0
      ? value.toStringAsFixed(0) : value.toString();

  String _priceText(KatalogItem item) {
    if (_isEducation) {
      final attrs = _attributes(item);
      for (final key in ['tuition', 'exam_fee', 'price']) {
        for (final entry in attrs.entries) {
          if (_normalized(entry.key) == key) return entry.value.toString();
        }
      }
    }
    final price = item.harga;
    if (price == null) return 'Not available';
    final currency = (item.mataUang ?? '').trim();
    final idr = ['idr', 'rp', 'rp.'].contains(currency.toLowerCase());
    if (idr) {
      final parts = price.toStringAsFixed(price % 1 == 0 ? 0 : 2).split('.');
      final integer = parts.first.replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.',
      );
      return 'Rp $integer${parts.length > 1 ? ',${parts[1]}' : ''}';
    }
    return '${currency.isEmpty ? '' : '$currency '}${_numberText(price)}';
  }

  // Education display only: never feed these labels into numeric parsing.
  String _educationDisplayText(String key, String original) {
    final text = original.trim();
    final lower = text.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    if (const {'', 'null', 'n/a', 'unknown', '-'}.contains(lower)) {
      return 'Not available';
    }
    if (key == 'format') {
      const labels = {
        'online': 'Online',
        'online self-paced': 'Self-paced online',
        'online – self-paced': 'Self-paced online',
        'online live / online class': 'Live online class',
        'online/program sesuai level': 'Online / Level-based program',
        'paket tanpa tutorial tatap muka': 'Package without face-to-face tutorials',
      };
      return labels[lower] ?? text;
    }
    if (key == 'accreditation' && lower == 'terakreditasi') return 'Accredited';
    if (key == 'certificate') {
      if (lower == 'verifiedcert, specialization') {
        return 'Verified certificate, specialization';
      }
      if (lower == 'verifiedcert') return 'Verified certificate';
      if (lower == 'sertifikat') return 'Certificate';
      if (const {'yes', 'true', 'available'}.contains(lower)) {
        return 'Certificate available';
      }
      if (_certificateAvailability(text) == 'Not available') {
        return 'No certificate';
      }
    }
    if (key == 'field') {
      const labels = {'sosial': 'Social Sciences', 'pendidikan': 'Education',
        'pertanian': 'Agriculture', 'kesehatan': 'Health',
        'ekonomi': 'Economics', 'teknik': 'Engineering'};
      return labels[lower] ?? text;
    }
    if (key == 'cluster' && lower == 'non stem') return 'Non-STEM';
    if (key == 'location') return _educationLocationText(text);
    if (const {'curriculum', 'materials', 'learning_materials'}.contains(key) &&
        lower == 'materi dan silabus mengikuti halaman program') {
      return 'Materials and syllabus follow the program page.';
    }
    if (const {'curriculum', 'materials', 'learning_materials'}.contains(key)) {
      return _educationDescriptionText(text);
    }
    if (key == 'language') return _educationFilterLabels(key, text).join(' + ');
    if (!const {'duration', 'study_duration', 'exam_duration', 'validity',
        'exam_time', 'duration_hours', 'duration_minutes', 'workload'}.contains(key)) {
      return text;
    }
    final qualified = RegExp(
      r'^(\d+(?:[.,]\d+)?\s*(?:hours?|hrs?|h|jam|heures?|horas?)(?:\s*\d+\s*(?:minutes?|mins?|m|menit))?)\s*,?\s*(less than one week)$',
      caseSensitive: false,
    ).firstMatch(text);
    if (qualified != null) {
      final duration = _educationDisplayText(key, qualified[1]!);
      return '$duration — Less than one week';
    }
    final hours = RegExp(
      r'^(\d+(?:[.,]\d+)?)\s*(?:hours?|hrs?|h|jam|heures?|horas?)(?:\s*(\d+)\s*(?:minutes?|mins?|m|menit))?$',
    ).firstMatch(lower);
    final minutes = RegExp(r'^(\d+)\s*(?:minutes?|mins?|m|menit)$').firstMatch(lower);
    double? total;
    if (hours != null) {
      total = double.parse(hours[1]!.replaceAll(',', '.')) * 60 +
          double.parse(hours[2] ?? '0');
    } else if (minutes != null) {
      total = double.parse(minutes[1]!);
    }
    if (total != null && total.isFinite && total <= 100000000 &&
        (total - total.round()).abs() < 0.0000001) {
      final whole = total.round();
      final h = whole ~/ 60;
      final m = whole % 60;
      return [if (h > 0) '$h ${h == 1 ? 'hr' : 'hrs'}',
        if (m > 0 || h == 0) '$m min'].join(' ');
    }
    final calendar = RegExp(
      r'^(\d+(?:[.,]\d+)?)\s*(weeks?|minggu|months?|bulan|years?|tahun|semesters?|semester|days?|hari)$',
    ).firstMatch(lower);
    if (calendar != null) {
      const units = {'week': 'week', 'weeks': 'week', 'minggu': 'week',
        'month': 'month', 'months': 'month', 'bulan': 'month',
        'year': 'year', 'years': 'year', 'tahun': 'year',
        'semester': 'semester', 'semesters': 'semester',
        'day': 'day', 'days': 'day', 'hari': 'day'};
      final n = double.tryParse(calendar[1]!.replaceAll(',', '.'));
      final unit = units[calendar[2]!]!;
      if (n != null && n.isFinite) return '${_numberText(n)} $unit${n == 1 ? '' : 's'}';
    }
    // Keep ranges, workload qualifiers and unfamiliar descriptions intact.
    return text;
  }

  // Normalize structured fragments only; retain unknown free text verbatim.
  String _educationDescriptionText(String text) {
    const phrases = {
      'mentor': 'Mentor',
      'sertifikat': 'Certificate',
      'proyek perusahaan': 'Company projects',
      'akses hiring partners': 'Access to hiring partners',
      'cv dan linkedin optimization': 'CV and LinkedIn optimization',
    };
    final fragments = text.split(';');
    final normalized = fragments.map((fragment) {
      final part = fragment.trim();
      final labeled = RegExp(r'^(workload|sertifikat|certificate|level)\s*:\s*(.+)$',
          caseSensitive: false).firstMatch(part);
      if (labeled != null) {
        final label = labeled[1]!.toLowerCase();
        final key = label == 'sertifikat' ? 'certificate' : label;
        final value = _educationDisplayText(key, labeled[2]!);
        return '${_labelForEducationFragment(key)}: $value';
      }
      final count = RegExp(r'^(\d+\+?)\s*(modul|video|kuis|proyek portofolio|jam live)$',
          caseSensitive: false).firstMatch(part);
      if (count != null) {
        final n = count[1]!;
        final singular = n == '1';
        const units = {'modul': 'module', 'video': 'video', 'kuis': 'quiz',
          'proyek portofolio': 'portfolio project', 'jam live': 'live hour'};
        final unit = units[count[2]!.toLowerCase()]!;
        return '$n $unit${singular ? '' : unit == 'quiz' ? 'zes' : 's'}';
      }
      final internship = RegExp(r'^virtual internship\s+(\d+)\s+minggu$',
          caseSensitive: false).firstMatch(part);
      if (internship != null) {
        final n = internship[1]!;
        return 'Virtual internship ($n ${n == '1' ? 'week' : 'weeks'})';
      }
      return phrases[part.toLowerCase()] ?? part;
    }).toList();
    if (List.generate(fragments.length, (i) => fragments[i].trim() == normalized[i]).every((same) => same)) {
      return text;
    }
    return normalized.join('; ');
  }

  String _labelForEducationFragment(String key) {
    return '${key[0].toUpperCase()}${key.substring(1)}';
  }

  String _educationLocationText(String text) {
    const provinces = {
      'jawa barat': 'West Java', 'jawa tengah': 'Central Java',
      'jawa timur': 'East Java', 'd.k.i. jakarta': 'DKI Jakarta',
      'd.i. yogyakarta': 'DI Yogyakarta', 'aceh': 'Aceh',
      'sulawesi selatan': 'South Sulawesi', 'sulawesi tenggara': 'Southeast Sulawesi',
      'sulawesi utara': 'North Sulawesi', 'sumatera barat': 'West Sumatra',
      'sumatera utara': 'North Sumatra', 'kalimantan selatan': 'South Kalimantan',
      'kalimantan timur': 'East Kalimantan', 'kalimantan utara': 'North Kalimantan',
      'kalimantan tengah': 'Central Kalimantan', 'nusa tenggara timur': 'East Nusa Tenggara',
      'nusa tenggara barat': 'West Nusa Tenggara', 'kepulauan riau': 'Riau Islands',
      'kepulauan bangka belitung': 'Bangka Belitung Islands', 'papua barat': 'West Papua',
      'maluku utara': 'North Maluku',
    };
    const cities = {'jakarta pusat': 'Central Jakarta', 'jakarta timur': 'East Jakarta',
      'jakarta selatan': 'South Jakarta', 'jakarta barat': 'West Jakarta',
      'jakarta utara': 'North Jakarta'};
    final parts = text.split(',');
    if (parts.length != 2) return text;
    var city = parts[0].trim();
    var province = parts[1].trim().replaceFirst(RegExp(r'^Prov\.\s*', caseSensitive: false), '');
    if (city.toLowerCase().startsWith('kab. ')) {
      city = '${city.substring(5).trim()} Regency';
    } else if (city.toLowerCase().startsWith('kota ')) {
      final name = city.substring(5).trim();
      city = cities[name.toLowerCase()] ?? '$name City';
    }
    province = provinces[province.toLowerCase()] ?? province;
    return '$city, $province';
  }

  String _attributeText(String key, dynamic value) {
    if (_isFashion && value is String) {
      final attribute = _fashionAttributeKey(key);
      if (attribute == 'color') {
        return value.split(';').map((part) {
          final text = part.trim();
          const colors = {'hitam': 'Black', 'putih': 'White', 'merah': 'Red',
            'biru': 'Blue', 'hijau': 'Green', 'kuning': 'Yellow',
            'cokelat': 'Brown', 'coklat': 'Brown', 'abu-abu': 'Gray',
            'ungu': 'Purple', 'merah muda': 'Pink'};
          final translated = colors[text.toLowerCase()];
          if (translated != null) return translated;
          if (RegExp(r'^[A-Z]+(?: [A-Z]+)*$').hasMatch(text)) {
            return text.toLowerCase().split(' ').map((word) =>
                '${word[0].toUpperCase()}${word.substring(1)}').join(' ');
          }
          return text;
        }).join('; ');
      }
      if (attribute == 'size') {
        return value.split(';').map((v) => _fashionFilterLabel(attribute, v)).join('; ');
      }
      return _fashionFilterLabel(attribute, value);
    }
    if (_isEducation && value is String) {
      return _educationDisplayText(_normalized(key), value);
    }
    if (value is num) {
      final unit = _unitHint(key);
      return '${_numberText(value)}${unit.isEmpty ? '' : ' $unit'}';
    }
    if (value is List) {
      return value.map((v) => _isFashion && v is String
          ? _fashionFilterLabel(_fashionAttributeKey(key), v)
          : v.toString()).join(', ');
    }
    if (value is bool) return value ? 'Yes' : 'No';
    return value.toString();
  }

  // Public priority definitions: use the same criteria metadata as decisions.
  Future<List<_Criterion>> _loadOfficialCriteria(int subcategoryId) async {
    final rows = await Supabase.instance.client
        .from('criteria')
        .select('id_kriteria, nama_kriteria, jenis_kriteria, satuan, atribut_key')
        .eq('id_sub_kategori', subcategoryId)
        .order('id_kriteria');
    final result = <_Criterion>[];
    final seen = <String>{};
    for (final row in rows) {
      final label = (row['nama_kriteria'] ?? '').toString().trim();
      final type = (row['jenis_kriteria'] ?? '').toString().trim().toLowerCase();
      final attribute = (row['atribut_key'] ?? '').toString().trim();
      final unit = (row['satuan'] ?? '').toString().trim();
      if (label.isEmpty || attribute.isEmpty ||
          (type != 'cost' && type != 'benefit')) {
        continue;
      }
      final normalized = _normalized(attribute);
      final key = const {'harga', 'price', 'harga_idr', 'price_idr'}.contains(normalized)
          ? _priceKey : normalized;
      if (!seen.add(key)) continue;
      result.add(_Criterion(key, label, type == 'cost', unit));
    }
    // Price appears first when the official definition provides it.
    return [
      ...result.where((c) => c.key == _priceKey),
      ...result.where((c) => c.key != _priceKey),
    ];
  }

  _Criterion? _criterionFor(String key) {
    for (final c in _guestCriteriaCandidates) {
      if (c.key == key) return c;
    }
    return null;
  }

  String _canonicalUnit(String value) {
    final unit = value.trim().toLowerCase();
    const aliases = {
      'rp': 'idr', 'rp.': 'idr', 'h': 'hrs', 'hr': 'hrs',
      'hour': 'hrs', 'hours': 'hrs', 'jam': 'hrs',
      'inch': 'in', 'inches': 'in', 'inci': 'in', '"': 'in', '″': 'in',
      'gram': 'g', 'grams': 'g', 'kilogram': 'kg',
      'litre': 'l', 'liter': 'l', 'liters': 'l', 'litres': 'l',
      'point': 'pts', 'points': 'pts', 'core': 'cores',
      'week': 'weeks', 'month': 'months', 'year': 'years',
      'watt': 'w', 'watts': 'w', 'minute': 'min', 'minutes': 'min',
    };
    return unit == 'null' ? '' : (aliases[unit] ?? unit);
  }

  _NumericValue? _convert(double value, String source, String target) {
    if (!value.isFinite || value < 0) return null;
    final from = _canonicalUnit(source);
    final to = _canonicalUnit(target);
    if (to.isEmpty || from == to) return _NumericValue(value, from);
    const scales = {
      'g': 1.0, 'kg': 1000.0,
      'mhz': 1.0, 'ghz': 1000.0,
      'min': 1.0, 'hrs': 60.0,
      'mb': 1.0, 'gb': 1000.0, 'tb': 1000000.0,
    };
    const families = {
      'g': 'mass', 'kg': 'mass', 'mhz': 'clock', 'ghz': 'clock',
      'min': 'time', 'hrs': 'time', 'mb': 'storage', 'gb': 'storage', 'tb': 'storage',
    };
    if (!families.containsKey(from) || families[from] != families[to]) return null;
    return _NumericValue(value * scales[from]! / scales[to]!, to);
  }

  _NumericValue? _numeric(KatalogItem item, String key) {
    final criterion = _criterionFor(key);
    if (criterion == null) return null;
    final target = _canonicalUnit(criterion.unit);
    if (_isEducation) {
      if (key == 'certificate') {
        final states = _filterValues(item, key).toSet();
        if (states.length != 1) return null;
        return _NumericValue(states.single == 'Available' ? 1.0 : 0.0, 'availability');
      }
      return _educationNumeric(item, key, target);
    }
    if (key == _priceKey) {
      final price = item.harga;
      final currency = _canonicalUnit(item.mataUang ?? '');
      if (price == null || currency.isEmpty) return null;
      return _convert(price, currency, target);
    }
    // A rank (1st, 2nd, etc.) is not necessarily a benefit score.
    // Do not infer a scoring convention from a field named ranking.
    if (key == 'ranking') return null;
    final attributes = _attributes(item);
    dynamic raw;
    for (final entry in attributes.entries) {
      if (_normalized(entry.key) == key) {
        raw = entry.value;
        break;
      }
    }
    if (_isFashion && key == 'capacity' && raw is String && target == 'l') {
      final match = RegExp(r'^(\d+(?:\.\d+)?)\s*L(?:\s*\([^()]*\))?$',
          caseSensitive: false).firstMatch(raw.trim());
      if (match != null) {
        final value = double.tryParse(match[1]!);
        return value == null ? null : _convert(value, 'l', target);
      }
    }
    // Resolution is compared by total pixel count, not width alone.
    if (key == 'resolution' && (target.isEmpty || target == 'pixels')) {
      if (raw is! String) return null;
      final resolution = RegExp(
        r'^(\d+)\s*[x×]\s*(\d+)(?:\s*\([^()]*\))?$',
        caseSensitive: false,
      ).firstMatch(raw.trim());
      if (resolution == null) return null;
      final width = double.tryParse(resolution[1]!);
      final height = double.tryParse(resolution[2]!);
      if (width == null || height == null || width <= 0 || height <= 0) return null;
      final pixels = width * height;
      return pixels.isFinite ? _NumericValue(pixels, 'pixels') : null;
    }
    if (raw is num) {
      return _convert(raw.toDouble(), target, target);
    }
    if (raw is! String) return null;
    final text = raw.trim();

    // Processor: compare total cores and the stated primary TDP.
    // Do not interpret P/E-core counts or maximum power as the main value.
    if (item.namaSubKategori.trim().toLowerCase() == 'processor') {
      if (key == 'cores' && (target.isEmpty || target == 'cores')) {
        final cores = RegExp(
          r'^(\d+)(?:\s+cores?)?(?:\s*\(\s*\d+\s*P\s*\+\s*\d+\s*E\s*\))?$',
          caseSensitive: false,
        ).firstMatch(text);
        if (cores != null) {
          final value = double.tryParse(cores[1]!);
          return value == null ? null : _convert(value, 'cores', target);
        }
      }
      if (key == 'tdp' && (target.isEmpty || target == 'w')) {
        final tdp = RegExp(
          r'^(\d+(?:\.\d+)?)\s*W(?:\s*\(\s*\d+(?:\.\d+)?\s*W\s+max\s*\))?$',
          caseSensitive: false,
        ).firstMatch(text);
        if (tdp != null) {
          final value = double.tryParse(tdp[1]!);
          return value == null ? null : _convert(value, 'w', target);
        }
      }
    }

    // Unified Memory is a RAM capacity, including on tablets.
    if (key == 'ram' && target == 'gb') {
      final memory = RegExp(
        r'^(\d+(?:\.\d+)?)\s*(GB|TB|MB)\s+Unified Memory$',
        caseSensitive: false,
      ).firstMatch(text);
      if (memory != null) {
        final value = double.tryParse(memory[1]!);
        return value == null ? null : _convert(value, memory[2]!, target);
      }
    }

    // Read the explicit leading screen size, not resolution or refresh rate.
    if (_isTechnology && (key == 'display' || key == 'size') &&
        (target == 'in' || target.isEmpty)) {
      final display = RegExp(
        r'^(\d+(?:\.\d+)?)\s*(?:["″]|inches\b|inch\b|inci\b|in\b)(?:\s+.*)?$',
        caseSensitive: false,
      ).firstMatch(text);
      if (display != null) {
        final value = double.tryParse(display[1]!);
        return value == null ? null : _convert(value, 'in', target);
      }
    }

    // Explicit advertised maximum boost clock, not a measured runtime clock.
    if (_isTechnology && key == 'boost_clock' &&
        (target == 'mhz' || target == 'ghz')) {
      final clock = RegExp(r'^up\s+to\s+(\d+(?:\.\d+)?)\s*(MHz|GHz)$',
          caseSensitive: false).firstMatch(text);
      if (clock != null) {
        final value = double.tryParse(clock[1]!);
        return value == null ? null : _convert(value, clock[2]!, target);
      }
    }

    // Preserve the existing laptop-only battery runtime policy.
    if (item.namaSubKategori.trim().toLowerCase() == 'laptop') {
      if (key == 'battery' && target == 'hrs') {
        // Compare reported hours only, never Wh. A gaming-only runtime
        // is not comparable with general-use catalogue claims.
        if (RegExp(r'\bgaming\b', caseSensitive: false).hasMatch(text)) {
          return null;
        }
        final hours = RegExp(
          r'^(?:\d+(?:\.\d+)?\s*Wh\s*\(\s*)?(?:up\s+to\s+)?(\d+(?:\.\d+)?)(?:\s*[-–]\s*\d+(?:\.\d+)?|\s*\+)?\s*(?:hours?|hrs?|h|jam)\s*\)?$',
          caseSensitive: false,
        ).firstMatch(text);
        if (hours != null) {
          // Range: lower endpoint. "Up to": stated maximum.
          // "N+": stated minimum. These are estimates, not benchmark scores.
          final value = double.tryParse(hours[1]!);
          return value == null ? null : _convert(value, 'hrs', target);
        }
        // Unitless numeric strings still use the declared criterion unit
        // through the scalar parser below. Wh-only values are rejected.
      }
    }

    // Accept a scalar with an optional unit; never pick an arbitrary number
    // from a product model, range, or a categorical description.
    var match = RegExp(r'^(\d+(?:\.\d+)?)\s*([a-zA-Z%]+|")?$', caseSensitive: false).firstMatch(text);
    if (match == null && (key == 'ram' || key == 'storage' || key == 'vram')) {
      match = RegExp(r'^(\d+(?:\.\d+)?)\s*(GB|TB|MB)\s+(?:LPDDR\dX?|DDR\d|GDDR\dX?|SSD|HDD|NVMe|UFS(?:\s+\d+(?:\.\d+)?)?|eMMC)(?:\s+(?:RAM|SSD|NVMe))?$', caseSensitive: false).firstMatch(text);
    }
    if (match == null && target == 'mah') {
      // E.g. 4,700 mAh (up to 24 hours). The leading capacity is explicit.
      match = RegExp(r'^(\d{1,3}(?:,\d{3})+|\d+(?:\.\d+)?)\s*(mAh)(?:\s*\([^()]*\))?$', caseSensitive: false).firstMatch(text);
    }
    if (match == null) return null;
    final value = double.tryParse(match[1]!.replaceAll(',', ''));
    if (value == null) return null;
    final source = match[2] ?? target;
    return _convert(value, source, target);
  }

  // Education: compare only fees with the same billing basis and explicit units.
  _NumericValue? _educationNumeric(KatalogItem item, String key, String target) {
    final sub = item.namaSubKategori.trim().toLowerCase();
    final attrs = _attributes(item);
    String valueFor(String k) {
      for (final e in attrs.entries) {
        if (_normalized(e.key) == k) return e.value.toString().trim();
      }
      return '';
    }
    if ((key == _priceKey && const {'course', 'bootcamp'}.contains(sub)) ||
        (key == 'exam_fee' && sub == 'certification')) {
      final text = valueFor(key == 'exam_fee' ? key : 'price').toLowerCase();
      if (key == _priceKey && RegExp(r'^free(?:\s*\(selective\))?$').hasMatch(text)) {
        return _NumericValue(0.0, 'idr');
      }
      final match = RegExp(r'^rp\.?\s*(\d+|\d{1,3}(?:[.,]\d{3})+)(?:\s*\(on sale\))?$').firstMatch(text);
      if (match == null) return null;
      final amount = double.tryParse(match[1]!.replaceAll(RegExp(r'[.,]'), ''));
      return amount == null ? null : _NumericValue(amount, 'idr');
    }
    if (key == 'validity' && sub == 'certification' && target == 'years') {
      final text = valueFor(key).toLowerCase();
      if (text == 'lifetime') return _NumericValue(double.infinity, 'years');
      final m = RegExp(r'^(\d+(?:\.\d+)?)\s+years?$').firstMatch(text);
      if (m != null) return _NumericValue(double.parse(m[1]!), 'years');
    }
    if (key == 'duration' && sub == 'course' && target == 'hrs') {
      // Explicit total learning time only, not weekly workload or calendar span.
      final text = valueFor(key).toLowerCase();
      final hours = RegExp(
        r'^(\d+(?:[.,]\d+)?)\s*(?:hours?|hrs?|h|jam|heures?|horas?)(?:\s*(\d+)\s*(?:minutes?|mins?|m|menit))?$',
      ).firstMatch(text);
      if (hours != null) {
        final h = double.tryParse(hours[1]!.replaceAll(',', '.'));
        final m = double.tryParse(hours[2] ?? '0');
        if (h != null && m != null && m < 60) {
          return _NumericValue(h + m / 60, 'hrs');
        }
      }
      final minutes = RegExp(r'^(\d+)\s*(?:minutes?|mins?|m|menit)$').firstMatch(text);
      if (minutes != null) {
        return _NumericValue(double.parse(minutes[1]!) / 60, 'hrs');
      }
    }
    if (key == 'duration' && sub == 'bootcamp' && target == 'weeks') {
      final m = RegExp(
        r'^(\d+(?:[.,]\d+)?)(?:\s*[-–]\s*(\d+(?:[.,]\d+)?))?\s*(weeks?|minggu|months?|bulan)$',
        caseSensitive: false,
      ).firstMatch(valueFor(key));
      if (m != null) {
        final low = double.tryParse(m[1]!.replaceAll(',', '.'));
        final high = m[2] == null ? low : double.tryParse(m[2]!.replaceAll(',', '.'));
        if (low != null && high != null && high >= low) {
          final months = const {'month', 'months', 'bulan'}.contains(m[3]!.toLowerCase());
          // Approximate calendar conversion: average Gregorian month.
          return _NumericValue(low * (months ? 365.2425 / 12 / 7 : 1), 'weeks');
        }
      }
    }
    // Exam time is not study duration. Tuition without billing basis and
    // mixed subscriptions remain non-comparable.
    return null;
  }

  bool? _lowerFirst(String key) => _criterionFor(key)?.lowerFirst;

  bool _isNumericCriterion(_Criterion c) {
    final values = _items.map((item) => _numeric(item, c.key))
        .whereType<_NumericValue>().toList();
    if (_isEducation && c.key == 'certificate') return values.isNotEmpty;
    return values.length >= 2 && values.map((v) => v.unit).toSet().length == 1;
  }

  bool _fashionFilterKey(String key) => _isFashion && const {
    'material', 'color', 'style', 'fit', 'origin', 'type', 'size',
    'water_resistance', 'fill', 'features', 'care_instructions',
  }.contains(key);

  String _fashionAttributeKey(String key) {
    final k = _normalized(key);
    if (!_isFashion) return k;
    if (k == 'colors') return 'color';
    if (k == 'sizes') return 'size';
    return k;
  }

  // Normalize certificate availability for Education priority sorting.
  // Keep the original catalogue attribute for specification tags and details.
  String? _certificateAvailability(String value) {
    final text = value.trim().toLowerCase();
    if (const {'no', 'false', 'not available', 'no certificate'}.contains(text)) {
      return 'Not available';
    }
    if (const {'yes', 'true', 'available', 'micromasters credential', 'verifiedcert', 'verifiedcert, specialization'}.contains(text) ||
        RegExp(r'^yes\s*(?:\(|\+)').hasMatch(text)) {
      return 'Available';
    }
    return null; // Unknown is not equivalent to No.
  }

  // Normalize only recognized language and learning-level labels.
  // Preserve unfamiliar labels (e.g. certification Associate/Professional).
  List<String> _educationFilterLabels(String key, String text) {
    final clean = text.trim();
    if (key == 'language') {
      return clean.split(RegExp(r'\s*[+,;/&]\s*')).map((part) {
        final label = part.trim();
        switch (label.toLowerCase()) {
          case 'bahasa indonesia':
          case 'indonesian':
            return 'Indonesian';
          case 'english':
          case 'bahasa inggris':
            return 'English';
          default:
            return label;
        }
      }).toList();
    }
    if (key == 'level') {
      final normalized = clean.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
      switch (normalized) {
        case 'beginner':
        case 'beginner-friendly':
          return ['Beginner'];
        case 'no formal level; 2 years experience recommended':
          return ['No formal level'];
        case 'intermediate':
          return ['Intermediate'];
        case 'advanced':
          return ['Advanced'];
        case 'beginner to intermediate':
          return ['Beginner', 'Intermediate'];
        case 'intermediate to advanced':
          return ['Intermediate', 'Advanced'];
        case 'beginner to advanced':
          return ['Beginner', 'Intermediate', 'Advanced'];
      }
    }
    return [clean];
  }

  bool get _isDress => _isFashion &&
      _subcategory?.trim().toLowerCase() == 'dress';

  // Presentation-only normalization. Never rewrite catalogue attributes.
  String _fashionFilterLabel(String key, String value) {
    final clean = value.trim();
    if (!_isFashion) return clean;
    final normalized = clean.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    if (key == 'material') {
      const labels = {
        'jersey': 'Jersey',
        'linen blend dengan katun dan rayon': 'Linen Blend (Cotton & Rayon)',
        'linen blend (cotton & rayon)': 'Linen Blend (Cotton & Rayon)',
        'viscose blend': 'Viscose Blend', 'woven fabric': 'Woven Fabric',
        'katun': 'Cotton', 'cotton': 'Cotton', 'poliester': 'Polyester',
        'polyester': 'Polyester', 'elastan': 'Elastane', 'elastana': 'Elastane',
        'elastane': 'Elastane', 'spandex': 'Spandex', 'viskosa': 'Viscose',
        'viscose': 'Viscose', 'poliamida': 'Polyamide', 'polyamide': 'Polyamide',
        'wol': 'Wool', 'wool': 'Wool', 'kulit sapi': 'Cow Leather',
        'cow leather': 'Cow Leather', 'akrilik': 'Acrylic', 'acrylic': 'Acrylic',
        'kuningan': 'Brass', 'brass': 'Brass', 'kaca': 'Glass', 'glass': 'Glass',
        'baja': 'Steel', 'steel': 'Steel', 'seng': 'Zinc', 'zinc': 'Zinc',
        'linen': 'Linen', 'rayon': 'Rayon', 'nylon': 'Nylon', 'silk': 'Silk',
        'stainlesssteel': 'Stainless Steel', 'stainless steel': 'Stainless Steel',
        'poliuretan': 'Polyurethane', 'polyurethane': 'Polyurethane',
        'polietilena': 'Polyethylene', 'polyethylene': 'Polyethylene',
        'triasetat': 'Triacetate', 'triacetate': 'Triacetate',
        'polimetilmetakrilat': 'Polymethyl Methacrylate',
        'polymethyl methacrylate': 'Polymethyl Methacrylate',
        'acetate': 'Acetate', 'cupro': 'Cupro',
      };
      if (labels.containsKey(normalized)) return labels[normalized]!;
      // Only rewrite complete, recognized percentage components. Preserve
      // section boundaries and leave qualified or unfamiliar compositions intact.
      final groups = <String>[];
      for (final group in clean.split(';')) {
        final components = <String>[];
        for (final part in group.split(RegExp(r',\s+(?=[A-Za-z0-9])'))) {
          final token = part.trim();
          final leading = RegExp(r'^(\d+(?:[.,]\d+)?)\s*%\s+(.+)$').firstMatch(token);
          final trailing = RegExp(r'^(.+?)\s+(\d+(?:[.,]\d+)?)\s*%$').firstMatch(token);
          final number = leading?[1] ?? trailing?[2];
          final name = leading?[2] ?? trailing?[1];
          if (number == null || name == null) return clean;
          final material = labels[name.toLowerCase().trim()];
          final amount = double.tryParse(number.replaceAll(',', '.'));
          if (material == null || amount == null || amount < 0 || amount > 100) {
            return clean;
          }
          components.add('${_numberText(amount)}% $material');
        }
        groups.add(components.join(', '));
      }
      return groups.join('; ');
    }
    if (key == 'size') {
      const sizes = {'xs', 's', 'm', 'l', 'xl', 'xxl', '3xl', '4xl', '5xl', 'xxs'};
      if (normalized == '2xl') return 'XXL';
      if (sizes.contains(normalized)) return normalized.toUpperCase();
      if (normalized == 'one size') return 'One Size';
    }
    if (key == 'fit') {
      const fits = {'regular fit': 'Regular Fit', 'slim fit': 'Slim Fit',
        'loose fit': 'Loose Fit', 'relaxed fit': 'Relaxed Fit',
        'oversized fit': 'Oversized Fit', 'body fit': 'Body Fit',
        'boxy fit': 'Boxy Fit', 'fitted': 'Fitted', 'very fitted': 'Very Fitted'};
      return fits[normalized] ?? clean;
    }
    return clean;
  }

  int _fashionSizeOrder(String value) {
    const sizes = ['xxs', 'xs', 's', 'm', 'l', 'xl', 'xxl', '3xl', '4xl', '5xl'];
    final index = sizes.indexOf(value.toLowerCase());
    return index < 0 ? sizes.length : index;
  }

  // Filter labels are deliberately separate from full product descriptions.
  List<String> _fashionPreferenceLabels(String key, String text) {
    final clean = text.trim();
    final lower = clean.toLowerCase();
    if (const {'', '-', 'null', 'n/a', 'na', 'unknown', 'not available', '[]', '{}'}.contains(lower)) return [];
    final sub = _subcategory?.trim().toLowerCase();
    if (key == 'color') {
      const colors = {'black':'Black','white':'White','grey':'Gray','gray':'Gray',
        'brown':'Brown','blue':'Blue','navy':'Navy','green':'Green','red':'Red',
        'pink':'Pink','purple':'Purple','yellow':'Yellow','orange':'Orange',
        'beige':'Beige','cream':'Cream','burgundy':'Burgundy','taupe':'Taupe',
        'khaki':'Khaki','silver':'Silver','gold':'Gold','multicolor':'Multicolor',
        'hitam':'Black','putih':'White','merah':'Red','biru':'Blue','hijau':'Green',
        'cokelat':'Brown','abu-abu':'Gray','kuning':'Yellow'};
      return colors.entries.where((e) => RegExp('\\b${e.key}\\b').hasMatch(lower))
          .map((e) => e.value).toSet().toList();
    }
    if (key == 'type') {
      if (const {'accessory','accessories','bag','bags','jewelry','outerwear','upperwear','lowerwear','fashion','dress'}.contains(lower)) return [];
      return [lower.split(RegExp(r'\s+')).map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}').join(' ')];
    }
    if (key == 'size') {
      final labels = <String>[];
      for (final part in clean.split(RegExp(r';|,(?!\d)'))) {
        final v = _fashionFilterLabel(key, part);
        if (sub == 'shoes') {
          // Never infer the sizing system or expand ambiguous ranges.
          if (RegExp(r'^(EU|US|UK)\s+\d+(?:\.\d+)?$', caseSensitive: false).hasMatch(v)) labels.add(v.toUpperCase());
        } else if (RegExp(r'^(XXS|XS|S|M|L|XL|XXL|3XL|4XL|5XL|One Size)$').hasMatch(v)) {
          labels.add(v);
        } else if (RegExp(r'^(XXS|XS|S|M|L|XL|XXL|3XL|4XL|5XL)\s*[/–-]\s*(XXS|XS|S|M|L|XL|XXL|3XL|4XL|5XL)$', caseSensitive: false).hasMatch(v)) {
          // Keep combined sizes as supplied, not individual size matches.
          labels.add(v.toUpperCase().replaceAll('–', '-'));
        }
      }
      return labels.toSet().toList();
    }
    if (key == 'fit') {
      const fits = {'body fit':'Body Fit','boxy fit':'Boxy Fit','fitted':'Fitted',
        'very fitted':'Very Fitted','loose fit':'Loose Fit','regular fit':'Regular Fit',
        'relaxed fit':'Relaxed Fit','slim fit':'Slim Fit','oversized':'Oversized Fit',
        'oversized fit':'Oversized Fit','relaxed boyfriend fit':'Relaxed Boyfriend Fit'};
      return lower.split(';').map((v) => fits[v.trim()]).whereType<String>().toSet().toList();
    }
    if (key == 'material') {
      // Conservative first release: only unqualified, single-material labels
      // or explicit 100% single-material compositions. No lining inference.
      final v = _fashionFilterLabel(key, clean);
      final match = RegExp(r'^100% (.+)$').firstMatch(v);
      final name = match?[1] ?? v;
      const known = {'Cotton','Polyester','Linen','Wool','Rayon','Nylon','Silk',
        'Viscose','Acrylic','Leather','Cow Leather','Stainless Steel','Steel','Brass','Glass','Zinc'};
      return known.contains(name) ? [name] : [];
    }
    return [_fashionFilterLabel(key, clean)];
  }

  List<String> _filterValues(KatalogItem item, String key) {
    final values = <String>[];
    for (final entry in _attributes(item).entries) {
      if (_fashionAttributeKey(entry.key) != key) continue;
      final raw = entry.value;
      final parts = raw is List ? raw : [raw];
      for (final part in parts) {
        if (part is! String && part is! num && part is! bool) continue;
        final text = part is bool ? (part ? 'Yes' : 'No') : part.toString();
        if (_isFashion) {
          values.addAll(_fashionPreferenceLabels(key, text));
          continue;
        }
        if (_isEducation && key == 'certificate') {
          final availability = _certificateAvailability(text);
          if (availability != null && !values.contains(availability)) {
            values.add(availability);
          }
          continue;
        }
        if (_isEducation && (key == 'language' || key == 'level')) {
          for (final label in _educationFilterLabels(key, text)) {
            if (label.isNotEmpty &&
                !const {'null', 'n/a', 'unknown', '-'}.contains(label.toLowerCase()) &&
                !values.contains(label)) {
              values.add(label);
            }
          }
          continue;
        }
        // Split explicit semicolon lists, not compound material descriptions.
        for (final value in (key == 'color' || key == 'size' ||
            (_isEducation && (key == 'tracks' || key == 'notable_programs')))
            ? text.split(_isFashion && key == 'size'
                ? RegExp(r';|,(?!\d)') : RegExp(r'[;,]')) : [text]) {
          final clean = value.trim();
          if (clean.isNotEmpty && !const {'null', 'n/a', 'unknown', '-'}.contains(clean.toLowerCase())) {
            values.add(_isEducation && const {'format', 'location'}.contains(key)
                ? _educationDisplayText(key, clean)
                : _fashionFilterLabel(key, clean));
          }
        }
      }
    }
    return values;
  }

  Map<String, String> _filterChoices(String key) {
    final result = <String, String>{};
    for (final item in _items) {
      for (final value in _filterValues(item, key)) {
        result.putIfAbsent(value.toLowerCase(), () => value);
      }
    }
    return result;
  }

  bool _isFilter(String key) => _fashionFilterKey(key) ||
      (_isTechnology && const {'socket', 'panel', 'resolution'}.contains(key)) ||
      (_isEducation && const {'level', 'language', 'tracks',
        'format', 'location', 'type', 'notable_programs'}.contains(key));

  // Guest-only presentation policy. Official criteria and product details
  // remain unchanged; unlisted future subcategories retain existing behavior.
  static const double _fashionMinimumCoverage = 0.70;
  static const Map<String, Set<String>> _fashionGuestCriteria = {
    'dress': {_priceKey, 'size', 'color', 'material', 'fit'},
    'shoes': {_priceKey, 'type', 'color', 'size', 'material'},
    'accessories': {_priceKey, 'type', 'color', 'material'},
    'bags': {_priceKey, 'type', 'color', 'material', 'capacity', 'weight'},
    'jewelry': {_priceKey, 'type', 'color', 'size', 'material'},
    'outerwear': {_priceKey, 'type', 'size', 'color', 'material', 'water_resistance'},
    'upperwear': {_priceKey, 'type', 'size', 'color', 'material', 'fit'},
    'lowerwear': {_priceKey, 'type', 'size', 'color', 'material', 'fit'},
  };

  // Local Guest filters only: never register these as decision criteria.
  List<_Criterion> get _guestCriteriaCandidates {
    if (!_isFashion) return _officialCriteria;
    final result = <_Criterion>[..._officialCriteria];
    for (final c in const [
      _Criterion('color', 'Color', false, ''),
      _Criterion('type', 'Type', false, ''),
      _Criterion('size', 'Size', false, ''),
    ]) {
      if (!result.any((existing) => existing.key == c.key)) result.add(c);
    }
    return result;
  }

  bool _fashionEligible(_Criterion c) {
    if (_items.isEmpty) return false;
    if (_isFilter(c.key)) {
      final signatures = <String>{};
      final choices = <String>{};
      var covered = 0;
      for (final item in _items) {
        final labels = _filterValues(item, c.key).map((v) => v.toLowerCase()).toSet();
        if (labels.isEmpty) continue;
        covered++;
        choices.addAll(labels);
        final ordered = labels.toList()..sort();
        signatures.add(ordered.join('|'));
      }
      return covered / _items.length >= _fashionMinimumCoverage &&
          choices.length >= 2 && signatures.length >= 2;
    }
    final values = _items.map((item) => _numeric(item, c.key))
        .whereType<_NumericValue>().where((v) => v.value.isFinite).toList();
    return values.length / _items.length >= _fashionMinimumCoverage &&
        values.map((v) => v.unit).toSet().length == 1 &&
        values.map((v) => v.value).toSet().length >= 2;
  }

  List<_Criterion> get _criteria {
    final allowed = _isFashion
        ? _fashionGuestCriteria[_subcategory?.trim().toLowerCase()]
        : null;
    final visible = _guestCriteriaCandidates.where((c) {
      if (allowed != null && !allowed.contains(c.key)) return false;
      if (_isFashion) return _fashionEligible(c);
      if (_isFilter(c.key)) {
        final choices = _filterChoices(c.key);
        if (_isTechnology) return choices.length >= 2;
        if (!_isEducation) return choices.isNotEmpty;
        if (choices.isEmpty) return false;
        final signatures = _items.map((item) {
          final values = _filterValues(item, c.key).map((v) => v.toLowerCase()).toSet().toList()..sort();
          return values.join('\u0000');
        }).toSet();
        return signatures.length > 1;
      }
      return _isNumericCriterion(c);
    }).toList();
    if (allowed == null) return visible;
    final order = allowed.toList();
    visible.sort((a, b) => order.indexOf(a.key).compareTo(order.indexOf(b.key)));
    return visible;
  }

  List<KatalogItem> get _visibleItems {
    final items = _filteredItems(_fashionFilters).toList();
    final priorities = List<String>.of(_activePriorities);
    final catalogueOrder = <String, int>{
      for (var i = 0; i < _items.length; i++) _items[i].id: i,
    };
    items.sort((a, b) {
      if (_searchMatchId != null) {
        if (a.id == _searchMatchId && b.id != _searchMatchId) return -1;
        if (b.id == _searchMatchId && a.id != _searchMatchId) return 1;
      }
      for (final key in priorities) {
        final direction = _lowerFirst(key);
        if (direction == null) continue;
        final av = _numeric(a, key);
        final bv = _numeric(b, key);
        if (av == null && bv != null) return 1;
        if (av != null && bv == null) return -1;
        if (av != null && bv != null) {
          final comparison = direction ? av.value.compareTo(bv.value) : bv.value.compareTo(av.value);
          if (comparison != 0) return comparison;
        }
      }
      return catalogueOrder[a.id]!.compareTo(catalogueOrder[b.id]!);
    });
    return items;
  }

  Future<void> _compare() async {
    if (_selectedIds.length < 2 || _openingGate || _loadingItems || _itemError) return;
    setState(() => _openingGate = true);
    try {
      if (!context.read<AuthProvider>().isAuthenticated) {
        final route = await _showComparisonUnlock();
        if (!mounted || route == null) return;

        // Keep the existing selections in this screen while auth is open.
        await Navigator.of(context).pushNamed(route);
        if (!mounted || !context.read<AuthProvider>().isAuthenticated) return;
      }
      if (!mounted) return;
      await Navigator.of(context).pushNamed('/create-decision', arguments: {
        'category': widget.categoryName,
        'subcategory': _subcategory,
        'options': _items.where((i) => _selectedIds.contains(i.id))
            .map((i) => i.namaPilihan).toList(),
      });
    } finally {
      if (mounted) setState(() => _openingGate = false);
    }
  }

  /// Comparison-only authentication prompt. The Home demo is unchanged.
  Future<String?> _showComparisonUnlock() async {
    final count = _selectedIds.length;
    setState(() => _showUnlockBackdrop = true);
    try {
      return await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        isDismissible: true,
        enableDrag: true,
        barrierColor: const Color(0x26000000),
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        clipBehavior: Clip.antiAlias,
        builder: (sheetContext) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _line,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Unlock your comparison',
                  textAlign: TextAlign.center,
                  style: AppTypography.sectionTitle.copyWith(
                    color: _heading,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your $count selected options are ready. Sign in to see the full result.',
                  textAlign: TextAlign.center,
                  style: _small(color: _ink).copyWith(height: 1.45),
                ),
                const SizedBox(height: 18),
                _unlockBenefit('Side-by-side specs with stronger values marked'),
                const SizedBox(height: 10),
                _unlockBenefit('A score and ranking based on your priorities'),
                const SizedBox(height: 10),
                _unlockBenefit('Decision history and what-if simulation'),
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop('/login'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary88,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 48),
                    shape: const StadiumBorder(),
                  ),
                  child: Text('Sign In', style: _small(
                    color: Colors.white, weight: FontWeight.w700,
                  ).copyWith(fontSize: 14)),
                ),
                const SizedBox(height: 9),
                OutlinedButton(
                  onPressed: () => Navigator.of(sheetContext).pop('/register'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _heading,
                    minimumSize: const Size(0, 48),
                    side: const BorderSide(color: AppColors.primary88, width: 1.3),
                    shape: const StadiumBorder(),
                  ),
                  child: Text('Create Account', style: _small(
                    color: _heading, weight: FontWeight.w600,
                  ).copyWith(fontSize: 14)),
                ),
                const SizedBox(height: 3),
                TextButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: Text('Not now', style: _small(
                    color: AppColors.primary88, weight: FontWeight.w600,
                  )),
                ),
              ],
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _showUnlockBackdrop = false);
    }
  }

  Widget _unlockBenefit(String label) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Container(
        width: 25,
        height: 25,
        decoration: const BoxDecoration(
          color: Color(0xFFE0F3E7),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check_rounded, size: 15, color: Color(0xFF43875A)),
      ),
      const SizedBox(width: 11),
      Expanded(child: Text(label, style: _small(color: _heading).copyWith(height: 1.35))),
    ],
  );

  TextStyle _small({Color color = _ink, FontWeight weight = FontWeight.w400}) =>
      AppTypography.small.copyWith(color: color, fontSize: 12, fontWeight: weight);
  TextStyle get _section => AppTypography.sectionTitle.copyWith(
      color: _heading, fontSize: 18, fontWeight: FontWeight.w600);

  @override
  Widget build(BuildContext context) {
    final criteria = _criteria;
    final visible = _visibleItems;
    return ImageFiltered(
      enabled: _showUnlockBackdrop,
      imageFilter: ImageFilter.blur(sigmaX: 3.0, sigmaY: 3.0),
      child: Scaffold(
      body: MobileBackground(
        child: SafeArea(
          bottom: false,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(children: [
                IconButton(tooltip: 'Back', onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back, color: _heading, size: 20)),
                Expanded(child: Text(widget.categoryName, textAlign: TextAlign.center,
                    style: AppTypography.screenTitle.copyWith(color: _heading,
                        fontSize: 22, fontWeight: FontWeight.w600))),
                const SizedBox(width: 48),
              ]),
            ),
            Expanded(child: RefreshIndicator(
              onRefresh: _loadCategories,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _buildFilterCard(criteria),
                  if (!_loadingCategories && !_categoryError &&
                      _subcategories.isNotEmpty) ...[
                    if (_subcategory == null) _emptyState()
                    else if (!_loadingItems && !_itemError && _items.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      if (_supportsFilters && _fashionFilters.isNotEmpty) ...[
                        _activeFashionTags(),
                        const SizedBox(height: 10),
                      ],
                      Row(children: [
                        Expanded(child: Text('Explore Options', style: _section)),
                        Text(_supportsFilters ? '${visible.length} of ${_items.length} choices' : '${visible.length.toString().padLeft(2, '0')} choices',
                            style: _small(color: _muted)),
                      ]),
                      const SizedBox(height: 10),
                      if (visible.isEmpty) _fashionEmptyState(),
                      for (final item in visible) _buildOption(item),
                    ],
                  ],
                ],
              ),
            )),
            if (_selectedIds.isNotEmpty && !_loadingCategories && !_loadingItems && !_categoryError && !_itemError)
              _buildCompareBar(),
          ]),
        ),
      ),
      bottomNavigationBar: GuestBottomNavigation(selectedIndex: 1, onTap: (index) {
        if (index == 0) Navigator.of(context).pushNamed('/guest-home');
        if (index == 1) Navigator.of(context).pushNamed('/guest-explore');
        if (index == 2) Navigator.of(context).pushNamed('/login');
      }),
      ),
    );
  }

  // The compact banner, subcategory picker and priorities share one surface.
  Widget _buildFilterCard(List<_Criterion> criteria) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .12),
            blurRadius: 12,
            offset: const Offset(3, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildBanner(),
          const SizedBox(height: 9),
          const Divider(color: _line, height: 1),
          const SizedBox(height: 10),
          if (_loadingCategories)
            const Center(child: CircularProgressIndicator())
          else if (_categoryError)
            _message('Unable to load catalogue.', retry: _loadCategories)
          else if (_subcategories.isEmpty)
            _message('No subcategories available.')
          else ...[
            _buildDropdown(),
            if (_subcategory != null) ...[
              const SizedBox(height: 12),
              const Divider(color: _line, height: 1),
              const SizedBox(height: 11),
              if (_loadingItems)
                const Center(child: CircularProgressIndicator())
              else if (_itemError)
                _message('Unable to load options.',
                    retry: () => _loadItems(_subcategory!))
              else if (_items.isEmpty)
                _message('No options available.')
              else ...[
                Text('What matters to you?', style: _section.copyWith(fontSize: 15)),
                const SizedBox(height: 7),
                if (_criteriaError)
                  _message('Unable to load priorities.', retry: () => _loadItems(_subcategory!))
                else if (_guestCriteriaCandidates.isEmpty)
                  Text('No official priorities available for this subcategory.', style: _small(color: _muted))
                else if (criteria.isEmpty)
                  Text('No comparable priorities available.',
                      style: _small(color: _muted))
                else ...[
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    children: [for (final c in criteria) _priorityChip(c)],
                  ),
                  const SizedBox(height: 7),
                  _buildPriorityStatus(),

                ],
              ],
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildBanner() {
    final String first;
    final String second;
    final String asset;
    final IconData fallback;
    switch (widget.categoryName.trim().toLowerCase()) {
      case 'technology':
        first = 'Tech that'; second = 'fits your life.';
        asset = 'assets/icons/laptop.png'; fallback = Icons.laptop_mac; break;
      case 'education':
        first = 'Learn what'; second = 'moves you.';
        asset = 'assets/icons/education.png'; fallback = Icons.school; break;
      case 'fashion':
        first = 'Style that'; second = 'feels like you.';
        asset = 'assets/icons/fashion.png'; fallback = Icons.checkroom; break;
      default:
        first = 'Find what'; second = 'fits your life.';
        asset = ''; fallback = Icons.category; break;
    }
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: _soft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: asset.isEmpty
              ? Icon(fallback, color: AppColors.primary88, size: 25)
              : Image.asset(asset, fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, __, ___) => Icon(fallback,
                      color: AppColors.primary88, size: 25)),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(children: [
                  TextSpan(text: '$first '),
                  TextSpan(text: second,
                      style: const TextStyle(fontStyle: FontStyle.italic)),
                ]),
                style: AppTypography.sectionInnerTitle.copyWith(
                  color: _heading, fontSize: 13, fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 3),
              Text('A better choice starts with you.',
                  style: _small(color: _muted).copyWith(fontSize: 10.5)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Choose Subcategory',
            style: _small(weight: FontWeight.w500).copyWith(fontSize: 11)),
        const SizedBox(height: 5),
        LayoutBuilder(builder: (context, constraints) {
          return PopupMenuButton<String>(
            tooltip: 'Choose Subcategory',
            position: PopupMenuPosition.under,
            offset: const Offset(0, 4),
            color: Colors.white,
            elevation: 7,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            constraints: BoxConstraints.tightFor(width: constraints.maxWidth),
            onOpened: () => setState(() => _dropdownOpen = true),
            onCanceled: () {
              if (mounted) setState(() => _dropdownOpen = false);
            },
            onSelected: (name) {
              if (!mounted) return;
              setState(() => _dropdownOpen = false);
              _chooseSubcategory(name);
            },
            itemBuilder: (context) => [
              for (final name in _subcategories)
                PopupMenuItem<String>(
                  value: name,
                  child: Row(children: [
                    Expanded(child: Text(name, style: _small(
                      color: _heading,
                      weight: name == _subcategory ? FontWeight.w600 : FontWeight.w400,
                    ))),
                    if (name == _subcategory)
                      const Icon(Icons.check, size: 16, color: AppColors.primary88),
                  ]),
                ),
            ],
            child: Container(
              constraints: const BoxConstraints(minHeight: 46),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _dropdownOpen ? AppColors.primary88 : _heading,
                  width: _dropdownOpen ? 1.6 : 1,
                ),
              ),
              child: Row(children: [
                Expanded(child: Text(_subcategory ?? 'Select a subcategory',
                    style: _small(color: _subcategory == null ? _muted : _heading)
                        .copyWith(fontSize: 13))),
                const SizedBox(width: 8),
                Icon(_dropdownOpen ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                    color: _ink, size: 19),
              ]),
            ),
          );
        }),
      ],
    );
  }

  Widget _priorityChip(_Criterion c) {
    final filtering = _isFilter(c.key);
    final count = _fashionFilters[c.key]?.length ?? 0;
    final active = filtering ? count > 0 : _activePriorities.contains(c.key);
    return ChoiceChip(
      label: Text(c.label),
      selected: active,
      onSelected: (value) {
        if (filtering) {
          _showFashionFilter(c);
        } else {
          setState(() {
            _searchMatchId = null;
            if (value && !_activePriorities.contains(c.key)) {
              _activePriorities.add(c.key);
            } else if (!value) {
              _activePriorities.remove(c.key);
            }
          });
        }
      },
      showCheckmark: false,
      backgroundColor: _surface,
      selectedColor: _priceSurface,
      labelStyle: _small(
        color: active ? _heading : _ink,
        weight: FontWeight.w500,
      ).copyWith(fontSize: 11),
      side: const BorderSide(color: Color(0xFF9580D4)),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 0),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
  }

  Iterable<KatalogItem> _filteredItems(Map<String, Set<String>> filters) =>
      _supportsFilters ? _items.where((item) => _matchesFilters(item, filters)) : _items;

  bool _matchesFilters(KatalogItem item, Map<String, Set<String>> filters) =>
      filters.entries.every((entry) {
        if (entry.value.isEmpty) return true;
        final values = _filterValues(item, entry.key)
            .map((value) => value.toLowerCase()).toSet();
        // Language requires every selected language; other filters use OR.
        if (_isEducation && entry.key == 'language') {
          return values.containsAll(entry.value);
        }
        return values.any(entry.value.contains);
      });

  String? _fashionDescription(String key, String value) {
    if (_isEducation && key == 'certificate') {
      if (value == 'Available') return 'Provides a certificate or credential';
      if (value == 'Not available') return 'Does not provide a certificate';
    }
    if (_isDress && key == 'material') {
      const descriptions = {
        '100% cotton': 'Natural cotton fiber',
        'linen blend (cotton & rayon)': 'A blend of linen, cotton and rayon',
        'viscose blend': 'Fabric containing viscose and other fibers',
      };
      final description = descriptions[value.toLowerCase()];
      if (description != null) return description;
    }
    const descriptions = <String, String>{
      'fit:bodycon': 'Close to the body',
      'fit:regular': 'Neither tight nor loose',
      'fit:relaxed': 'Loose and comfortable',
      'fit:oversized': 'Intentionally roomy fit',
      'fit:slim': 'Closer-fitting silhouette',
      'material:jersey': 'Soft knitted fabric',
      'material:woven fabric': 'Fabric made with interlaced threads',
      'material:cotton': 'Natural cotton fiber',
      'material:linen': 'Fabric made from flax fibers',
      'material:polyester': 'Synthetic fiber',
    };
    return descriptions['$key:${value.toLowerCase()}'];
  }

  // All Fashion choices means no restriction, including unclassified items.
  // Preserve Education language AND semantics and other existing filters.
  Map<String, Set<String>> _filtersWithSelection(
    String key, Set<String> selected, Iterable<String> available,
  ) {
    final filters = Map<String, Set<String>>.of(_fashionFilters);
    final all = available.toSet();
    if (selected.isEmpty || (_isFashion && all.isNotEmpty &&
        selected.length == all.length && selected.containsAll(all))) {
      filters.remove(key);
    } else {
      filters[key] = Set<String>.of(selected);
    }
    return filters;
  }

  Future<void> _showFashionFilter(_Criterion criterion) async {
    final key = criterion.key;
    final choices = _filterChoices(key);
    final keys = choices.keys.toList()..sort();
    if (_isFashion && key == 'size') {
      keys.sort((a, b) {
        final comparison = _fashionSizeOrder(a).compareTo(_fashionSizeOrder(b));
        return comparison == 0 ? a.compareTo(b) : comparison;
      });
    }
    if (_isEducation && (key == 'level' || key == 'language')) {
      final preferred = key == 'level'
          ? const ['beginner', 'intermediate', 'advanced']
          : const ['indonesian', 'english'];
      int order(String value) {
        final index = preferred.indexOf(value);
        return index < 0 ? preferred.length : index;
      }
      keys.sort((a, b) {
        final comparison = order(a).compareTo(order(b));
        return comparison == 0 ? a.compareTo(b) : comparison;
      });
    }
    final draft = Set<String>.of(_fashionFilters[key] ?? <String>{});
    final ticket = _request;
    final result = await showModalBottomSheet<Set<String>>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: Colors.white, barrierColor: Colors.black54,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (sheetContext) => StatefulBuilder(builder: (context, update) {
        final proposed = _filtersWithSelection(key, draft, choices.keys);
        final count = _filteredItems(proposed).length;
        return SafeArea(top: false, child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * .78),
          child: Padding(padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: _line, borderRadius: BorderRadius.circular(8)))),
              const SizedBox(height: 12),
              Text(criterion.label, style: _section),
              Text(_isEducation && key == 'certificate'
                  ? 'Choose whether a certificate is available.'
                  : _isEducation && key == 'language'
                      ? 'Choose all languages the course must support.'
                      : _isEducation && key == 'level'
                          ? 'Choose your preferred learning levels.'
                          : _isDress && key == 'material'
                                ? 'Choose your preferred materials.'
                                : _isDress && key == 'size'
                                    ? 'Choose your preferred sizes.'
                                    : 'Choose the ${criterion.label.toLowerCase()} options you like.', style: _small(color: _muted)),
              const SizedBox(height: 8),
              Flexible(child: ListView.separated(shrinkWrap: true, itemCount: keys.length,
                separatorBuilder: (_, __) => const Divider(height: 1, color: _line),
                itemBuilder: (_, index) {
                  final value = keys[index];
                  final description = _fashionDescription(key, choices[value]!);
                  return CheckboxListTile(contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: AppColors.primary88, value: draft.contains(value),
                    title: Text(choices[value]!, style: _small(color: _heading, weight: FontWeight.w600)),
                    subtitle: description == null ? null : Text(description, style: _small(color: _muted)),
                    onChanged: (checked) => update(() { if (checked == true) { draft.add(value); } else { draft.remove(value); } }));
                })),
              const SizedBox(height: 14),
              FilledButton(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE2D9F3), foregroundColor: _heading, side: const BorderSide(color: Color(0xFF9580D4)), minimumSize: const Size(0, 48), shape: const StadiumBorder()),
                onPressed: () => Navigator.of(sheetContext).pop(Set<String>.of(draft)),
                child: Text('Show $count ${count == 1 ? 'option' : 'options'}')),
            ]))));
      }),
    );
    if (!mounted || result == null || ticket != _request) return;
    final applied = _filtersWithSelection(key, result, choices.keys);
    setState(() {
      _searchMatchId = null;
      _fashionFilters
        ..clear()
        ..addAll(applied);
    });
  }

  Iterable<MapEntry<String, Set<String>>> get _orderedFilterEntries {
    if (!_isEducation) return _fashionFilters.entries;
    return _criteria.where((c) => _fashionFilters.containsKey(c.key))
        .map((c) => MapEntry(c.key, _fashionFilters[c.key]!));
  }

  Widget _activeFashionTags() => Wrap(spacing: 5, runSpacing: 1, crossAxisAlignment: WrapCrossAlignment.center, children: [
    for (final entry in _orderedFilterEntries)
      for (final value in entry.value)
        InputChip(label: Text(_filterChoices(entry.key)[value] ?? value, style: _small(color: _heading)),
          backgroundColor: _soft, deleteIconColor: _heading, visualDensity: VisualDensity.compact,
          onDeleted: () => setState(() { entry.value.remove(value); if (entry.value.isEmpty) _fashionFilters.remove(entry.key); })),
    TextButton(
      onPressed: () => setState(() => _fashionFilters.clear()),
      style: TextButton.styleFrom(
        minimumSize: Size.zero,
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
      child: const Text('Clear all'),
    ),
  ]);

  Widget _fashionEmptyState() {
    // Pick the single filter whose removal restores the most results.
    // If no single filter restores results, still offer a useful recovery
    // action by removing the first active filter rather than showing no button.
    String? removeKey;
    var bestResultCount = -1;
    for (final key in _fashionFilters.keys) {
      final remaining = Map<String, Set<String>>.fromEntries(
        _fashionFilters.entries
            .where((entry) => entry.key != key)
            .map((entry) => MapEntry(entry.key, Set<String>.of(entry.value))),
      );
      final resultCount = _items
          .where((item) => _matchesFilters(item, remaining))
          .length;
      if (resultCount > bestResultCount) {
        bestResultCount = resultCount;
        removeKey = key;
      }
    }

    final selectedCount = removeKey == null
        ? 0
        : (_fashionFilters[removeKey]?.length ?? 0);
    final removeLabel = removeKey == null
        ? null
        : (_criterionFor(removeKey)?.label ?? removeKey);
    final removeButtonLabel = removeLabel == null
        ? null
        : 'Remove $removeLabel ${selectedCount == 1 ? 'filter' : 'filters'}';

    // Keep the empty state compact and provide one clear recovery action.
    // The separate "Clear all" control remains below the active filter chips.
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 8),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      decoration: BoxDecoration(
        color: _surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: _soft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.search_rounded,
              size: 25,
              color: AppColors.primary88,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            'No options match',
            textAlign: TextAlign.center,
            style: _section.copyWith(fontSize: 16),
          ),
          const SizedBox(height: 3),
          Text(
            'Try removing one of your filters.',
            textAlign: TextAlign.center,
            style: _small(color: _muted),
          ),
          if (removeKey != null) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => setState(() => _fashionFilters.remove(removeKey)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _heading,
                  side: BorderSide(color: _heading.withValues(alpha: 0.7)),
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  shape: const StadiumBorder(),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  removeButtonLabel!,
                  textAlign: TextAlign.center,
                  style: _small(color: _heading, weight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPriorityStatus() {
    final notes = _priorityStatusNotes();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(_supportsFilters
              ? Icons.filter_list : Icons.swap_vert_rounded, size: 13, color: _muted),
        ),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            _supportsFilters ? 'Showing ${_visibleItems.length} of ${_items.length} options${_activePriorities.isEmpty ? '' : ' · ${_priorityStatusText()}'}' : _priorityStatusText(),
            style: _small(color: _muted).copyWith(fontSize: 10.5),
          ),
        ),
        if (notes.isNotEmpty) ...[
          const SizedBox(width: 4),
          Tooltip(
            message: notes.join('\n'),
            triggerMode: TooltipTriggerMode.tap,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 3, vertical: 1),
              child: Icon(Icons.info_outline_rounded, size: 13, color: _muted),
            ),
          ),
        ],
      ],
    );
  }

  String _priorityStatusText() {
    if (_activePriorities.length > 1) {
      return 'Priority: ${_activePriorities.map((key) => _criterionFor(key)?.label ?? key).join(' → ')}';
    }
    final key = _activePriorities.isEmpty ? null : _activePriorities.first;
    if (key == null) return 'Choose a priority to reorder your options.';

    final criterion = _criterionFor(key);
    if (criterion == null) return 'Choose a priority to reorder your options.';
    final label = criterion.label;
    final lowerFirst = criterion.lowerFirst;
    if (_isEducation && key == 'certificate') {
      return lowerFirst ? 'Options without certificates first.' : 'Options with certificates first.';
    }

    // Friendly copy for familiar criteria. Use the official direction so
    // changes to criteria in Supabase never contradict the displayed text.
    const costCopy = <String, String>{
      'price': 'Lowest price first.',
      'weight': 'Lightest options first.',
      'duration': 'Shortest duration first.',
      'study duration': 'Shortest study duration first.',
      'tuition fee': 'Lowest tuition fee first.',
      'exam fee': 'Lowest exam fee first.',
      'response time': 'Shortest response time first.',
      'power consumption': 'Lowest power consumption first.',
      'tdp': 'Lowest TDP first.',
    };
    const benefitCopy = <String, String>{
      'ram': 'Highest RAM first.',
      'storage': 'Largest storage first.',
      'battery life': 'Longest estimated battery life first.',
      'battery capacity': 'Largest battery capacity first.',
      'refresh rate': 'Highest refresh rate first.',
      'screen size': 'Largest screen first.',
      'display': 'Largest display first.',
      'resolution': 'Highest resolution first.',
      'capacity': 'Largest capacity first.',
      'clock speed': 'Highest clock speed first.',
      'core count': 'Highest core count first.',
      'vram': 'Largest VRAM capacity first.',
      'validity period': 'Longest validity period first.',
    };
    final name = key == _priceKey ? 'price' : label.trim().toLowerCase();
    return (lowerFirst ? costCopy[name] : benefitCopy[name]) ??
        '$label: ${lowerFirst ? 'lowest' : 'highest'} first.';
  }

  List<String> _priorityStatusNotes() {
    return _activePriorities.expand(_notesForPriority).toList();
  }

  List<String> _notesForPriority(String key) {
    final criterion = _criterionFor(key);
    if (criterion == null) return const [];
    final notes = <String>[];
    if (key == _priceKey && _items.any((item) => item.isPriceUnverified)) {
      notes.add('Some prices are unverified estimates.');
    }
    if (_isEducation && (key == _priceKey || key == 'exam_fee')) {
      notes.add('Explicit single IDR fees only; ranges, subscriptions and alternative payment plans are not ranked.');
    }
    if (_isEducation && key == 'validity') {
      notes.add('Lifetime validity is ranked above fixed-year validity.');
    }
    if (_items.any((item) => _numeric(item, key) == null)) {
      notes.add(_isEducation && key == 'certificate'
          ? 'Unknown certificate status last.' : (_isEducation ? 'Missing or non-comparable values last.' : 'Unavailable values last.'));
    }
    if (_isTechnology && key == 'boost_clock') {
      notes.add('Advertised maximum boost clock, not measured performance.');
    }
    if (_isEducation && key == 'duration') {
      if (_subcategory?.trim().toLowerCase() == 'bootcamp') {
        notes.add('Months converted to approximate weeks; ranges use the lower endpoint.');
      } else {
        notes.add('Explicit total learning hours only; weekly workloads and calendar spans are excluded.');
      }
    }
    if (key == 'battery' &&
        _subcategory?.trim().toLowerCase() == 'laptop' &&
        _canonicalUnit(criterion.unit) == 'hrs') {
      // Preserve the existing comparison policy without the long status text.
      notes.add('Runtime estimates: ranges/+ use minimum; "up to" uses maximum. Gaming-only runtime excluded.');
    }
    return notes;
  }

  String _displaySignature(String value) => value.trim().toLowerCase()
      .replaceAll(RegExp(r'\s+'), ' ');

  bool _hasDisplayValue(dynamic value) {
    if (value == null) return false;
    if (value is List) return value.any(_hasDisplayValue);
    if (value is Map) return value.values.any(_hasDisplayValue);
    return !const {'', 'null', 'n/a', 'unknown', '-', '[]', '{}',
      'not available'}.contains(_displaySignature(value.toString()));
  }

  List<MapEntry<String, dynamic>> _specificationEntries(KatalogItem item) {
    final entries = <MapEntry<String, dynamic>>[];
    final seen = <String>{};
    final price = _displaySignature(_priceText(item));
    for (final entry in _attributes(item).entries) {
      if (!_hasDisplayValue(entry.value)) continue;
      final key = _normalized(entry.key);
      final text = _displaySignature(_attributeText(entry.key, entry.value));
      if (const {'price', 'harga', 'price_idr', 'harga_idr', 'tuition', 'exam_fee'}.contains(key)
          && (text == price || (entry.value is num && entry.value == item.harga &&
              const {'price', 'harga', 'price_idr', 'harga_idr'}.contains(key)))) {
        continue;
      }
      if (item.rating != null && const {'rating', 'score'}.contains(key) &&
          text == _displaySignature(item.rating.toString())) {
        continue;
      }
      if (key == 'brand' && text == _displaySignature(item.brand ?? '')) continue;
      if (key == 'model' && text == _displaySignature(item.namaPilihan)) continue;
      if (!seen.add('${_fashionAttributeKey(entry.key)}|$text')) continue;
      entries.add(entry);
    }
    final nativePrices = entries.where((e) => _normalized(e.key) == 'native_price').toList();
    entries.removeWhere((entry) {
      if (_normalized(entry.key) != 'native_currency') return false;
      final currency = entry.value.toString().trim().toUpperCase();
      if (!RegExp(r'^[A-Z]{3}$').hasMatch(currency)) return false;
      return nativePrices.any((price) => RegExp(
        r'^' + currency + r'\s+\d', caseSensitive: false,
      ).hasMatch(price.value.toString().trim()));
    });
    if (item.rating != null) entries.add(MapEntry(_ratingKey, item.rating));
    final preferred = _guestCriteriaCandidates.map((c) => c.key).toList();
    int rank(MapEntry<String, dynamic> entry) {
      if (_isPrioritySpec(entry)) return 0;
      final index = preferred.indexOf(_fashionAttributeKey(entry.key));
      return index < 0 ? preferred.length + 1 : index + 1;
    }
    final indexed = entries.asMap().entries.toList();
    indexed.sort((a, b) {
      final comparison = rank(a.value).compareTo(rank(b.value));
      return comparison == 0 ? a.key.compareTo(b.key) : comparison;
    });
    return indexed.map((entry) => entry.value).toList();
  }

  String _additionalDetails(KatalogItem item, List<MapEntry<String, dynamic>> entries) {
    final raw = item.spesifikasi?.trim() ?? '';
    if (!_hasDisplayValue(raw)) return '';
    final known = <String>{
      _displaySignature(item.namaPilihan),
      _displaySignature(_priceText(item)),
      for (final entry in entries) ...[
        _displaySignature(entry.value.toString()),
        _displaySignature(_attributeText(entry.key, entry.value)),
        _displaySignature('${_label(entry.key)}: ${entry.value}'),
        _displaySignature('${_label(entry.key)}: ${_attributeText(entry.key, entry.value)}'),
      ],
    };
    if (known.contains(_displaySignature(raw))) return '';
    // A semicolon can also separate colors or sizes. Match entire labeled
    // fields, including their continuation values, before hiding anything.
    final fields = <String, Set<String>>{};
    for (final entry in entries) {
      final key = _label(entry.key).toLowerCase();
      fields.putIfAbsent(key, () => <String>{}).addAll([
        _displaySignature(entry.value.toString()),
        _displaySignature(_attributeText(entry.key, entry.value)),
      ]);
    }
    final parts = raw.split(';');
    final groups = <String>[];
    for (final part in parts) {
      if (groups.isNotEmpty && !part.contains(':')) {
        groups[groups.length - 1] += ';$part';
      } else {
        groups.add(part);
      }
    }
    // Only hide the whole block if every field is a verified duplicate.
    // Mixed or unfamiliar descriptions remain intact.
    final duplicate = groups.every((group) {
      final colon = group.indexOf(':');
      if (colon < 0) return false;
      final label = _label(group.substring(0, colon).trim()).toLowerCase();
      final value = _displaySignature(group.substring(colon + 1));
      return fields[label]?.contains(value) ?? false;
    });
    return duplicate ? '' : raw;
  }

  String _compactSpecText(MapEntry<String, dynamic> entry) {
    final rawValue = _attributeText(entry.key, entry.value).trim();
    final value = rawValue;
    if (_isEducation) {
      if (_normalized(entry.key) == 'certificate') {
        final status = _certificateAvailability(entry.value.toString());
        if (status == 'Available') return 'Certificate available';
        if (status == 'Not available') return 'No certificate';
        return 'Certificate status unknown';
      }
      return value;
    }
    final label = _label(entry.key);
    if (_isFashion) {
      if (_fashionAttributeKey(entry.key) == 'fit' || value == 'One Size') return value;
      return '$label: $value';
    }
    final normalizedLabel = label.toLowerCase();

    // Some values already describe themselves (e.g. processor model names).
    if (normalizedLabel == 'processor' ||
        normalizedLabel == 'camera' ||
        normalizedLabel == 'display' ||
        normalizedLabel == 'gpu' ||
        normalizedLabel == 'model' ||
        value.toLowerCase().contains(normalizedLabel)) {
      return value;
    }

    String shortLabel = label;
    if (label == 'Battery Capacity') shortLabel = 'Battery';
    if (label == 'Screen Size') shortLabel = 'Display';
    if (label.startsWith('Weight')) shortLabel = 'Weight';

    return '$value $shortLabel'.trim();
  }

  bool _isPrioritySpec(MapEntry<String, dynamic> entry) =>
      (_supportsFilters && (_fashionFilters[_fashionAttributeKey(entry.key)]?.isNotEmpty ?? false)) ||
      (_activePriorities.where((key) => key != _priceKey).contains(_fashionAttributeKey(entry.key)));

  String _prioritySpecText(
    KatalogItem item,
    MapEntry<String, dynamic> entry,
  ) {
    final original = _compactSpecText(entry);
    if (!_isPrioritySpec(entry)) return original;

    // Use the same parsed capacity as sorting, without the extra charging
    // or runtime claims. Keep the full original value in More Details.
    final key = _normalized(entry.key);
    final numeric = _numeric(item, key);
    if (numeric != null && numeric.unit == 'mah') {
      final capacity = _numberText(numeric.value).split('.');
      final grouped = capacity.first.replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',',
      );
      final value = capacity.length > 1 ? '$grouped.${capacity[1]}' : grouped;
      return '$value mAh Battery';
    }
    // In particular, preserve laptop battery ranges and "up to" wording.
    return original;
  }

  List<MapEntry<String, dynamic>> _compactSpecificationEntries(
    KatalogItem item,
  ) {
    final entries = _specificationEntries(item);
    entries.removeWhere((entry) {
      if (_isPrioritySpec(entry)) return false;
      final key = _fashionAttributeKey(entry.key);
      if (const {'native_price', 'native_currency'}.contains(key)) return true;
      if (_isFashion && key == 'type') {
        final value = entry.value.toString().trim().toLowerCase();
        final sub = _subcategory?.trim().toLowerCase();
        return (sub == 'accessories' && value == 'accessory') ||
            (sub == 'bags' && value == 'bag') ||
            (sub == 'jewelry' && value == 'jewelry');
      }
      return false;
    });
    // Fashion cards prioritize meaningful Guest criteria over incidental details.
    // Keep More Details and active filter/sort priority unchanged.
    if (_isFashion) {
      final preferred = _fashionGuestCriteria[_subcategory?.trim().toLowerCase()];
      if (preferred != null) {
        final active = entries.where(_isPrioritySpec).toList();
        final relevant = entries.where((entry) =>
            !_isPrioritySpec(entry) &&
            preferred.contains(_fashionAttributeKey(entry.key))).toList();
        final other = entries.where((entry) =>
            !_isPrioritySpec(entry) &&
            !preferred.contains(_fashionAttributeKey(entry.key))).toList();
        final color = other.where((entry) =>
            _fashionAttributeKey(entry.key) == 'color').toList();
        other.removeWhere((entry) => _fashionAttributeKey(entry.key) == 'color');
        entries
          ..clear()
          ..addAll(active)
          ..addAll(relevant)
          ..addAll(color)
          ..addAll(other);
      }
    }

    // The active attribute is already first in entries. Do not discard it
    // just because its original specification is longer than other tags.
    final compact = entries.where((entry) {
      final text = _prioritySpecText(item, entry);
      final relevant = _isFashion &&
          (_fashionGuestCriteria[_subcategory?.trim().toLowerCase()]
              ?.contains(_fashionAttributeKey(entry.key)) ?? false);
      return text.isNotEmpty && (_isPrioritySpec(entry) || relevant || text.length <= 27);
    }).toList();

    {
      final active = compact.where(_isPrioritySpec).toList();
      final rest = compact.where((entry) => !_isPrioritySpec(entry));
      return [...active, ...rest.take(active.length >= 4 ? 0 : 4 - active.length)];
    }
  }

  Widget _buildSpecTag(KatalogItem item, MapEntry<String, dynamic> entry) {
    final isPriority = _isPrioritySpec(entry);
    final text = _prioritySpecText(item, entry);
    final tag = Container(
      constraints: const BoxConstraints(maxWidth: 155),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: isPriority ? (_isEducation ? const Color(0xFFD8C7EB) : _priceSurface) : _soft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        maxLines: isPriority ? 2 : 1,
        overflow: TextOverflow.ellipsis,
        style: _small(
          color: _heading,
          weight: isPriority ? FontWeight.w600 : FontWeight.w500,
        ).copyWith(fontSize: 9.5),
      ),
    );
    return isPriority
        ? Tooltip(message: _compactSpecText(entry), child: tag)
        : tag;
  }

  Widget _buildOption(KatalogItem item) {
    final selected = _selectedIds.contains(item.id);
    final searchMatch = item.id == _searchMatchId;
    final brand = item.brand?.trim() ?? '';
    final compactEntries = _compactSpecificationEntries(item);
    final allEntries = _specificationEntries(item);
    final rawSpec = _additionalDetails(item, allEntries);
    final hasDetails = allEntries.isNotEmpty || rawSpec.isNotEmpty;

    return Container(
      key: ValueKey(item.id),
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected
              ? AppColors.primary88.withValues(alpha: .75)
              : Colors.white,
          width: selected ? 1.6 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .035),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14.8),
        child: Stack(
          children: [
            if (searchMatch)
              const Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 4,
                child: ColoredBox(color: Color(0xFF9580D4)),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(searchMatch ? 13 : 9, 8, 11, 7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (searchMatch) ...[
                    Row(children: [
                      const Icon(Icons.search, size: 14, color: Color(0xFF9580D4)),
                      const SizedBox(width: 5),
                      Text('Search match', style: _small(color: _heading, weight: FontWeight.w600)),
                    ]),
                    const SizedBox(height: 6),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 25,
                        height: 27,
                        child: Checkbox(
                          value: selected,
                          onChanged: (checked) {
                            setState(() {
                              if (checked == true) {
                                _selectedIds.add(item.id);
                              } else {
                                _selectedIds.remove(item.id);
                              }
                            });
                          },
                          activeColor: AppColors.primary88,
                          checkColor: Colors.white,
                          side: const BorderSide(
                            color: AppColors.primary88,
                            width: 1.4,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (brand.isNotEmpty) ...[
                                Text(
                                  brand.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _small(
                                    color: AppColors.primary88,
                                    weight: FontWeight.w600,
                                  ).copyWith(fontSize: 9.5, letterSpacing: .35),
                                ),
                                const SizedBox(height: 1),
                              ],
                              Text(
                                item.namaPilihan,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.sectionInnerTitle.copyWith(
                                  color: _heading,
                                  fontSize: 12.5,
                                  height: 1.18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 108),
                        child: Container(
                          padding: const EdgeInsets.only(top: 3),
                          decoration: (_activePriorities.contains(_priceKey) && _numeric(item, _priceKey) != null ||
                              _isEducation && _activePriorities.contains('exam_fee') && _numeric(item, 'exam_fee') != null)
                              ? BoxDecoration(color: const Color(0xFFD8C7EB), borderRadius: BorderRadius.circular(12))
                              : null,
                          child: Text(
                            _priceText(item),
                            textAlign: TextAlign.right,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: _small(
                              color: _heading,
                              weight: FontWeight.w700,
                            ).copyWith(fontSize: 10.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (compactEntries.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.only(left: 30),
                      child: Wrap(
                        spacing: 5,
                        runSpacing: 5,
                        children: [
                          for (final entry in compactEntries) _buildSpecTag(item, entry),
                        ],
                      ),
                    ),
                  ] else if (hasDetails) ...[
                    const SizedBox(height: 5),
                    Text(
                      'Specifications available',
                      style: _small(color: _muted).copyWith(fontSize: 10),
                    ),
                  ],
                  if (hasDetails) ...[
                    const SizedBox(height: 2),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => _showItemDetails(item),
                        style: TextButton.styleFrom(
                          foregroundColor: _muted,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 3,
                            vertical: 2,
                          ),
                          minimumSize: const Size(0, 25),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'More details',
                              style: _small(color: _muted).copyWith(fontSize: 10),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 15,
                              color: _muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _specIcon(String key) {
    final k = _normalized(key);
    if (k.contains('ram') || k.contains('cpu') || k.contains('core')) {
      return Icons.memory;
    }
    if (k.contains('storage') || k.contains('ssd')) return Icons.storage;
    if (k.contains('battery')) return Icons.battery_charging_full;
    if (k.contains('rating') || k.contains('score')) return Icons.star_outline;
    if (k.contains('screen') || k.contains('display') || k.contains('refresh')) {
      return Icons.monitor;
    }
    if (k.contains('weight')) return Icons.scale;
    if (k.contains('camera')) return Icons.camera_alt_outlined;
    return Icons.info_outline;
  }

  // Fashion-only display policy; never mutate catalogue attributes.
  List<MapEntry<String, dynamic>> _detailSpecificationEntries(KatalogItem item) {
    final entries = _specificationEntries(item);
    if (!_isFashion) return entries;
    String textOf(MapEntry<String, dynamic> entry) =>
        _attributeText(entry.key, entry.value).trim();
    String signature(String value) => value.toLowerCase().trim()
        .replaceAll(RegExp(r'\s+'), ' ');
    entries.removeWhere((entry) => entry.value == null || textOf(entry).isEmpty);
    // Keep descriptive styles, but avoid repeating a garment name as Model.
    // For other Fashion products, retain distinct model identifiers.
    final styles = entries.where((entry) =>
        _fashionAttributeKey(entry.key) == 'style').map((entry) =>
        signature(textOf(entry))).toSet();
    final name = signature(item.namaPilihan);
    final codes = entries.where((entry) => const {
      'product_code', 'product_reference', 'article_number', 'article_no',
    }.contains(_fashionAttributeKey(entry.key))).map((entry) =>
        signature(textOf(entry))).toSet();
    final extracted = <MapEntry<String, dynamic>>[];
    entries.removeWhere((entry) {
      if (_fashionAttributeKey(entry.key) != 'model') return false;
      final value = textOf(entry);
      final normalized = signature(value);
      // Extract only an explicit parenthesized alphanumeric reference.
      final match = RegExp(r'\(([A-Za-z]*[0-9][A-Za-z0-9-]{3,})\)$')
          .firstMatch(value);
      final duplicate = styles.contains(normalized) || name == normalized ||
          name.endsWith(' $normalized');
      if (!duplicate) return false;
      final code = match?.group(1);
      if (code != null && codes.add(signature(code))) {
        extracted.add(MapEntry<String, dynamic>('product_code', code));
      }
      return true;
    });
    entries.addAll(extracted);

    final preferred = _fashionGuestCriteria[_subcategory?.trim().toLowerCase()];
    if (preferred == null) return entries;
    final order = preferred.toList();
    final relevant = entries.where((entry) =>
        preferred.contains(_fashionAttributeKey(entry.key))).toList();
    final other = entries.where((entry) =>
        !preferred.contains(_fashionAttributeKey(entry.key))).toList();
    // Stable grouping in the configured WMTY order, retaining other details.
    return [
      for (final key in order)
        ...relevant.where((entry) => _fashionAttributeKey(entry.key) == key),
      ...other,
    ];
  }

  Future<void> _showItemDetails(KatalogItem item) async {
    final entries = _detailSpecificationEntries(item);
    final rawSpec = _additionalDetails(item, entries);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final height = MediaQuery.of(sheetContext).size.height * .76;
        return Container(
          height: height,
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(24),
            ),
            border: Border.all(color: Colors.white, width: 1.5),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 12, 8),
                  child: Column(
                    children: [
                      Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: _line,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const SizedBox(height: 13),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if ((item.brand ?? '').trim().isNotEmpty)
                                  Text(
                                    item.brand!.trim().toUpperCase(),
                                    style: _small(
                                      color: AppColors.primary88,
                                      weight: FontWeight.w600,
                                    ).copyWith(fontSize: 10),
                                  ),
                                Text(
                                  item.namaPilihan,
                                  style: AppTypography.sectionInnerTitle
                                      .copyWith(
                                    color: _heading,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Close',
                            onPressed: () => Navigator.of(sheetContext).pop(),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: _muted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18, 2, 18, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'KEY SPECIFICATIONS',
                          style: _small(
                            color: _muted,
                            weight: FontWeight.w600,
                          ).copyWith(fontSize: 10, letterSpacing: .5),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _priceSurface,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Price',
                                style: _small(color: _muted),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _priceText(item),
                                style: AppTypography.sectionInnerTitle.copyWith(
                                  color: _heading,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (item.isPriceUnverified) ...[
                                const SizedBox(height: 3),
                                Text(
                                  'Catalogue estimate · not verified',
                                  style: _small(color: _muted).copyWith(
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (entries.isEmpty && rawSpec.isEmpty)
                          Text(
                            'Additional specifications are not available.',
                            style: _small(color: _muted),
                          )
                        else
                          for (final entry in entries)
                            Container(
                              margin: const EdgeInsets.only(bottom: 7),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: _bento,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _specIcon(entry.key),
                                    color: AppColors.primary88,
                                    size: 17,
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      _label(entry.key),
                                      style: _small(color: _muted),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      _attributeText(entry.key, entry.value),
                                      textAlign: TextAlign.right,
                                      style: _small(
                                        color: _heading,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        if (rawSpec.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            'Additional details',
                            style: _small(
                              color: _heading,
                              weight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: _bento,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Text(rawSpec, style: _small()),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCompareBar() {
    final enabled = _selectedIds.length >= 2 && !_openingGate;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: const BoxDecoration(color: _surface,
          border: Border(top: BorderSide(color: _line))),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${_selectedIds.length} selected', style: _small(color: _heading, weight: FontWeight.w600).copyWith(fontSize: 13)),
          Text(_supportsFilters && _selectedIds.any((id) => !_visibleItems.any((item) => item.id == id))
              ? 'Includes hidden selections'
              : _selectedIds.length < 2 ? 'Choose one more' : 'Ready to compare', style: _small().copyWith(fontSize: 11)),
        ])),
        const SizedBox(width: 8),
        FilledButton(onPressed: enabled ? _compare : null,
          style: FilledButton.styleFrom(backgroundColor: _ink, foregroundColor: Colors.white,
            shape: const StadiumBorder(), padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text("Let's Compare", style: _small(color: enabled ? Colors.white : _muted, weight: FontWeight.w600)),
            const SizedBox(width: 5), const Icon(Icons.arrow_outward, size: 15),
          ]),
        ),
      ]),
    );
  }

  Widget _emptyState() => Padding(padding: const EdgeInsets.symmetric(vertical: 50, horizontal: 12),
    child: Column(children: [
      const Icon(Icons.layers_outlined, color: AppColors.primary88, size: 42),
      const SizedBox(height: 12), Text('Discover Your Options', style: _section),
      const SizedBox(height: 6), Text('Choose a subcategory to start exploring.', textAlign: TextAlign.center, style: _small()),
    ]),
  );

  Widget _message(String message, {Future<void> Function()? retry}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24), child: Column(children: [
      Text(message, textAlign: TextAlign.center, style: _small()),
      if (retry != null) TextButton(onPressed: retry, child: const Text('Retry')),
    ]),
  );
}

class _Criterion {
  const _Criterion(this.key, this.label, this.lowerFirst, this.unit);
  final String key;
  final String label;
  final bool lowerFirst;
  final String unit;
}

class _NumericValue {
  const _NumericValue(this.value, this.unit);
  final double value;
  final String unit;
}
