import '../../../models/assessment_input.dart';
import '../../../models/prediction_result.dart';

abstract interface class PredictionService {
  Future<PredictionResult> predict(AssessmentInput input);
}

class PredictionServiceException implements Exception {
  const PredictionServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}
