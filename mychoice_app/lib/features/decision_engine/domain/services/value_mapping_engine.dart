import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/criteria_selection/domain/services/criterion_data_type_classifier.dart';

/// Mengubah nilai mentah non-numerik menjadi angka yang bisa diproses SAW.
///
/// Aturan sesuai dokumen requirement:
/// - rating: angka skala 1-5.
/// - boolean: Ya/Available -> 1, Tidak/Not available -> 0.
/// - categorical: nilai yang cocok dengan preferensi pengguna -> 5, nilai lain
///   -> 1. Skor kecocokan selalu Benefit (makin cocok makin baik).
///
/// Tanpa preferensi, nilai categorical tidak bisa dipetakan (mengembalikan
/// null). Kriteria itu lalu dikeluarkan dari hitungan, bukan diberi 0.
class ValueMappingEngine {
  ValueMappingEngine._();

  /// Skor kecocokan untuk nilai categorical yang sesuai preferensi.
  static const double matchScore = 5;

  /// Skor kecocokan untuk nilai categorical yang tidak sesuai preferensi.
  static const double nonMatchScore = 1;

  /// Peta nilai mentah ke angka. Mengembalikan null bila nilai tidak bisa
  /// dipetakan (data kosong, teks rating bukan angka, atau tanpa preferensi).
  static double? map({
    required CriterionDataType dataType,
    required String criterionName,
    String? attributeKey,
    required String? rawValue,
    String? preference,
  }) {
    switch (dataType) {
      case CriterionDataType.numeric:
        return null; // numeric ditangani parser angka SawInputBuilder.
      case CriterionDataType.rating:
        return _parseRating(rawValue);
      case CriterionDataType.boolean:
        return _parseBoolean(rawValue);
      case CriterionDataType.categorical:
        return _mapCategorical(
          criterionName: criterionName,
          attributeKey: attributeKey,
          rawValue: rawValue,
          preference: preference,
        );
    }
  }

  /// Skor kecocokan categorical. 5 bila cocok, 1 bila tidak. Null bila data
  /// kosong atau preferensi belum dipilih.
  static double? _mapCategorical({
    required String criterionName,
    String? attributeKey,
    required String? rawValue,
    String? preference,
  }) {
    final raw = rawValue?.trim() ?? '';
    final pref = preference?.trim() ?? '';
    if (raw.isEmpty || _isBlank(raw) || pref.isEmpty) return null;

    // Ukuran punya format rentang dan pasangan (S–XL, M/L, 40–43). Cocokkan
    // setelah keduanya dipecah menjadi ukuran tunggal.
    if (_isSizeCriterion(criterionName, attributeKey)) {
      final rawSizes = _valueParts(criterionName, attributeKey, raw);
      final prefSizes = _valueParts(criterionName, attributeKey, pref);
      final matches = rawSizes.any(
        (value) => prefSizes.any(
          (choice) => _sizeKey(value) == _sizeKey(choice),
        ),
      );
      return matches ? matchScore : nonMatchScore;
    }

    // Material berbentuk komposisi dengan persen dan campuran bahasa. Cocokkan
    // bahan setelah angka dan sinonim dinormalkan.
    if (_isMaterialCriterion(criterionName, attributeKey)) {
      final rawTerms = _materialTerms(raw);
      final prefTerms = _materialTerms(pref);
      if (rawTerms.isEmpty || prefTerms.isEmpty) return nonMatchScore;
      final matches = prefTerms.every(rawTerms.contains);
      return matches ? matchScore : nonMatchScore;
    }

    if (CriterionDataTypeClassifier.isLearningMethod(
      criterionName,
      attributeKey: attributeKey,
    )) {
      final rawMethod = learningMethodOf(raw);
      final prefMethod = learningMethodOf(pref);
      if (rawMethod != null && prefMethod != null) {
        return rawMethod == prefMethod ? matchScore : nonMatchScore;
      }
    }

    if (_matchesChoice(raw, pref)) return matchScore;
    return nonMatchScore;
  }

