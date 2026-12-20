import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/core/errors/app_exception.dart';
import 'package:mychoice_app/features/alternative_management/domain/entities/alternative.dart';
import 'package:mychoice_app/features/comparison/domain/usecases/compare_alternatives_usecase.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/decision_engine/data/repositories/decision_engine_repository_impl.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';

void main() {
  group('CompareAlternativesUseCase', () {
    late CompareAlternativesUseCase useCase;
    late List<Criterion> criteria;
    late DecisionMatrix matrix;

    setUp(() {
      useCase = CompareAlternativesUseCase(
        repository: DecisionEngineRepositoryImpl(),
      );
      criteria = [
        Criterion(
          id: 'price',
          name: 'Price',
          type: CriterionType.cost,
          source: 'custom',
        ),
        Criterion(
          id: 'quality',
          name: 'Quality',
          type: CriterionType.benefit,
          source: 'custom',
        ),
      ];
      matrix = DecisionMatrix(
        alternatives: [
          Alternative(id: 'a1', name: 'Cheap', source: 'custom'),
          Alternative(id: 'a2', name: 'Balanced', source: 'custom'),
          Alternative(id: 'a3', name: 'Premium', source: 'custom'),
        ],
        criteria: criteria,
        values: {
          'a1': {'price': 50, 'quality': 4},
          'a2': {'price': 75, 'quality': 8},
          'a3': {'price': 100, 'quality': 10},
        },
      );
    });

    test(
      'returns ranking, best per criterion, and pairwise comparisons',
      () async {
        final result = await useCase(
          matrix: matrix,
          weights: {'price': 40, 'quality': 60},
          criteriaMap: {for (final c in criteria) c.id: c},
        );

        expect(result.ranking.length, 3);
        expect(result.ranking.first.rank, 1);
        expect(result.pairwise.length, 3);
        expect(result.hasTieAtTop, false);
        expect(result.winnerAlternativeId, result.ranking.first.alternativeId);

        // Price is a cost criterion: cheapest alternative must be the best.
        final price = result.criterionById('price')!;
        expect(price.bestAlternativeId, 'a1');
        expect(price.orderedAlternativeIds, ['a1', 'a2', 'a3']);
        expect(price.normalizedValues['a1'], 1.0);

        // Quality is a benefit criterion: highest value must be the best.
        final quality = result.criterionById('quality')!;
        expect(quality.bestAlternativeId, 'a3');
        expect(quality.orderedAlternativeIds, ['a3', 'a2', 'a1']);
        expect(quality.normalizedValues['a3'], 1.0);

        final pair = result.pairwiseBetween('a1', 'a3')!;
        expect(pair.criterionWinners['price'], 'a1');
        expect(pair.criterionWinners['quality'], 'a3');
        expect(pair.betterAlternativeId, isNotNull);
        expect(pair.scoreGap, greaterThanOrEqualTo(0));
      },
    );

    test('rejects invalid weights before calculating', () async {
      expect(
        () => useCase(
          matrix: matrix,
          weights: {'price': 100, 'quality': 100},
          criteriaMap: {for (final c in criteria) c.id: c},
        ),
        throwsA(isA<ValidationError>()),
      );
    });

    test('rejects comparison with fewer than two alternatives', () async {
      final singleMatrix = DecisionMatrix(
        alternatives: [matrix.alternatives.first],
        criteria: criteria,
        values: {
          'a1': {'price': 50, 'quality': 4},
        },
      );
      expect(
        () => useCase(
          matrix: singleMatrix,
          weights: {'price': 40, 'quality': 60},
          criteriaMap: {for (final c in criteria) c.id: c},
        ),
        throwsA(isA<ValidationError>()),
      );
    });

    test('reports a tie at the top as no single winner', () async {
      final result = await useCase(
        matrix: matrix,
        weights: {'price': 0, 'quality': 100},
        criteriaMap: {for (final c in criteria) c.id: c},
      );
      expect(result.ranking.first.alternativeId, 'a3');
      expect(result.winnerAlternativeId, 'a3');

      final tiedMatrix = DecisionMatrix(
        alternatives: [
          Alternative(id: 'x', name: 'X', source: 'custom'),
          Alternative(id: 'y', name: 'Y', source: 'custom'),
        ],
        criteria: [
          Criterion(
            id: 'quality',
            name: 'Quality',
            type: CriterionType.benefit,
            source: 'custom',
          ),
        ],
        values: {
          'x': {'quality': 10},
          'y': {'quality': 10},
        },
      );
      final tied = await useCase(
        matrix: tiedMatrix,
        weights: {'quality': 100},
        criteriaMap: {tiedMatrix.criteria.first.id: tiedMatrix.criteria.first},
      );
      expect(tied.hasTieAtTop, true);
      expect(tied.winnerAlternativeId, isNull);
      expect(tied.pairwise.single.betterAlternativeId, isNull);
    });
  });
}
