import '../entities/criterion.dart';

/// Hasil klasifikasi arah sebuah kriteria.
class CriterionClassification {
  const CriterionClassification({required this.type, required this.matched});

  final CriterionType type;

  /// True bila nama kriteria cocok dengan kata kunci biaya atau manfaat.
  /// False berarti aplikasi memakai default (higher is better).
  final bool matched;

  bool get isCost => type == CriterionType.cost;

  /// Label sederhana untuk pengguna, tanpa istilah benefit/cost.
  String get directionLabel => isCost ? 'Lower is better' : 'Higher is better';

  /// Label pendek untuk chip.
  String get shortLabel => isCost ? 'Lower' : 'Higher';

  String get explanation => matched
      ? isCost
            ? 'A lower value gives a better score. The app set this automatically.'
            : 'A higher value gives a better score. The app set this automatically.'
      : 'No cost keyword was found. The app uses the default: a higher value gives a better score.';
}

/// Menentukan apakah sebuah kriteria adalah cost atau benefit.
///
/// Pengguna tidak perlu memilih tipe kriteria. Aplikasi membaca nama kriteria
/// dan memakai aturan kata kunci di bawah. Bila tidak ada kata kunci yang
/// cocok, kriteria dianggap benefit (higher is better) dan UI menandainya
/// sebagai default.
class CriterionClassifier {
  CriterionClassifier._();

  /// Frasa diperiksa lebih dulu, dari yang paling panjang. Dengan begitu
  /// "weight capacity" (benefit) tidak salah dibaca sebagai "weight" (cost).
  static const Map<String, CriterionType> _phrases = {
    'battery life': CriterionType.benefit,
    'battery capacity': CriterionType.benefit,
    'daya tahan baterai': CriterionType.benefit,
    'weight capacity': CriterionType.benefit,
    'screen size': CriterionType.benefit,
    'refresh rate': CriterionType.benefit,
    'instructor experience': CriterionType.benefit,
    'curriculum quality': CriterionType.benefit,
    'student satisfaction': CriterionType.benefit,
    'job placement rate': CriterionType.benefit,
    'campus safety': CriterionType.benefit,
    'preparation time': CriterionType.cost,
    'waktu persiapan': CriterionType.cost,
    'response time': CriterionType.cost,
    'charging time': CriterionType.cost,
    'boot time': CriterionType.cost,
    'load time': CriterionType.cost,
    'waiting time': CriterionType.cost,
    'lead time': CriterionType.cost,
    'setup time': CriterionType.cost,
    'processing time': CriterionType.cost,
    'power consumption': CriterionType.cost,
    'konsumsi daya': CriterionType.cost,
    'fuel consumption': CriterionType.cost,
    'error rate': CriterionType.cost,
    'defect rate': CriterionType.cost,
    'maintenance cost': CriterionType.cost,
    'shipping cost': CriterionType.cost,
    'jarak dari rumah': CriterionType.cost,
    'distance from home': CriterionType.cost,
    'learning curve': CriterionType.cost,
  };

  static const Set<String> _costWords = {
    'price',
    'harga',
    'cost',
    'biaya',
    'tuition',
    'fee',
    'tax',
    'pajak',
    'budget',
    'expense',
    'ongkos',
    'tariff',
    'tarif',
    'weight',
    'berat',
    'tdp',
    'consumption',
    'konsumsi',
    'distance',
    'jarak',
    'risk',
    'risiko',
    'maintenance',
    'perawatan',
    'noise',
    'kebisingan',
    'thickness',
    'ketebalan',
    'complexity',
    'kompleksitas',
    'difficulty',
    'kesulitan',
    'age',
    'umur',
    'delay',
    'keterlambatan',
    'emission',
    'emisi',
    'downtime',
    'latency',
    'duration',
    'durasi',
  };

  static const Set<String> _benefitWords = {
    'ram',
    'memory',
    'memori',
    'storage',
    'penyimpanan',
    'battery',
    'baterai',
    'capacity',
    'kapasitas',
    'speed',
    'kecepatan',
    'performance',
    'performa',
    'processor',
    'prosesor',
    'cpu',
    'gpu',
    'vram',
    'cores',
    'threads',
    'clock',
    'camera',
    'kamera',
    'megapixel',
    'display',
    'screen',
    'layar',
    'resolution',
    'resolusi',
    'brightness',
    'kecerahan',
    'contrast',
    'kontras',
    'quality',
    'kualitas',
    'rating',
    'peringkat',
    'score',
    'skor',
    'satisfaction',
    'kepuasan',
    'comfort',
    'kenyamanan',
    'durability',
    'ketahanan',
    'reliability',
    'keandalan',
    'warranty',
    'garansi',
    'coverage',
    'cakupan',
    'safety',
    'keamanan',
    'keselamatan',
    'recognition',
    'pengakuan',
    'placement',
    'penempatan',
    'reputation',
    'reputasi',
    'efficiency',
    'efisiensi',
    'accuracy',
    'akurasi',
    'style',
    'design',
    'desain',
    'warmth',
    'kehangatan',
    'ambiance',
    'ambience',
    'suasana',
    'service',
    'layanan',
    'pelayanan',
    'experience',
    'pengalaman',
    'curriculum',
    'kurikulum',
    'validity',
    'validitas',
    'portability',
    'portabilitas',
    'salary',
    'gaji',
    'nutrition',
    'nutrisi',
    'taste',
    'rasa',
  };

  static CriterionClassification classify(String name) {
    final text = _normalize(name);
    if (text.isEmpty) {
      return const CriterionClassification(
        type: CriterionType.benefit,
        matched: false,
      );
    }

    final phrases = _phrases.entries.toList()
      ..sort((a, b) => b.key.length.compareTo(a.key.length));
    for (final phrase in phrases) {
      if (_contains(text, phrase.key)) {
        return CriterionClassification(type: phrase.value, matched: true);
      }
    }

    if (_hasWord(text, _costWords)) {
      return const CriterionClassification(
        type: CriterionType.cost,
        matched: true,
      );
    }
    if (_hasWord(text, _benefitWords)) {
      return const CriterionClassification(
        type: CriterionType.benefit,
        matched: true,
      );
    }
    return const CriterionClassification(
      type: CriterionType.benefit,
      matched: false,
    );
  }

  static CriterionType typeFor(String name) => classify(name).type;

  static String directionLabel(String name) => classify(name).directionLabel;

  static bool _contains(String text, String phrase) =>
      ' $text '.contains(' $phrase ');

  static bool _hasWord(String text, Set<String> words) {
    for (final word in text.split(' ')) {
      if (words.contains(word)) return true;
      if (word.length > 4 &&
          word.endsWith('s') &&
          words.contains(word.substring(0, word.length - 1))) {
        return true;
      }
    }
    return false;
  }

  static String _normalize(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');
}