  /// Skor kecocokan untuk kriteria categorical yang sudah punya preferensi.
  /// Nilai yang kosong atau tidak tercatat mendapat skor non-match (1), bukan
  /// 0 atau nilai karangan. Dengan begitu kriteria tetap bisa dipakai walau
  /// sebagian opsi belum punya atribut.
  static double categoricalPreferenceScore({
    required String criterionName,
    String? attributeKey,
    required String? rawValue,
    required String preference,
  }) {
    return map(
          dataType: CriterionDataType.categorical,
          criterionName: criterionName,
          attributeKey: attributeKey,
          rawValue: rawValue,
          preference: preference,
        ) ??
        nonMatchScore;
  }

  /// True bila teks mentah memuat pilihan preferensi sebagai potongan kata.
  /// Contoh: ``Black; White`` cocok dengan ``White``, tetapi ``XL; XXL`` tidak
  /// cocok dengan ukuran ``L``.
  static bool _matchesChoice(String raw, String preference) {
    final a = _tokens(raw);
    final b = _tokens(preference);
    if (a.isEmpty || b.isEmpty || b.length > a.length) return false;
    for (var start = 0; start <= a.length - b.length; start++) {
      var same = true;
      for (var i = 0; i < b.length; i++) {
        if (a[start + i] != b[i]) {
          same = false;
          break;
        }
      }
      if (same) return true;
    }
    return false;
  }

  static List<String> _tokens(String value) => _normalizeText(
    value,
  ).split(' ').where((token) => token.isNotEmpty).toList();

  /// Mengubah teks format menjadi mode yang sesuai data katalog:
  /// Self-paced, Live online, Computer-based exam, atau mode netral
  /// (Online, On-campus, Hybrid) yang tidak ditawarkan sebagai preferensi.
  /// Null bila tidak ada petunjuk yang dikenali.
  static String? learningMethodOf(String? raw) {
    final text = (raw ?? '').toLowerCase();
    if (text.trim().isEmpty) return null;

    final hasComputerExam =
        text.contains('computer-based') ||
        text.contains('computer based') ||
        text.contains('computerbased');
    if (hasComputerExam) return 'Computer-based exam';

    // "Paket tanpa Tutorial Tatap Muka" berarti tanpa tatap muka, jadi bukan
    // kelas offline.
    final withoutFaceToFace =
        text.contains('tanpa tutorial tatap muka') ||
        text.contains('tanpa tatap muka') ||
        text.contains('without face-to-face') ||
        text.contains('no face-to-face') ||
        text.contains('no face to face');

    final hasSelfPaced =
        text.contains('self-paced') ||
        text.contains('self paced') ||
        text.contains('selfpaced') ||
        text.contains('e-learning') ||
        text.contains('elearning') ||
        text.contains('daring');
    final hasLiveOnline =
        text.contains('live online') ||
        text.contains('online live') ||
        text.contains('live class') ||
        text.contains('online class') ||
        text.contains('live / online') ||
        text.contains('webinar') ||
        text.contains('zoom');
    final hasOnline =
        text.contains('online') ||
        text.contains('remote') ||
        hasSelfPaced ||
        hasLiveOnline;
    final hasOffline =
        text.contains('offline') ||
        text.contains('on-campus') ||
        text.contains('oncampus') ||
        text.contains('on campus') ||
        text.contains('in-person') ||
        text.contains('in person') ||
        text.contains('onsite') ||
        text.contains('on-site') ||
        text.contains('classroom') ||
        text.contains('tatap muka') ||
        text.contains('luring');

    if (withoutFaceToFace) return 'Online';
    if (hasOnline && hasOffline) return 'Hybrid';
    if (hasOffline) return 'On-campus';
    if (hasSelfPaced && hasLiveOnline) return 'Hybrid';
    if (hasSelfPaced) return 'Self-paced';
    if (hasLiveOnline) return 'Live online';
    if (hasOnline) return 'Online';
    return null;
  }

