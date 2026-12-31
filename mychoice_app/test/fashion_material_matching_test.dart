import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/decision_engine/domain/services/value_mapping_engine.dart';

double _score(String raw, String preference) {
  return ValueMappingEngine.map(
    dataType: CriterionDataType.categorical,
    criterionName: 'Material',
    attributeKey: 'material',
    rawValue: raw,
    preference: preference,
  )!;
}

void main() {
  // Nilai Material nyata dari katalog Fashion sebelum pembersihan format.
  const realCatalogCompositions = <String>[
    'Cotton 100,0%',
    '100% Cotton',
    'Katun 100%',
    'Katun 95%, Elastana 5%',
    'Katun 95%, Elastan 5%',
    'Poliester 68%, Viskosa 29%, Elastan 3%',
    'Poliester 100%; Poliuretan 100%',
    '95% Polyester, 5% Spandex',
    'Kulit sapi 100%',
    'Lamb leather',
    'Woven leather',
    'Lamb suede',
    'Seng 90%, Kaca 10%',
    'Kuningan 65%, Kaca 30%, Baja 5%',
    'Stainlesssteel 100,0%',
    'Semi Wol',
    'Semi Wol (Madison Top); Semi Wool (Manhattan Pants)',
    'Polyester katun',
    'Polyester Elastane',
    'Triasetat 100%',
    'Airflow Linen',
    'LUMA Cotton™',
  ];

  // Nilai Material nyata katalog Fashion setelah pembersihan di Supabase.
  const currentCatalogMaterials = <String>[
    'Acrylic',
    'Bajautam',
    'Brass',
    'Cotton',
    'Corduroy',
    'Denim',
    'Glass',
    'HEATTECH fabric',
    'Leather',
    'Linen',
    'Nylon',
    'Polyester',
    'Polyester, Cotton',
    'Polyester, Elastane',
    'PVC, Polyester',
    'Rayon',
    'Satin',
    'Semi Wool',
    'Stainless steel',
    'Steel',
    'Suede',
    'Taslan',
    'Textile',
    'Waffle fabric',
    'Zinc',
  ];

  test('real Fashion material variants match the same normalized preference', () {
    const cases = <(String raw, String preference)>[
      ('Cotton 100,0%', '100% Cotton'),
      ('100% Cotton', 'Cotton 100,0%'),
      ('Katun 100%', '100% Cotton'),
      ('Katun 95%, Elastana 5%', '95% Cotton, 5% Elastane'),
      ('Katun 95%, Elastan 5%', 'Cotton, Elastane'),
      ('Poliester 68%, Viskosa 29%, Elastan 3%',
          'Polyester, Viscose, Elastane'),
      ('Poliester 100%; Poliuretan 100%', 'Polyester, Polyurethane'),
      ('95% Polyester, 5% Spandex', 'Polyester, Elastane'),
      ('Kulit sapi 100%', 'Leather'),
      ('Lamb leather', 'Leather'),
      ('Woven leather', 'Leather'),
      ('Lamb suede', 'Suede'),
      ('Seng 90%, Kaca 10%', 'Zinc, Glass'),
      ('Kuningan 65%, Kaca 30%, Baja 5%', 'Brass, Glass, Steel'),
      ('Stainlesssteel 100,0%', 'Stainless steel'),
      ('Semi Wol', 'Semi Wool'),
      ('Semi Wol (Madison Top); Semi Wool (Manhattan Pants)', 'Semi Wool'),
      ('Polyester katun', 'Cotton, Polyester'),
      ('Polyester Elastane', 'Elastane, Polyester'),
      ('Triasetat 100%', 'Triacetate'),
      ('Airflow Linen', 'Linen'),
      ('LUMA Cotton™', 'Cotton'),
    ];

    for (final material in realCatalogCompositions) {
      expect(_score(material, material), 5, reason: material);
    }
    for (final entry in cases) {
      expect(
        _score(entry.$1, entry.$2),
        5,
        reason: '${entry.$1} should match ${entry.$2}',
      );
    }
  });

  test('real Fashion catalog materials still reject a different material', () {
    expect(_score('Lamb leather', 'Cotton'), 1);
    expect(_score('Cotton 100,0%', 'Polyester'), 1);
    expect(_score('Seng 90%, Kaca 10%', 'Brass'), 1);
    expect(_score('Poliester 100%; Poliuretan 100%', 'Cotton'), 1);
    expect(_score('Semi Wol', 'Cotton'), 1);
    expect(_score('Lamb suede', 'Leather'), 1);
  });

  test('current cleaned Fashion catalog values match normalized preferences', () {
    for (final material in currentCatalogMaterials) {
      expect(_score(material, material), 5, reason: material);
    }
    const cases = <(String raw, String preference)>[
      ('Cotton', '100% Katun'),
      ('Polyester, Cotton', 'Cotton'),
      ('Polyester, Elastane', 'Spandex'),
      ('Leather', 'Kulit'),
      ('Semi Wool', 'Wol'),
      ('Stainless steel', 'Stainlesssteel 100,0%'),
      ('PVC, Polyester', 'Polyester'),
      ('Bajautam', 'Bajautam'),
    ];
    for (final entry in cases) {
      expect(
        _score(entry.$1, entry.$2),
        5,
        reason: '${entry.$1} should match ${entry.$2}',
      );
    }
  });
}
