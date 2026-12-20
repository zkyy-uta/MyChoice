import 'package:flutter_test/flutter_test.dart';
import 'package:mychoice_app/core/errors/app_exception.dart';
import 'package:mychoice_app/features/alternative_management/domain/entities/alternative.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/decision_engine/data/repositories/decision_engine_repository_impl.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/decision_engine/domain/usecases/calculate_ranking_usecase.dart';

void main() {
  group('CalculateRankingUseCase', () {
    late CalculateRankingUseCase useCase;
    late List<Alternative> alternatives;
    late List<Criterion> criteria;
    late DecisionMatrix matrix;

    setUp(() {
      useCase = CalculateRankingUseCase(
        repository: DecisionEngineRepositoryImpl(),
      );
      alternatives = [
        Alternative(id: 'a1', name: 'Cheap', source: 'custom'),
        Alternative(id: 'a2', name: 'Premium', source: 'custom'),
      ];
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
        alternatives: alternatives,
        criteria: criteria,
        values: {
          'a1': {'price': 50, 'quality': 5},
          'a2': {'price': 100, 'quality': 10},
        },
      );
    });

    test('returns ranking ordered by SAW score with score gaps', () async {
      final summary = await useCase.rank(
        matrix: matrix,
        weights: {'price': 50, 'quality': 50},
        criteriaMap: {for (final c in criteria) c.id: c},
      );

      expect(summary.entries.length, 2);
      // a1: cost 1.0*0.5 + benefit 0.5*0.5 = 0.75 -> 75
      // a2: cost 0.5*0.5 + benefit 1.0*0.5 = 0.75 -> tie at top
      expect(summary.hasTieAtTop, true);
      expect(summary.top!.compositeScore, closeTo(75, 0.0001));
      expect(summary.entries.last.scoreGapFromTop, closeTo(0, 0.0001));
    });

    test('rejects weights that do not sum to 100%', () async {
      expect(
        () => useCase(
          matrix: matrix,
          weights: {'price': 60, 'quality': 30},
          criteriaMap: {for (final c in criteria) c.id: c},
        ),
        throwsA(isA<ValidationError>()),
      );
    });

    test('rejects weights for unknown criteria', () async {
      expect(
        () => useCase(
          matrix: matrix,
          weights: {'price': 50, 'quality': 30, 'other': 20},
          criteriaMap: {for (final c in criteria) c.id: c},
        ),
        throwsA(isA<ValidationError>()),
      );
    });
  });
}