  /// Kumpulan metode pembelajaran yang dikenali dari nilai mentah.
  static Set<String> learningMethodsOf(Iterable<String?> rawValues) {
    final methods = <String>{};
    for (final raw in rawValues) {
      final method = learningMethodOf(raw);
      if (method != null) methods.add(method);
    }
    return methods;
  }

  /// True bila nilai mentah memuat minimal dua metode berbeda.
  static bool hasDistinctLearningMethods(Iterable<String?> rawValues) =>
      learningMethodsOf(rawValues).length >= 2;

  /// True bila kriteria berisi daftar variasi seperti warna (``Black; White``)
  /// atau ukuran (``S; M; L``). Nilainya dipecah menjadi pilihan terpisah.
  static bool usesMultipleValues(String criterionName, String? attributeKey) {
    final key = _normalizeKey(attributeKey);
    final name = _normalizeKey(criterionName);
    const keys = {
      'color',
      'colors',
      'colour',
      'warna',
      'size',
      'sizes',
      'ukuran',
      'dimensions',
    };
    return keys.contains(key) || keys.contains(name);
  }

  /// Pilihan preferensi yang benar-benar ada pada nilai mentah. Variasi warna
  /// dan ukuran dipecah dengan pemisah titik koma. Nilai yang hanya berbeda
  /// huruf besar/kecil digabung menjadi satu pilihan.
  static List<String> preferenceChoices({
    required String criterionName,
    String? attributeKey,
    required Iterable<String?> rawValues,
  }) {
    final byKey = <String, String>{};
    for (final raw in rawValues) {
      for (final part in _valueParts(criterionName, attributeKey, raw)) {
        final text = part.trim();
        if (text.isEmpty || _isBlank(text)) continue;
        final key = _normalizeText(text);
        if (key.isEmpty) continue;
        final existing = byKey[key];
        if (existing == null || text.compareTo(existing) < 0) {
          byKey[key] = text;
        }
      }
    }
    final values = byKey.values.toList()..sort(_compareChoices);
    return values;
  }

  /// True bila nilai mentah punya minimal dua pilihan berbeda. Untuk kriteria
  /// metode pembelajaran, mode netral tetap dihitung sebagai metode berbeda.
  static bool hasDistinctCategoricalValues({
    required String criterionName,
    String? attributeKey,
    required Iterable<String?> rawValues,
  }) {
    if (CriterionDataTypeClassifier.isLearningMethod(
      criterionName,
      attributeKey: attributeKey,
    )) {
      return learningMethodsOf(rawValues).length >= 2;
    }
    final seen = <String>{};
    for (final raw in rawValues) {
      for (final part in _valueParts(criterionName, attributeKey, raw)) {
        final text = part.trim();
        if (text.isEmpty || _isBlank(text)) continue;
        final key = _normalizeText(text);
        if (key.isNotEmpty) seen.add(key);
      }
    }
    return seen.length >= 2;
  }

  static Iterable<String> _valueParts(
    String criterionName,
    String? attributeKey,
    String? raw,
  ) {
    if (raw == null) return const [];
    final base = usesMultipleValues(criterionName, attributeKey)
        ? raw.split(';')
        : [raw];
    if (!_isSizeCriterion(criterionName, attributeKey)) return base;
    return base.expand(_expandSizePart);
  }

  static bool _isMaterialCriterion(String criterionName, String? attributeKey) {
    final key = _normalizeKey(attributeKey);
    final name = _normalizeKey(criterionName);
    const keys = {'material', 'materials', 'bahan'};
    return keys.contains(key) || keys.contains(name);
  }

