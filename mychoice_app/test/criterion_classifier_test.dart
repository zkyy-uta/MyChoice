import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/criteria_selection/domain/services/criterion_classifier.dart';
import 'package:mychoice_app/features/decision_engine/data/services/decision_explanation_service.dart';
import 'package:mychoice_app/features/decision_engine/domain/services/saw_input_builder.dart';

void main() {
  group('CriterionClassifier', () {
    test('known criteria get cost or benefit from the name', () {
      expect(CriterionClassifier.typeFor('Price'), CriterionType.cost);
      expect(CriterionClassifier.typeFor('Weight'), CriterionType.cost);
      expect(CriterionClassifier.typeFor('TDP'), CriterionType.cost);
      expect(CriterionClassifier.typeFor('Battery'), CriterionType.benefit);
      expect(
        CriterionClassifier.typeFor('Battery Life'),
        CriterionType.benefit,
      );
      expect(CriterionClassifier.typeFor('RAM'), CriterionType.benefit);
      expect(
        CriterionClassifier.typeFor('Distance from Home'),
        CriterionType.cost,
      );
      expect(CriterionClassifier.typeFor('Tuition Cost'), CriterionType.cost);
    });

    test('compound names use the more specific phrase', () {
      expect(
        CriterionClassifier.typeFor('Weight Capacity'),
        CriterionType.benefit,
      );
      expect(CriterionClassifier.typeFor('Response Time'), CriterionType.cost);
    });

    test('custom criteria do not need a user choice', () {
      final fee = CriterionClassifier.classify('Monthly Fee');
      expect(fee.type, CriterionType.cost);
      expect(fee.matched, isTrue);
      expect(fee.directionLabel, 'Lower is better');

      final warranty = CriterionClassifier.classify('Warranty');
      expect(warranty.type, CriterionType.benefit);
      expect(warranty.matched, isTrue);
    });

    test('unknown custom criterion uses a visible default', () {
      final unknown = CriterionClassifier.classify('Zorblax Ratinga');
      expect(unknown.type, CriterionType.benefit);
      expect(unknown.matched, isFalse);
      expect(unknown.explanation, contains('default'));
    });

    test('Indonesian names are classified too', () {
      expect(CriterionClassifier.typeFor('Harga'), CriterionType.cost);
      expect(CriterionClassifier.typeFor('Berat'), CriterionType.cost);
      expect(CriterionClassifier.typeFor('Kualitas'), CriterionType.benefit);
      expect(
        CriterionClassifier.typeFor('Daya Tahan Baterai'),
        CriterionType.benefit,
      );
    });
  });

  group('SawInputBuilder', () {
    test('uses the automatic type for every included criterion', () {
      final input = SawInputBuilder.build(
        optionNames: const ['Option 1', 'Option 2'],
        specsByOption: const {
          'Option 1': {
            'Price': 'Rp 10.000.000',
            'RAM': '16GB',
            'Storage': '512GB',
            'Battery': '60Wh',
            'Weight': '1.4 kg',
            'Processor': 'Intel Core i5',
          },
          'Option 2': {
            'Price': 'Rp 12.000.000',
            'RAM': '8GB',
            'Storage': '256GB',
            'Battery': '50Wh',
            'Weight': '1.2 kg',
            'Processor': 'AMD Ryzen 5',
          },
        },
        catalogPrices: const {},
        selectedCriteria: const [
          'Price',
          'RAM',
          'Storage',
          'Battery',
          'Weight',
          'Processor',
        ],
        priorities: const {
          'Price': 25,
          'RAM': 20,
          'Storage': 20,
          'Battery': 10,
          'Weight': 5,
          'Processor': 20,
        },
      );

      expect(input, isNotNull);
      expect(input!.criteriaMap['price']!.type, CriterionType.cost);
      expect(input.criteriaMap['weight']!.type, CriterionType.cost);
      expect(input.criteriaMap['ram']!.type, CriterionType.benefit);
      expect(input.criteriaMap['storage']!.type, CriterionType.benefit);
      expect(input.criteriaMap['battery']!.type, CriterionType.benefit);
      expect(input.excludedCriteria, ['Processor']);
      // Bobot dinormalisasi ulang tanpa Processor.
      expect(input.weights.values.fold(0.0, (a, b) => a + b), 100);

      // Signature ini harus sama dengan template Laptop di migration.
      final signature = DecisionExplanationService.buildSignature(
        criteriaMap: input.criteriaMap,
        weights: input.weights,
      );
      expect(
        signature,
        'battery=12.5|price=31.25|ram=25|storage=25|weight=6.25',
      );
    });
  });
}
