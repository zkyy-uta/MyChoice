/// Indonesian rendering of the stored SAW explanation templates.
///
/// Templates in `decision_explanation_templates` are written in English with
/// placeholders such as `{{summary}}`, `{{head_to_head}}`, `{{top}}` and
/// `{{key_insight}}`. The placeholders are filled with [DecisionNarrative]
/// values that already follow the app language. This class changes only the
/// static sentence around the placeholders. Unknown templates are returned as
/// they are (English), so custom templates never break.
class DecisionExplanationLocalizer {
  const DecisionExplanationLocalizer._();

  static const Map<String, String> _subjects = {
    'laptop': 'laptop',
    'smartphone': 'smartphone',
    'tablet': 'tablet',
    'monitor': 'monitor',
    'gaming pc': 'PC gaming',
    'processor': 'prosesor',
    'graphics card': 'kartu grafis',
    'course': 'kursus',
    'certification': 'sertifikasi',
    'bootcamp': 'bootcamp',
    'university': 'universitas',
    'training program': 'program pelatihan',
    'dress': 'gaun',
    'shoes': 'sepatu',
    'accessories': 'aksesori',
    'bags': 'tas',
    'jewelry': 'perhiasan',
    'outerwear': 'pakaian luar',
  };

  // Longest phrases checked first.
  static const List<List<String>> _criteria = [
    ['job placement rate', 'tingkat penempatan kerja'],
    ['student satisfaction', 'kepuasan mahasiswa'],
    ['instructor experience', 'pengalaman pengajar'],
    ['industry recognition', 'pengakuan industri'],
    ['curriculum quality', 'kualitas kurikulum'],
    ['preparation time', 'waktu persiapan'],
    ['campus safety', 'keamanan kampus'],
    ['job placement', 'penempatan kerja'],
    ['water resistance', 'ketahanan air'],
    ['processor class', 'kelas prosesor'],
    ['battery life', 'daya tahan baterai'],
    ['graphics card', 'kartu grafis'],
    ['screen size', 'ukuran layar'],
    ['refresh rate', 'kecepatan refresh'],
    ['panel type', 'jenis panel'],
    ['compute units', 'unit komputasi'],
    ['boost clock', 'boost clock'],
    ['base clock', 'base clock'],
    ['cpu score', 'skor CPU'],
    ['power draw', 'daya'],
    ['price', 'harga'],
    ['memory', 'memori'],
    ['storage', 'penyimpanan'],
    ['battery', 'baterai'],
    ['camera', 'kamera'],
    ['display', 'layar'],
    ['resolution', 'resolusi'],
    ['cores', 'inti'],
    ['threads', 'thread'],
    ['rating', 'rating'],
    ['duration', 'durasi'],
    ['validity', 'masa berlaku'],
    ['style', 'gaya'],
    ['material', 'bahan'],
    ['comfort', 'kenyamanan'],
    ['durability', 'daya tahan'],
    ['capacity', 'kapasitas'],
    ['weight', 'berat'],
    ['warmth', 'kehangatan'],
  ];

  static final RegExp _equalTemplate = RegExp(
    r'^(\{\{summary\}\} \{\{head_to_head\}\} )With equal priorities, (.+) '
    r'count the same for (?:a |an )?(.+?), and \{\{top\}\} has the best '
    r'overall balance across those criteria\.( \{\{key_insight\}\})?$',
  );

  static final RegExp _defaultTemplate = RegExp(
    r'^(\{\{summary\}\} \{\{head_to_head\}\} )For (?:a |an )?(.+?), the '
    r'weighted balance between (.+?) decides the result, and \{\{top\}\} '
    r'keeps the best balance of those points\.( \{\{key_insight\}\})?$',
  );

  /// Returns the Indonesian version of [template], or null when the template
  /// is not one of the known stored shapes.
  static String? translate(String template) {
    final equal = _equalTemplate.firstMatch(template.trim());
    if (equal != null) {
      return '${equal.group(1)}Dengan prioritas sama, '
          '${_translateList(equal.group(2)!)} sama-sama dihitung untuk '
          '${_translateSubject(equal.group(3)!)}, dan {{top}} memiliki '
          'keseimbangan keseluruhan terbaik di antara kriteria tersebut.'
          '${equal.group(4) ?? ''}';
    }
    final normal = _defaultTemplate.firstMatch(template.trim());
    if (normal != null) {
      return '${normal.group(1)}Untuk ${_translateSubject(normal.group(2)!)}, '
          'keseimbangan bobot antara ${_translateList(normal.group(3)!)} '
          'menentukan hasilnya, dan {{top}} mempertahankan keseimbangan '
          'terbaik dari poin-poin tersebut.${normal.group(4) ?? ''}';
    }
    return null;
  }

  static String _translateSubject(String subject) =>
      _subjects[subject.trim().toLowerCase()] ?? subject;

  static String _translateList(String list) {
    final parts = list
        .split(RegExp(r',\s*|\s+and\s+'))
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .map(_translateCriterion)
        .toList();
    if (parts.isEmpty) return list;
    if (parts.length == 1) return parts.first;
    return '${parts.sublist(0, parts.length - 1).join(', ')}, dan ${parts.last}';
  }

  static String _translateCriterion(String phrase) {
    final key = phrase.trim().toLowerCase();
    for (final entry in _criteria) {
      if (entry[0] == key) return entry[1];
    }
    return phrase;
  }
}