  /// Sinonim bahan dari data katalog Fashion (Indonesia/Inggris). Nilai boleh
  /// berisi spasi; setiap kata akan dijadikan term terpisah.
  static const _materialAliases = <String, String>{
    'katun': 'cotton',
    'kapas': 'cotton',
    'poliester': 'polyester',
    'poliamida': 'polyamide',
    'nilon': 'nylon',
    'poliuretan': 'polyurethane',
    'polyuretan': 'polyurethane',
    'polietilena': 'polyethylene',
    'polietilen': 'polyethylene',
    'viskosa': 'viscose',
    'wol': 'wool',
    'akrilik': 'acrylic',
    'elastan': 'elastane',
    'elastana': 'elastane',
    'spandex': 'elastane',
    'elastomultiester': 'elastomultiester',
    'triasetat': 'triacetate',
    'asetat': 'acetate',
    'sutra': 'silk',
    'kulit': 'leather',
    'karet': 'rubber',
    'kain': 'textile',
    'tekstil': 'textile',
    'seng': 'zinc',
    'baja': 'steel',
    'kuningan': 'brass',
    'kaca': 'glass',
    'perak': 'silver',
    'emas': 'gold',
    'stainlesssteel': 'stainless steel',
    'polimetilmetakrilat': 'polymethyl methacrylate',
    'metakrilat': 'methacrylate',
  };

  /// Term bahan dari teks komposisi. Angka/persen diabaikan, istilah
  /// diterjemahkan ke bentuk kanonis, lalu dikembalikan sebagai himpunan agar
  /// urutan komposisi tidak memengaruhi kecocokan.
  static Set<String> _materialTerms(String value) {
    final terms = <String>{};
    for (final token in _tokens(value)) {
      if (RegExp(r'^\d+(?:\s+\d+)?$').hasMatch(token)) continue;
      if (RegExp(r'^\d+[a-z]*$').hasMatch(token) &&
          token.startsWith(RegExp(r'\d'))) {
        // Mis. "20s" atau "100" tetap bukan nama bahan.
        if (RegExp(r'^\d+s$').hasMatch(token)) continue;
      }
      final alias = _materialAliases[token] ?? token;
      for (final part in alias.split(' ')) {
        if (part.isNotEmpty) terms.add(part);
      }
    }
    return terms;
  }

  /// True untuk kriteria Size (bukan dimensions milik Bags).
  static bool _isSizeCriterion(String criterionName, String? attributeKey) {
    final key = _normalizeKey(attributeKey);
    final name = _normalizeKey(criterionName);
    const keys = {'size', 'sizes', 'ukuran'};
    return keys.contains(key) || keys.contains(name);
  }

  static const _letterSizes = [
    'XXS',
    'XS',
    'S',
    'M',
    'L',
    'XL',
    'XXL',
    '3XL',
    '4XL',
    '5XL',
    '6XL',
  ];

  static int? _letterSizeIndex(String value) {
    final upper = value.trim().toUpperCase();
    final normalized = upper == '2XL' ? 'XXL' : upper;
    final index = _letterSizes.indexOf(normalized);
    return index < 0 ? null : index;
  }

  /// Memecah satu bagian ukuran menjadi ukuran tunggal. Mendukung:
  /// - rentang huruf: S–XL, XS–3XL, S–XXL
  /// - rentang angka: 40–43, 4-5, 7.5-8.5
  /// - pasangan garis miring: M/L, XS/S
  static Iterable<String> _expandSizePart(String rawPart) {
    final text = rawPart.trim();
    if (text.isEmpty) return const [];
    if (text.contains('/')) {
      final pieces = text
          .split('/')
          .map((piece) => piece.trim())
          .where((piece) => piece.isNotEmpty);
      if (pieces.length > 1) {
        return pieces.expand(_expandSizePart);
      }
    }
    final range = RegExp(r'^(.+?)\s*[–—-]\s*(.+)$').firstMatch(text);
    if (range != null) {
      final start = range.group(1)!.trim();
      final end = range.group(2)!.trim();
      final expanded =
          _expandLetterSizeRange(start, end) ??
          _expandNumericSizeRange(start, end);
      if (expanded != null) return expanded;
    }
    return [text];
  }

