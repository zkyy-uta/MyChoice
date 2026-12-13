import 'package:mychoice_app/features/decision_engine/domain/entities/decision_result.dart';
import 'package:mychoice_app/features/decision_engine/domain/services/saw_input_builder.dart';

/// Hasil satu perhitungan SAW beserta input yang dipakainya.
class SawComputation {
  const SawComputation({required this.result, required this.input});

  final DecisionResult result;
  final SawInput input;
}
