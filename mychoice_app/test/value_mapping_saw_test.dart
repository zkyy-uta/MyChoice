import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/criteria_selection/domain/services/criterion_data_type_classifier.dart';
import 'package:mychoice_app/features/decision_engine/data/datasources/saw_calculator.dart';
import 'package:mychoice_app/features/decision_engine/domain/services/saw_input_builder.dart';
import 'package:mychoice_app/features/decision_engine/domain/services/value_mapping_engine.dart';

/// Skenario dari dokumen requirement: Education -> Training Program.
/// Harga 60%, Metode pembelajaran 40%.
const _trainingSpecs = {
  'Program A': {
    'Price': '1000000',
    'Learning Method': 'Online self-paced',
  },
  'Program B': {
    'Price': '1500000',
    'Learning Method': 'Online live / online class',
  },
  'Program C': {
    'Price': '1200000',
    'Learning Method': 'Computer-based exam',
  },
};

const _criteria = ['Price', 'Learning Method'];
const _priorities = {'Price': 60.0, 'Learning Method': 40.0};

List<String> _rankingNames(String preference) {
  final input = SawInputBuilder.build(
    optionNames: const ['Program A', 'Program B', 'Program C'],
    specsByOption: _trainingSpecs,
    catalogPrices: const {},
    selectedCriteria: _criteria,
    priorities: _priorities,
    preferences: {'Learning Method': preference},
  );
  expect(input, isNotNull);
  final result = SAWCalculator.calculate(
    matrix: input!.matrix,
    criteriaMap: input.criteriaMap,
    weights: input.weights,
  );
  return result.ranking.map((r) => r.alternative.name).toList();
}