  static List<String>? _expandLetterSizeRange(String start, String end) {
    final startIndex = _letterSizeIndex(start);
    final endIndex = _letterSizeIndex(end);
    if (startIndex == null || endIndex == null || startIndex > endIndex) {
      return null;
    }
    return _letterSizes.sublist(startIndex, endIndex + 1);
  }

  static List<String>? _expandNumericSizeRange(String start, String end) {
    final startValue = double.tryParse(start.replaceAll(',', '.'));
    final endValue = double.tryParse(end.replaceAll(',', '.'));
    if (startValue == null || endValue == null || startValue > endValue) {
      return null;
    }
    final hasDecimal =
        start.contains('.') ||
        start.contains(',') ||
        end.contains('.') ||
        end.contains(',');
    final step = hasDecimal ? 0.5 : 1.0;
    final span = (endValue - startValue) / step;
    final count = span.round();
    if (count <= 0 || (span - count).abs() > 0.001 || count > 60) {
      return null;
    }
    bool isWhole(double value) => (value - value.roundToDouble()).abs() < 0.001;
    return [
      for (var i = 0; i <= count; i++)
        isWhole(startValue + step * i)
            ? (startValue + step * i).round().toString()
            : (startValue + step * i).toStringAsFixed(1),
    ];
  }

  /// Kunci pembanding ukuran: abaikan awalan US/EU/UK, satuan inch/in/cm,
  /// dan samakan 2XL dengan XXL.
  static String _sizeKey(String value) {
    var compact = _normalizeText(value).replaceAll(' ', '');
    if (compact.isEmpty) return compact;
    compact = compact.replaceFirst(RegExp(r'^(?:us|eu|uk)(?=\d)'), '');
    compact = compact.replaceFirst(RegExp(r'(?<=\d)(?:inch|in|cm)$'), '');
    if (compact == '2xl' || compact == 'xxl') return 'xxl';
    return compact;
  }

  static int _compareChoices(String a, String b) {
    final ai = int.tryParse(a);
    final bi = int.tryParse(b);
    if (ai != null && bi != null) return ai.compareTo(bi);
    return a.toLowerCase().compareTo(b.toLowerCase());
  }

  static String _normalizeKey(String? value) => (value ?? '')
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');

  static double? _parseRating(String? rawValue) {
    final raw = rawValue?.trim() ?? '';
    if (raw.isEmpty || _isBlank(raw)) return null;
    final match = RegExp(r'(\d+(?:[.,]\d+)?)').firstMatch(raw);
    if (match == null) return null;
    final value = double.tryParse(match.group(1)!.replaceAll(',', '.'));
    if (value == null || value <= 0 || value > 5) return null;
    return value;
  }

  static double? _parseBoolean(String? rawValue) {
    final raw = rawValue?.trim().toLowerCase() ?? '';
    if (raw.isEmpty || _isBlank(raw)) return null;
    const yes = [
      'yes',
      'ya',
      'true',
      'ada',
      'tersedia',
      'available',
      'included',
      'termasuk',
      'certified',
      'sertifikat',
      'verifiedcert',
      'verified cert',
      'verifiedcert, specialization',
      'verifiedcert, specialisation',
      'micromasters credential',
    ];
    const no = [
      'no',
      'tidak',
      'false',
      'tidak ada',
      'not available',
      'unavailable',
      'none',
      'not included',
      'tidak termasuk',
      'tidak tersedia',
    ];
    if (no.contains(raw)) return 0;
    if (yes.contains(raw)) return 1;
    if (raw.startsWith('not ') || raw.startsWith('no ') || raw == 'n/a') {
      return 0;
    }
    for (final word in yes) {
      if (raw.contains(word)) return 1;
    }
    // Nilai sertifikat Coursera/edX yang umum: "VerifiedCert, Specialization".
    if (raw.contains('verifiedcert') || raw.contains('verified cert')) {
      return 1;
    }
    return null;
  }

  static bool _isBlank(String value) {
    final lower = value.toLowerCase();
    return lower == 'n/a' || lower == 'null' || lower == '-' || lower == '—';
  }

  static String _normalizeText(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');
}
