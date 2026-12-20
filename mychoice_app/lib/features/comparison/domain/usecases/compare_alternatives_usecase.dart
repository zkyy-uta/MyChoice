import 'package:mychoice_app/core/errors/app_exception.dart';
import 'package:mychoice_app/features/comparison/domain/entities/alternative_comparison.dart';
import 'package:mychoice_app/features/comparison/domain/services/alternative_comparison_service.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/decision_engine/domain/repositories/decision_engine_repository.dart';
import 'package:mychoice_app/features/priority_setting/domain/usecases/validate_weights_usecase.dart';

/// Comparison API: validates inputs, runs SAW ranking, and returns a structured
/// comparison of all alternatives (per criterion and pairwise).
class CompareAlternativesUseCase {
  final DecisionEngineRepository _repository;
  final ValidateWeightsUseCase _validateWeights;

  CompareAlternativesUseCase({
    required DecisionEngineRepository repository,
    ValidateWeightsUseCase validateWeights = const ValidateWeightsUseCase(),
  }) : _repository = repository,
       _validateWeights = validateWeights;

  Future<AlternativeComparisonResult> call({
    required DecisionMatrix matrix,
    required Map<String, double> weights,
    required Map<String, Criterion> criteriaMap,
  }) async {
    if (matrix.alternatives.length < 2) {
      throw ValidationError(
        message: 'At least two alternatives are required for comparison',
      );
    }
    if (matrix.criteria.isEmpty) {
      throw ValidationError(message: 'No criteria provided');
    }
    if (!matrix.isComplete()) {
      throw ValidationError(message: 'Decision matrix contains missing values');
    }

    final validation = _validateWeights(weights);
    if (!validation.isValid) {
      throw ValidationError(
        message: validation.errorMessage ?? 'Invalid weights',
      );
    }

    final result = await _repository.calculate(
      matrix: matrix,
      weights: weights,
      criteriaMap: criteriaMap,
    );

    return AlternativeComparisonService.build(
      result: result,
      matrix: matrix,
      criteriaMap: criteriaMap,
    );
  }
}
