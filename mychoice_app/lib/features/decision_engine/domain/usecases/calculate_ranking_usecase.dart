import 'package:mychoice_app/core/errors/app_exception.dart';
import 'package:mychoice_app/features/criteria_selection/domain/entities/criterion.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_matrix.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/decision_result.dart';
import 'package:mychoice_app/features/decision_engine/domain/entities/ranking_summary.dart';
import 'package:mychoice_app/features/decision_engine/domain/repositories/decision_engine_repository.dart';
import 'package:mychoice_app/features/priority_setting/domain/usecases/validate_weights_usecase.dart';

/// Ranking API: validates weights, runs the SAW calculation, and returns the
/// ordered ranking of alternatives.
class CalculateRankingUseCase {
  final DecisionEngineRepository _repository;
  final ValidateWeightsUseCase _validateWeights;

  CalculateRankingUseCase({
    required DecisionEngineRepository repository,
    ValidateWeightsUseCase validateWeights = const ValidateWeightsUseCase(),
  }) : _repository = repository,
       _validateWeights = validateWeights;

  /// Run SAW and return the full result (ranking + breakdown).
  ///
  /// Throws [ValidationError] when weights or the matrix are invalid.
  Future<DecisionResult> call({
    required DecisionMatrix matrix,
    required Map<String, double> weights,
    required Map<String, Criterion> criteriaMap,
  }) async {
    if (matrix.alternatives.isEmpty) {
      throw ValidationError(message: 'No alternatives provided');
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

    final criterionIds = matrix.criteria.map((c) => c.id).toSet();
    if (weights.length != criterionIds.length ||
        weights.keys.any((id) => !criterionIds.contains(id))) {
      throw ValidationError(
        message: 'Weights must be provided for every criterion only',
      );
    }

    return _repository.calculate(
      matrix: matrix,
      weights: weights,
      criteriaMap: criteriaMap,
    );
  }

  /// Return only the ordered ranking summary.
  Future<RankingSummary> rank({
    required DecisionMatrix matrix,
    required Map<String, double> weights,
    required Map<String, Criterion> criteriaMap,
  }) async {
    final result = await call(
      matrix: matrix,
      weights: weights,
      criteriaMap: criteriaMap,
    );
    return RankingSummary.fromResult(
      result,
      weightSum: _validateWeights.getWeightSum(weights),
    );
  }
}
