import 'package:mychoice_app/core/errors/app_exception.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_result.dart';
import 'package:mychoice_app/features/decision_engine/domain/repositories/decision_engine_repository.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/priority_setting/domain/usecases/validate_weights_usecase.dart';

/// Use case for orchestrating SAW calculation
class CalculateSAWUseCase {
  final DecisionEngineRepository _repository;
  final ValidateWeightsUseCase _validateWeights;

  CalculateSAWUseCase({
    required DecisionEngineRepository repository,
    ValidateWeightsUseCase validateWeights = const ValidateWeightsUseCase(),
  }) : _repository = repository,
       _validateWeights = validateWeights;

  /// Calculate SAW result for the given decision parameters
  ///
  /// Parameters:
  /// - matrix: Decision matrix with alternatives, criteria, and raw values
  /// - weights: Map of criterion ID to weight percentage (0-100)
  /// - criteriaMap: Map of criterion ID to Criterion entity
  ///
  /// Returns: DecisionResult with ranking and detailed breakdown
  ///
  /// Throws: AppException if calculation fails
  Future<DecisionResult> call({
    required DecisionMatrix matrix,
    required Map<String, double> weights,
    required Map<String, Criterion> criteriaMap,
  }) async {
    final validation = _validateWeights(weights);
    if (!validation.isValid) {
      throw ValidationError(
        message: validation.errorMessage ?? 'Invalid weights',
      );
    }

    return _repository.calculate(
      matrix: matrix,
      weights: weights,
      criteriaMap: criteriaMap,
    );
  }
}
