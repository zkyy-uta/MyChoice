import 'package:mychoice_app/features/alternative_management/domain/entities/alternative.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/criteria_selection/domain/services/criterion_classifier.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';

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

  /// Kriteria yang isinya teks dan tidak bisa diubah menjadi angka tanpa
  /// mengarang. Nilainya selalu dianggap tidak tersedia.
  static const _textOnlyCriteria = {
    'processor',
    'prosesor',
    'gpu',
    'panel',
    'material',
    'style',
    'comfort',
    'comfort ride',
    'instructor experience',
    'curriculum quality',
    'industry recognition',
    'job placement',
    'job placement rate',
    'campus safety',
    'student satisfaction',
    'validity',
  };

  static SawInput? build({
    required List<String> optionNames,
    required Map<String, Map<String, String>> specsByOption,
    required Map<String, double> catalogPrices,
    required List<String> selectedCriteria,
    required Map<String, double> priorities,
    Map<String, CriterionType>? criterionTypes,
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

      final parsed = <String, double>{};
      var complete = true;
      for (final option in optionNames) {
        final raw = _findSpec(specsByOption[option], criterionName);
        double? value = _parseValue(criterionName, raw);
        final normalizedName = criterionName.trim().toLowerCase();
        if (value == null &&
            (normalizedName == 'price' || normalizedName == 'harga')) {
          value = catalogPrices[option];
        }
        if (value == null || value <= 0) {
          complete = false;
          break;
        }
        parsed[option] = value;
      }

      if (!complete || parsed.isEmpty) {
        excluded.add(criterionName);
        continue;
      }

      final type =
          criterionTypes?[criterionName] ??
          CriterionClassifier.typeFor(criterionName);
      criteriaMap[id] = Criterion(
        id: id,
        name: criterionName,
        type: type,
        source: 'suggested',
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
    return value;
  }
}
