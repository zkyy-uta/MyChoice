import 'package:mychoice_app/features/alternative_management/domain/entities/alternative.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/criteria_selection/domain/services/criterion_classifier.dart';
import 'package:mychoice_app/features/criteria_selection/domain/services/criterion_data_type_classifier.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/decision_engine/domain/services/criterion_analysis_policy.dart';
import 'package:mychoice_app/features/decision_engine/domain/services/value_mapping_engine.dart';

/// Input SAW yang sudah divalidasi: hanya kriteria yang punya nilai angka
/// untuk SEMUA alternatif. Bobot sudah dinormalisasi ke total 100.
class SawInput {
  const SawInput({
    required this.matrix,
    required this.criteriaMap,
    required this.weights,
    required this.excludedCriteria,
  });

  final DecisionMatrix matrix;
  final Map<String, Criterion> criteriaMap;

  /// criterion id → bobot 0-100; totalnya 100.
  final Map<String, double> weights;

  /// Kriteria yang tidak bisa dihitung karena datanya tidak berupa angka.
  final List<String> excludedCriteria;
}

/// Membangun matriks SAW dari spesifikasi katalog yang dipilih pengguna.
///
/// Aturan:
/// - Nilai diambil dari spesifikasi/atribut opsi (harga boleh dari katalog).
/// - Kriteria tanpa nilai angka untuk semua opsi TIDAK dihitung; bobotnya
///   dibagi ulang secara proporsional. Tidak ada angka yang dikarang.
class SawInputBuilder {
  SawInputBuilder._();

  /// Kriteria yang isinya teks murni dan tidak bisa diubah menjadi angka tanpa
  /// mengarang. Nilainya selalu dianggap tidak tersedia.
  ///
  /// Daftar ini sengaja pendek. Kriteria seperti Style, Material, Comfort,
  /// Campus Safety, Student Satisfaction, Job Placement Rate, Instructor
  /// Experience, dan Curriculum Quality di katalog Education/Fashion berisi
  /// angka skala 1-5 atau persen, jadi harus ikut dihitung. Bila isinya benar
  /// benar teks, [_parseValue] mengembalikan null dan kriteria itu tetap
  /// dikeluarkan dari perhitungan.
  static const _textOnlyCriteria = {'processor', 'prosesor', 'gpu', 'panel'};

