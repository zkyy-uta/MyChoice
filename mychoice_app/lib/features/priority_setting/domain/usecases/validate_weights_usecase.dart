/// Result of weight validation
class ValidationResult {
  final bool isValid;
  final String? errorMessage;

  ValidationResult({required this.isValid, this.errorMessage});

  factory ValidationResult.success() =>
      ValidationResult(isValid: true, errorMessage: null);

  factory ValidationResult.error(String message) =>
      ValidationResult(isValid: false, errorMessage: message);
}

/// Use case for validating that weights sum to 100%
class ValidateWeightsUseCase {
  static const double tolerance = 0.001; // ±0.001 tolerance

  const ValidateWeightsUseCase();

  /// Validate that every weight is finite, in [0, 100], and the sum is 100%
  /// (±tolerance). Returns ValidationResult with isValid and optional error.
  ValidationResult call(Map<String, double> weights) {
    if (weights.isEmpty) {
      return ValidationResult.error('No weights provided');
    }

    for (final entry in weights.entries) {
      if (!entry.value.isFinite) {
        return ValidationResult.error(
          'Weight for criterion ${entry.key} must be a finite number',
        );
      }
      if (entry.value < 0 || entry.value > 100) {
        return ValidationResult.error(
          'Weight for criterion ${entry.key} must be between 0 and 100',
        );
      }
    }

    final sum = weights.values.fold(0.0, (prev, elem) => prev + elem);
    final targetSum = 100.0;

    // Check if sum is within tolerance of 100%
    if ((sum - targetSum).abs() <= tolerance) {
      return ValidationResult.success();
    }

    return ValidationResult.error(
      'Weights must sum to 100% (currently ${sum.toStringAsFixed(1)}%)',
    );
  }

  /// Check if weights are valid without returning error message
  bool isValid(Map<String, double> weights) => call(weights).isValid;

  /// Get the current sum of weights
  double getWeightSum(Map<String, double> weights) {
    return weights.values.fold(0.0, (prev, elem) => prev + elem);
  }
}