void main() {
  group('CriterionDataTypeClassifier', () {
    test('classifies the four data types from the criterion name', () {
      expect(
        CriterionDataTypeClassifier.typeFor('Price'),
        CriterionDataType.numeric,
      );
      expect(
        CriterionDataTypeClassifier.typeFor('Learning Method'),
        CriterionDataType.categorical,
      );
      expect(
        CriterionDataTypeClassifier.typeFor('Material'),
        CriterionDataType.categorical,
      );
      expect(
        CriterionDataTypeClassifier.typeFor('Comfort'),
        CriterionDataType.rating,
      );
      expect(
        CriterionDataTypeClassifier.typeFor('Certificate'),
        CriterionDataType.boolean,
      );
      expect(
        CriterionDataTypeClassifier.typeFor('Sertifikat'),
        CriterionDataType.boolean,
      );
    });

    test('attribute key wins when the label is less clear', () {
      expect(
        CriterionDataTypeClassifier.typeFor(
          'Format program',
          attributeKey: 'format',
        ),
        CriterionDataType.categorical,
      );
      expect(
        CriterionDataTypeClassifier.typeFor('Masa aktif', attributeKey: 'isa'),
        CriterionDataType.boolean,
      );
    });

    test('Fashion criteria are categorical with preference', () {
      for (final key in [
        'material',
        'fit',
        'color',
        'colors',
        'size',
        'type',
      ]) {
        expect(
          CriterionDataTypeClassifier.typeFor('Kriteria', attributeKey: key),
          CriterionDataType.categorical,
          reason: key,
        );
        expect(
          CriterionDataTypeClassifier.supportsPreference(
            'Kriteria',
            attributeKey: key,
          ),
          isTrue,
          reason: key,
        );
      }
      // Gender tetap filter, bukan kriteria preferensi SAW.
      expect(
        CriterionDataTypeClassifier.supportsPreference(
          'Gender',
          attributeKey: 'gender',
        ),
        isFalse,
      );
    });

    test('Education text criteria are categorical with preference', () {
      for (final key in [
        'format',
        'type',
        'level',
        'location',
        'materials',
        'curriculum',
        'study_program',
        'field',
        'cluster',
        'accreditation',
      ]) {
        expect(
          CriterionDataTypeClassifier.typeFor('Kriteria', attributeKey: key),
          CriterionDataType.categorical,
          reason: key,
        );
        expect(
          CriterionDataTypeClassifier.supportsPreference(
            'Kriteria',
            attributeKey: key,
          ),
          isTrue,
          reason: key,
        );
      }
    });
  });

  group('ValueMappingEngine', () {
    test('certificate text from the catalog maps to boolean scores', () {
      for (final value in ['Yes', 'VerifiedCert', 'VerifiedCert, Specialization']) {
        expect(
          ValueMappingEngine.map(
            dataType: CriterionDataType.boolean,
            criterionName: 'Certificate',
            rawValue: value,
          ),
          1,
          reason: value,
        );
      }
      expect(
        ValueMappingEngine.map(
          dataType: CriterionDataType.boolean,
          criterionName: 'Certificate',
          rawValue: 'No',
        ),
        0,
      );
    });

    test('boolean Certificate criterion is included in SAW without weights', () {
      final input = SawInputBuilder.build(
        optionNames: const ['Course A', 'Course B'],
        specsByOption: const {
          'Course A': {'Price': '100000', 'Certificate': 'VerifiedCert'},
          'Course B': {'Price': '200000', 'Certificate': 'No'},
        },
        catalogPrices: const {},
        selectedCriteria: const ['Price', 'Certificate'],
        priorities: const {'Price': 50, 'Certificate': 50},
      );
      expect(input, isNotNull);
      final ids = input!.criteriaMap.values.map((c) => c.id).toList();
      expect(ids, contains('certificate'));
    });

    test('Self-paced preference maps Self-paced to 5 and the rest to 1', () {
      expect(
        ValueMappingEngine.map(
          dataType: CriterionDataType.categorical,
          criterionName: 'Learning Method',
          rawValue: 'Online self-paced',
          preference: 'Self-paced',
        ),
        5,
      );
      expect(
        ValueMappingEngine.map(
          dataType: CriterionDataType.categorical,
          criterionName: 'Learning Method',
          rawValue: 'Online live / online class',
          preference: 'Self-paced',
        ),
        1,
      );
      expect(
        ValueMappingEngine.map(
          dataType: CriterionDataType.categorical,
          criterionName: 'Learning Method',
          rawValue: 'Computer-based exam',
          preference: 'Self-paced',
        ),
        1,
      );
      // Online umum tidak diterka sebagai Self-paced atau Live online.
      expect(
        ValueMappingEngine.map(
          dataType: CriterionDataType.categorical,
          criterionName: 'Learning Method',
          rawValue: 'Online',
          preference: 'Self-paced',
        ),
        1,
      );
    });

    test('learning method follows the real catalog format values', () {
      expect(
        ValueMappingEngine.learningMethodOf('Online live / online class'),
        'Live online',
      );
      expect(
        ValueMappingEngine.learningMethodOf('Online – self-paced'),
        'Self-paced',
      );
      expect(
        ValueMappingEngine.learningMethodOf('Computer-based exam'),
        'Computer-based exam',
      );
      expect(ValueMappingEngine.learningMethodOf('Online'), 'Online');
      expect(
        ValueMappingEngine.learningMethodOf('Online/Program sesuai level'),
        'Online',
      );
      expect(
        ValueMappingEngine.learningMethodOf('Jakarta, Offline classroom'),
        'On-campus',
      );
      expect(
        ValueMappingEngine.learningMethodOf('Online + On-campus'),
        'Hybrid',
      );
      expect(
        ValueMappingEngine.learningMethodOf('Paket tanpa Tutorial Tatap Muka'),
        'Online',
      );
      expect(ValueMappingEngine.map(
        dataType: CriterionDataType.categorical,
        criterionName: 'Learning Method',
        rawValue: 'Computer-based exam',
        preference: 'Computer-based exam',
      ), 5);
      expect(ValueMappingEngine.map(
        dataType: CriterionDataType.categorical,
        criterionName: 'Learning Method',
        rawValue: 'Online live / online class',
        preference: 'Live online',
      ), 5);
    });

    test('categorical needs a preference, otherwise it is not mapped', () {
      expect(
        ValueMappingEngine.map(
          dataType: CriterionDataType.categorical,
          criterionName: 'Learning Method',
          rawValue: 'Online',
        ),
        isNull,
      );
    });

    test('Color and Size split multi-values and match the exact choice', () {
      final colors = ValueMappingEngine.preferenceChoices(
        criterionName: 'Color',
        attributeKey: 'colors',
        rawValues: const ['Black; White', 'Black; Blue', 'black; white'],
      );
      expect(colors, ['Black', 'Blue', 'White']);
      expect(
        ValueMappingEngine.map(
          dataType: CriterionDataType.categorical,
          criterionName: 'Color',
          attributeKey: 'colors',
          rawValue: 'Black; White',
          preference: 'White',
        ),
        5,
      );
      expect(
        ValueMappingEngine.map(
          dataType: CriterionDataType.categorical,
          criterionName: 'Color',
          attributeKey: 'colors',
          rawValue: 'Black; Blue',
          preference: 'White',
        ),
        1,
      );
      // XL/XXL tidak boleh dianggap cocok dengan ukuran L.
      expect(
        ValueMappingEngine.map(
          dataType: CriterionDataType.categorical,
          criterionName: 'Size',
          attributeKey: 'size',
          rawValue: 'XL; XXL',
          preference: 'L',
        ),
        1,
      );
      expect(
        ValueMappingEngine.map(
          dataType: CriterionDataType.categorical,
          criterionName: 'Size',
          attributeKey: 'size',
          rawValue: 'XS; S; M; L',
          preference: 'L',
        ),
        5,
      );
    });

    test('Size ranges and pairs split into single size choices', () {
      final sizes = ValueMappingEngine.preferenceChoices(
        criterionName: 'Size',
        attributeKey: 'size',
        rawValues: const [
          'S–XL',
          'S–XXL',
          '40–43',
          'M/L',
          'XS/S',
          '4-5; 6-7',
          '7.5-8.5; 9-10',
          'XS–3XL',
          'XS–S; S–M; M–L',
        ],
      );
      expect(
        sizes,
        containsAll([
          'XS',
          'S',
          'M',
          'L',
          'XL',
          'XXL',
          '3XL',
          '4',
          '5',
          '6',
          '7',
          '7.5',
          '8',
          '8.5',
          '9',
          '10',
          '40',
          '41',
          '42',
          '43',
        ]),
      );
      expect(sizes, isNot(contains('S–XL')));
      expect(sizes, isNot(contains('S–XXL')));
      expect(sizes, isNot(contains('40–43')));
      expect(sizes, isNot(contains('M/L')));
      expect(sizes, isNot(contains('XS/S')));
      expect(sizes, isNot(contains('4-5')));
    });

    test('single size preference matches ranges and pairs correctly', () {
      double score(String raw, String preference) =>
          ValueMappingEngine.map(
            dataType: CriterionDataType.categorical,
            criterionName: 'Size',
            attributeKey: 'size',
            rawValue: raw,
            preference: preference,
          )!;

      expect(score('S–XL', 'L'), 5);
      expect(score('S–XL', 'XXL'), 1);
      expect(score('S–XXL', 'XXL'), 5);
      expect(score('XS–3XL', 'XXL'), 5);
      expect(score('40–43', '42'), 5);
      expect(score('40–43', '44'), 1);
      expect(score('M/L', 'L'), 5);
      expect(score('XS/S', 'XS'), 5);
      expect(score('XS–S; S–M; M–L', 'M'), 5);
      expect(score('4-5; 6-7', '5'), 5);
      expect(score('7.5-8.5', '8'), 5);
      expect(score('S; M; L', 'L'), 5);
      expect(score('XL; XXL', 'L'), 1);
      expect(score('US 6; US 7.5', '6'), 5);
      expect(score('30; 32 inch', '32'), 5);
      expect(score('M; L; XL; 2XL', 'XXL'), 5);
    });

    test('Fit choices ignore letter case', () {
      final fits = ValueMappingEngine.preferenceChoices(
        criterionName: 'Fit',
        attributeKey: 'fit',
        rawValues: const ['Regular fit', 'Regular Fit', 'Slim Fit'],
      );
      expect(fits, ['Regular Fit', 'Slim Fit']);
      expect(
        ValueMappingEngine.map(
          dataType: CriterionDataType.categorical,
          criterionName: 'Fit',
          attributeKey: 'fit',
          rawValue: 'Regular fit',
          preference: 'Regular Fit',
        ),
        5,
      );
    });

    test('material matches the preference text', () {
      expect(
        ValueMappingEngine.map(
          dataType: CriterionDataType.categorical,
          criterionName: 'Material',
          rawValue: 'Genuine Leather',
          preference: 'Genuine Leather',
        ),
        5,
      );
      expect(
        ValueMappingEngine.map(
          dataType: CriterionDataType.categorical,
          criterionName: 'Material',
          rawValue: 'Canvas',
          preference: 'Genuine Leather',
        ),
        1,
      );
    });

    test('boolean and rating values map to numbers', () {
      expect(
        ValueMappingEngine.map(
          dataType: CriterionDataType.boolean,
          criterionName: 'Certificate',
          rawValue: 'Yes',
        ),
        1,
      );
      expect(
        ValueMappingEngine.map(
          dataType: CriterionDataType.boolean,
          criterionName: 'Certificate',
          rawValue: 'Not available',
        ),
        0,
      );
      expect(
        ValueMappingEngine.map(
          dataType: CriterionDataType.boolean,
          criterionName: 'Certificate',
          rawValue: 'Included',
        ),
        1,
      );
      expect(
        ValueMappingEngine.map(
          dataType: CriterionDataType.rating,
          criterionName: 'Comfort',
          rawValue: '4.5',
        ),
        4.5,
      );
      expect(
        ValueMappingEngine.map(
          dataType: CriterionDataType.rating,
          criterionName: 'Comfort',
          rawValue: 'no data',
        ),
        isNull,
      );
    });
  });

  group('SAW with value mapping', () {
    test('Self-paced preference gives A first with mapped method scores', () {
      final input = SawInputBuilder.build(
        optionNames: const ['Program A', 'Program B', 'Program C'],
        specsByOption: _trainingSpecs,
        catalogPrices: const {},
        selectedCriteria: _criteria,
        priorities: _priorities,
        preferences: const {'Learning Method': 'Self-paced'},
      );

      expect(input, isNotNull);
      expect(input!.excludedCriteria, isEmpty);
      // Mapping Self-paced: A=5, B=1, C=1. Selalu Benefit.
      expect(input.matrix.values['alt_0']!['learning_method'], 5);
      expect(input.matrix.values['alt_1']!['learning_method'], 1);
      expect(input.matrix.values['alt_2']!['learning_method'], 1);
      expect(input.criteriaMap['learning_method']!.type, CriterionType.benefit);
      expect(input.criteriaMap['learning_method']!.dataType,
          CriterionDataType.categorical);

      final result = SAWCalculator.calculate(
        matrix: input.matrix,
        criteriaMap: input.criteriaMap,
        weights: input.weights,
      );
      final scores = {
        for (final ranked in result.ranking)
          ranked.alternative.name: ranked.compositeScore,
      };
      expect(scores['Program A'], closeTo(100.00, 0.01));
      expect(scores['Program C'], closeTo(57.98, 0.01));
      expect(scores['Program B'], closeTo(48.02, 0.01));
      expect(
        _rankingNames('Self-paced'),
        ['Program A', 'Program C', 'Program B'],
      );
    });

    test('changing the preference recalculates and changes the ranking', () {
      // Live online: method mapping A=1, B=5, C=1.
      expect(
        _rankingNames('Live online'),
        ['Program B', 'Program A', 'Program C'],
      );
      // Computer-based exam: method mapping A=1, B=1, C=5.
      expect(
        _rankingNames('Computer-based exam'),
        ['Program C', 'Program A', 'Program B'],
      );
    });

    test('Computer-based exam preference gives Program C score 5 for method', () {
      final input = SawInputBuilder.build(
        optionNames: const ['Program A', 'Program B', 'Program C'],
        specsByOption: _trainingSpecs,
        catalogPrices: const {},
        selectedCriteria: _criteria,
        priorities: _priorities,
        preferences: const {'Learning Method': 'Computer-based exam'},
      );

      expect(input, isNotNull);
      expect(input!.matrix.values['alt_0']!['learning_method'], 1);
      expect(input.matrix.values['alt_1']!['learning_method'], 1);
      expect(input.matrix.values['alt_2']!['learning_method'], 5);
      expect(input.criteriaMap['learning_method']!.type, CriterionType.benefit);

      final result = SAWCalculator.calculate(
        matrix: input.matrix,
        criteriaMap: input.criteriaMap,
        weights: input.weights,
      );
      final scores = {
        for (final ranked in result.ranking)
          ranked.alternative.name: ranked.compositeScore,
      };
      expect(scores['Program C'], closeTo(89.98, 0.01));
      expect(scores['Program A'], closeTo(68.00, 0.01));
      expect(scores['Program B'], closeTo(48.02, 0.01));
    });

    test('a price-only decision ignores learning method completely', () {
      final input = SawInputBuilder.build(
        optionNames: const ['Program A', 'Program B', 'Program C'],
        specsByOption: _trainingSpecs,
        catalogPrices: const {},
        selectedCriteria: const ['Price'],
        priorities: const {'Price': 100},
        preferences: const {'Learning Method': 'Live online'},
      );

      expect(input, isNotNull);
      expect(input!.matrix.criteria.map((c) => c.id), ['price']);
      expect(input.criteriaMap['learning_method'], isNull);
      final result = SAWCalculator.calculate(
        matrix: input.matrix,
        criteriaMap: input.criteriaMap,
        weights: input.weights,
      );
      expect(
        result.ranking.map((r) => r.alternative.name),
        ['Program A', 'Program C', 'Program B'],
      );
    });

    test('learning method with one method only is left out of SAW', () {
      final input = SawInputBuilder.build(
        optionNames: const ['Program A', 'Program B'],
        specsByOption: const {
          'Program A': {
            'Price': '1000000',
            'Learning Method': 'Online self-paced',
          },
          'Program B': {
            'Price': '1500000',
            'Learning Method': 'Online – self-paced',
          },
        },
        catalogPrices: const {},
        selectedCriteria: _criteria,
        priorities: _priorities,
        preferences: const {'Learning Method': 'Self-paced'},
      );

      expect(input, isNotNull);
      expect(input!.excludedCriteria, ['Learning Method']);
      expect(input.matrix.criteria.map((c) => c.id), ['price']);
      expect(input.weights['price'], 100);
    });

    test('a categorical criterion without preference is not scored', () {
      final input = SawInputBuilder.build(
        optionNames: const ['Program A', 'Program B', 'Program C'],
        specsByOption: _trainingSpecs,
        catalogPrices: const {},
        selectedCriteria: _criteria,
        priorities: _priorities,
      );

      expect(input, isNotNull);
      expect(input!.excludedCriteria, ['Learning Method']);
      expect(input.matrix.criteria.map((c) => c.id), ['price']);
      expect(input.weights['price'], 100);
    });

    test('Fashion Size and Fit preferences change the SAW ranking', () {
      final input = SawInputBuilder.build(
        optionNames: const ['Outfit A', 'Outfit B', 'Outfit C'],
        specsByOption: const {
          'Outfit A': {
            'Price': '200000',
            'Fit': 'Regular Fit',
            'Color': 'Black; White',
          },
          'Outfit B': {
            'Price': '150000',
            'Fit': 'Regular fit',
            'Color': 'Black; Blue',
          },
          'Outfit C': {
            'Price': '100000',
            'Fit': 'Slim Fit',
            'Color': 'White',
          },
        },
        catalogPrices: const {},
        selectedCriteria: const ['Price', 'Fit', 'Color'],
        priorities: const {'Price': 60, 'Fit': 20, 'Color': 20},
        preferences: const {'Fit': 'Regular Fit', 'Color': 'White'},
      );

      expect(input, isNotNull);
      expect(input!.excludedCriteria, isEmpty);
      // Fit cocok untuk A dan B, Color cocok untuk A dan C.
      expect(input.matrix.values['alt_0']!['fit'], 5);
      expect(input.matrix.values['alt_1']!['fit'], 5);
      expect(input.matrix.values['alt_2']!['fit'], 1);
      expect(input.matrix.values['alt_0']!['color'], 5);
      expect(input.matrix.values['alt_1']!['color'], 1);
      expect(input.matrix.values['alt_2']!['color'], 5);
      expect(input.criteriaMap['fit']!.type, CriterionType.benefit);
      expect(input.criteriaMap['color']!.type, CriterionType.benefit);
    });

    test('Material with one missing value stays in SAW as non-match', () {
      final input = SawInputBuilder.build(
        optionNames: const ['Outfit A', 'Outfit B', 'Outfit C'],
        specsByOption: const {
          'Outfit A': {'Price': '200000', 'Material': 'Cotton'},
          'Outfit B': {'Price': '150000', 'Material': 'Polyester'},
          'Outfit C': {'Price': '100000'},
        },
        catalogPrices: const {},
        selectedCriteria: const ['Price', 'Material'],
        priorities: const {'Price': 60, 'Material': 40},
        preferences: const {'Material': 'Cotton'},
      );

      expect(input, isNotNull);
      expect(input!.excludedCriteria, isNot(contains('Material')));
      expect(input.matrix.values['alt_0']!['material'], 5);
      expect(input.matrix.values['alt_1']!['material'], 1);
      expect(input.matrix.values['alt_2']!['material'], 1);
      expect(input.criteriaMap['material'], isNotNull);
    });

    test('Size preference L matches option with S–XL range in SAW', () {
      final input = SawInputBuilder.build(
        optionNames: const ['Outfit A', 'Outfit B', 'Outfit C'],
        specsByOption: const {
          'Outfit A': {'Price': '200000', 'Size': 'S–XL'},
          'Outfit B': {'Price': '150000', 'Size': 'S; M; L'},
          'Outfit C': {'Price': '100000', 'Size': 'XL; XXL'},
        },
        catalogPrices: const {},
        selectedCriteria: const ['Price', 'Size'],
        priorities: const {'Price': 60, 'Size': 40},
        preferences: const {'Size': 'L'},
      );

      expect(input, isNotNull);
      expect(input!.excludedCriteria, isEmpty);
      expect(input.matrix.values['alt_0']!['size'], 5);
      expect(input.matrix.values['alt_1']!['size'], 5);
      expect(input.matrix.values['alt_2']!['size'], 1);
    });

    test('Fashion criterion with one value only is left out of SAW', () {
      final input = SawInputBuilder.build(
        optionNames: const ['Outfit A', 'Outfit B'],
        specsByOption: const {
          'Outfit A': {'Price': '200000', 'Color': 'Black'},
          'Outfit B': {'Price': '150000', 'Color': 'black'},
        },
        catalogPrices: const {},
        selectedCriteria: const ['Price', 'Color'],
        priorities: const {'Price': 60, 'Color': 40},
        preferences: const {'Color': 'Black'},
      );

      expect(input, isNotNull);
      expect(input!.excludedCriteria, ['Color']);
      expect(input.matrix.criteria.map((c) => c.id), ['price']);
      expect(input.weights['price'], 100);
    });

    test('boolean criterion becomes 1/0 benefit', () {
      final input = SawInputBuilder.build(
        optionNames: const ['Course A', 'Course B'],
        specsByOption: const {
          'Course A': {'Price': '500000', 'Certificate': 'Yes'},
          'Course B': {'Price': '400000', 'Certificate': 'No'},
        },
        catalogPrices: const {},
        selectedCriteria: const ['Price', 'Certificate'],
        priorities: const {'Price': 50, 'Certificate': 50},
      );

      expect(input, isNotNull);
      expect(input!.excludedCriteria, isEmpty);
      expect(input.matrix.values['alt_0']!['certificate'], 1);
      expect(input.matrix.values['alt_1']!['certificate'], 0);
      final result = SAWCalculator.calculate(
        matrix: input.matrix,
        criteriaMap: input.criteriaMap,
        weights: input.weights,
      );
      expect(result.ranking.first.alternative.name, 'Course A');
    });
  });
}