  static SawInput? build({
    required List<String> optionNames,
    required Map<String, Map<String, String>> specsByOption,
    required Map<String, double> catalogPrices,
    required List<String> selectedCriteria,
    required Map<String, double> priorities,
    Map<String, CriterionType>? criterionTypes,
    Map<String, String>? preferences,
    Map<String, String>? attributeKeys,
    Map<String, CriterionDataType>? criterionDataTypes,
  }) {
    if (optionNames.length < 2 || selectedCriteria.isEmpty) return null;

    final alternatives = <Alternative>[];
    for (var i = 0; i < optionNames.length; i++) {
      alternatives.add(
        Alternative(
          id: 'alt_$i',
          name: optionNames[i],
          source: 'catalog',
          specs: specsByOption[optionNames[i]],
        ),
      );
    }

    final criteriaMap = <String, Criterion>{};
    final criteriaOrder = <String>[];
    final excluded = <String>[];
    final values = <String, Map<String, double>>{
      for (final alt in alternatives) alt.id: <String, double>{},
    };
    final includedNames = <String>[];

    for (final criterionName in selectedCriteria) {
      final id = criterionId(criterionName);
      if (id.isEmpty) continue;

      final attributeKey = attributeKeys?[criterionName];
      final dataType =
          criterionDataTypes?[criterionName] ??
          CriterionDataTypeClassifier.typeFor(
            criterionName,
            attributeKey: attributeKey,
          );
      final preference = preferences?[criterionName]?.trim();
      final hasPreference = preference != null && preference.isNotEmpty;

      // Kriteria categorical hanya bermakna bila skor yang dihasilkan berbeda
      // untuk setidaknya dua opsi. Dengan preferensi, opsi tanpa nilai dianggap
      // tidak cocok (skor 1), jadi kriteria tetap dihitung bila sebagian opsi
      // punya nilai dan sebagian belum. Tanpa preferensi, nilai mentah harus
      // punya minimal dua pilihan berbeda.
      if (dataType == CriterionDataType.categorical) {
        final rawValues = [
          for (final option in optionNames)
            _findSpec(specsByOption[option], criterionName),
        ];
        final hasVariation = hasPreference
            ? {
                for (final raw in rawValues)
                  ValueMappingEngine.categoricalPreferenceScore(
                    criterionName: criterionName,
                    attributeKey: attributeKey,
                    rawValue: raw,
                    preference: preference,
                  ),
              }.length >
              1
            : ValueMappingEngine.hasDistinctCategoricalValues(
                criterionName: criterionName,
                attributeKey: attributeKey,
                rawValues: rawValues,
              );
        if (!hasVariation) {
          excluded.add(criterionName);
          continue;
        }
      }

      // Label deskriptif (Level, Type, Material, ...) tidak punya arah
      // lebih baik/lebih buruk. Pengecualian: kriteria categorical yang sudah
      // punya preferensi pengguna, karena yang dinilai adalah kecocokan
      // terhadap preferensi itu (selalu Benefit).
      final categoricalWithPreference =
          dataType == CriterionDataType.categorical && hasPreference;
      final mappedByType =
          categoricalWithPreference || dataType == CriterionDataType.boolean;
      if (!mappedByType &&
          !CriterionAnalysisPolicy.canAnalyze(name: criterionName)) {
        excluded.add(criterionName);
        continue;
      }

      Map<String, double>? parsed;
      if (dataType == CriterionDataType.categorical ||
          dataType == CriterionDataType.boolean) {
        parsed = _parseMappedValues(
          criterion: criterionName,
          dataType: dataType,
          attributeKey: attributeKey,
          optionNames: optionNames,
          specsByOption: specsByOption,
          preference: preference,
        );
      } else {
        parsed = parseCriterionValues(
          criterion: criterionName,
          optionNames: optionNames,
          specsByOption: specsByOption,
          catalogPrices: catalogPrices,
        );
      }
      if (parsed == null || parsed.isEmpty) {
        excluded.add(criterionName);
        continue;
      }

      var type =
          criterionTypes?[criterionName] ??
          CriterionClassifier.typeFor(criterionName);
      // Skor hasil mapping adalah skor kecocokan: makin tinggi makin baik.
      if (dataType == CriterionDataType.categorical ||
          dataType == CriterionDataType.boolean) {
        type = CriterionType.benefit;
      }
      criteriaMap[id] = Criterion(
        id: id,
        name: criterionName,
        type: type,
        source: 'suggested',
        dataType: dataType,
      );
      criteriaOrder.add(id);
      includedNames.add(criterionName);
      for (var i = 0; i < optionNames.length; i++) {
        values[alternatives[i].id]![id] = parsed[optionNames[i]]!;
      }
    }

    if (criteriaOrder.isEmpty) return null;

    final weights = _normalizeWeights(
      includedNames: includedNames,
      criteriaMap: criteriaMap,
      priorities: priorities,
    );
    if (weights.isEmpty) return null;

    return SawInput(
      matrix: DecisionMatrix(
        alternatives: alternatives,
        criteria: [for (final id in criteriaOrder) criteriaMap[id]!],
        values: values,
      ),
      criteriaMap: criteriaMap,
      weights: weights,
      excludedCriteria: excluded,
    );
  }

  /// Nilai angka [criterion] untuk setiap opsi, atau `null` bila satu opsi pun
  /// tidak punya angka. Dipakai juga oleh layar Create Decision untuk
  /// menyembunyikan kriteria yang tidak akan masuk hitungan SAW.
  static Map<String, double>? parseCriterionValues({
    required String criterion,
    required List<String> optionNames,
    required Map<String, Map<String, String>> specsByOption,
    required Map<String, double> catalogPrices,
  }) {
    final parsed = <String, double>{};
    for (final option in optionNames) {
      final value = parseCriterionValue(
        criterion: criterion,
        specs: specsByOption[option],
        catalogPrice: catalogPrices[option],
      );
      if (value == null) return null;
      parsed[option] = value;
    }
    return parsed.isEmpty ? null : parsed;
  }

  /// Nilai angka [criterion] untuk satu opsi, atau `null` bila teksnya tidak
  /// mengandung angka yang bisa dipakai.
  static double? parseCriterionValue({
    required String criterion,
    Map<String, String>? specs,
    double? catalogPrice,
  }) {
    final raw = _findSpec(specs, criterion);
    final value = _parseValue(criterion, raw);
    final normalizedName = criterion.trim().toLowerCase();
    final isPrice = normalizedName == 'price' || normalizedName == 'harga';
    // Harga 0 (program gratis) adalah nilai yang sah, bukan data kosong.
    if (value != null && (value > 0 || (isPrice && value == 0))) return value;
    if (isPrice) {
      final price = catalogPrice;
      if (price != null && price >= 0) return price;
    }
    return null;
  }

  /// Nilai mapping untuk kriteria categorical/boolean. Null bila satu opsi
  /// pun tidak bisa dipetakan (misal tanpa preferensi atau teks kosong).
  static Map<String, double>? _parseMappedValues({
    required String criterion,
    required CriterionDataType dataType,
    String? attributeKey,
    required List<String> optionNames,
    required Map<String, Map<String, String>> specsByOption,
    String? preference,
  }) {
    final parsed = <String, double>{};
    for (final option in optionNames) {
      final raw = _findSpec(specsByOption[option], criterion);
      var value = ValueMappingEngine.map(
        dataType: dataType,
        criterionName: criterion,
        attributeKey: attributeKey,
        rawValue: raw,
        preference: preference,
      );
      if (value == null) {
        if (dataType == CriterionDataType.categorical &&
            (preference?.trim().isNotEmpty ?? false)) {
          value = ValueMappingEngine.nonMatchScore;
        } else {
          return null;
        }
      }
      parsed[option] = value;
    }
    return parsed.isEmpty ? null : parsed;
  }

  /// Tipe data kriteria dari nama dan atribut katalognya.
  static CriterionDataType dataTypeFor(
    String name, {
    String? attributeKey,
  }) => CriterionDataTypeClassifier.typeFor(
    name,
    attributeKey: attributeKey,
  );

  /// True bila kriteria membutuhkan preferensi pengguna agar bisa dihitung.
  static bool requiresPreference(String name, {String? attributeKey}) =>
      dataTypeFor(name, attributeKey: attributeKey) ==
      CriterionDataType.categorical;

  static bool isCostCriterion(String name) =>
      CriterionClassifier.typeFor(name) == CriterionType.cost;

  static Map<String, double> _normalizeWeights({
    required List<String> includedNames,
    required Map<String, Criterion> criteriaMap,
    required Map<String, double> priorities,
  }) {
    final raw = <String, double>{};
    var total = 0.0;
    for (final name in includedNames) {
      final id = criterionId(name);
      final value = (priorities[name] ?? 0).clamp(0, 100).toDouble();
      raw[id] = value;
      total += value;
    }

    // Bila semua bobot nol (mis. kriteria baru), bagi rata supaya hasil tetap
    // bisa dihitung dan pengguna bisa mengubahnya di What-If.
    if (total <= 0) {
      final each = 100 / includedNames.length;
      return {for (final name in includedNames) criterionId(name): each};
    }

    final normalized = <String, double>{};
    for (final entry in raw.entries) {
      normalized[entry.key] = entry.value / total * 100;
    }

    // Rapikan pembulatan agar jumlahnya tepat 100 untuk validasi backend.
    final ids = normalized.keys.toList();
    if (ids.length > 1) {
      final last = ids.last;
      final others = ids
          .take(ids.length - 1)
          .fold(0.0, (sum, id) => sum + normalized[id]!);
      normalized[last] = 100 - others;
    }
    return normalized;
  }

  /// ID stabil untuk nama kriteria, mis. "Battery Life" → `battery_life`.
  static String criterionId(String name) => name
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');

  static String? _findSpec(Map<String, String>? specs, String criterion) {
    if (specs == null || specs.isEmpty) return null;
    final wanted = _key(criterion);
    for (final entry in specs.entries) {
      if (_key(entry.key) == wanted) return entry.value;
    }
    return null;
  }

  static String _key(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  /// Mengubah teks spesifikasi menjadi angka. Mengembalikan null bila teks
  /// tidak mengandung angka yang bisa dipakai.
  static double? _parseValue(String criterion, String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final name = criterion.trim().toLowerCase();
    if (_textOnlyCriteria.contains(name)) return null;

    final text = raw.toLowerCase().replaceAll('"', ' ');

    if (name == 'price' || name == 'harga') {
      // "Rp 20.784.000" → 20784000
      final match =
          RegExp(r'rp\s*([\d.,]+)').firstMatch(text) ??
          RegExp(r'([\d][\d.,]*)').firstMatch(text);
      if (match == null) return null;
      final digits = match.group(1)!.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.isEmpty) return null;
      return double.tryParse(digits);
    }

    // Nilai uang pada kriteria selain Price, mis. "Exam fee: Rp 2.640.000"
    // atau "Tuition fee: $35,000". Titik dan koma di sini adalah pemisah
    // ribuan, bukan desimal, jadi semua angka digabung.
    // Rentang seperti "Rp 0 - 10.000.000/semester" dihitung dengan batas
    // atasnya, supaya biaya tertinggi tetap terlihat saat dibandingkan.
    final hasMoney = RegExp(
      r'(?:rp|idr|usd|sgd|myr|eur|us\$|\$)\s*[\d]',
      caseSensitive: false,
    ).hasMatch(text);
    if (hasMoney) {
      // "Rp 15,000,000 - 22,000,000/semester": angka kedua tidak memakai
      // awalan Rp, jadi semua angka di teks dibaca dan yang terbesar dipakai
      // sebagai batas atas biaya.
      double? highestAmount;
      for (final match in RegExp(r'\d[\d.,]*').allMatches(text)) {
        final digits = match.group(0)!.replaceAll(RegExp(r'[^0-9]'), '');
        final amount = double.tryParse(digits);
        if (amount == null || amount <= 0) continue;
        if (highestAmount == null || amount > highestAmount) {
          highestAmount = amount;
        }
      }
      if (highestAmount != null) return highestAmount;
    }

    // Masa berlaku sertifikat: "Lifetime" lebih lama dari masa berlaku
    // berapa pun; tahun diubah ke bulan supaya satuannya sama.
    if (name.contains('validity') || name.contains('valid')) {
      if (text.contains('lifetime') ||
          text.contains('unlimited') ||
          text.contains('no expiry') ||
          text.contains('seumur')) {
        return 9999;
      }
      final years = RegExp(
        r'(\d+(?:[.,]\d+)?)\s*(?:year|yr|tahun)',
      ).firstMatch(text);
      if (years != null) {
        return double.parse(years.group(1)!.replaceAll(',', '.')) * 12;
      }
      final months = RegExp(
        r'(\d+(?:[.,]\d+)?)\s*(?:month|bulan|mo\b)',
      ).firstMatch(text);
      if (months != null) {
        return double.parse(months.group(1)!.replaceAll(',', '.'));
      }
      return null;
    }

    if (name == 'resolution' || text.contains(RegExp(r'\d+\s*[x×]\s*\d+'))) {
      final match = RegExp(r'(\d{3,4})\s*[x×]\s*(\d{3,4})').firstMatch(text);
      if (match != null) {
        return (double.parse(match.group(1)!) * double.parse(match.group(2)!));
      }
    }

    final match = RegExp(r'(\d+(?:[.,]\d+)?)').firstMatch(text);
    if (match == null) return null;
    var value = double.parse(match.group(1)!.replaceAll(',', '.'));
    if (value <= 0) return null;

    if (name == 'storage' || name == 'penyimpanan') {
      if (text.contains('tb')) return value * 1024;
      if (text.contains('mb')) return value / 1024;
      return value;
    }
    if (name == 'weight' || name == 'berat') {
      if (RegExp(r'\d\s*g(?:ram)?\b').hasMatch(text) && !text.contains('kg')) {
        return value / 1000;
      }
      return value;
    }
    if (name == 'battery' || name == 'baterai') {
      // Wh lebih stabil daripada durasi jam; mAh tetap dipakai bila ada.
      return value;
    }
    final isDuration =
        name.contains('duration') || name.contains('durasi');
    if (isDuration &&
        (text.contains('hour') || text.contains('jam')) &&
        !text.contains('min')) {
      // "2 hours exam" → 120 menit, sama dengan "120 minutes exam".
      return value * 60;
    }
    return value;
  }
}
