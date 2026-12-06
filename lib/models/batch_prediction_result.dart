import 'prediction_result.dart';
import 'batch_assessment_row.dart';

enum BatchProcessingStatus { predicted, invalid, inferenceFailed, unprocessed }

class BatchPredictionItem {
  const BatchPredictionItem({
    required this.row,
    required this.status,
    this.prediction,
    this.errorMessage,
  });

  final BatchAssessmentRow row;
  final BatchProcessingStatus status;
  final PredictionResult? prediction;
  final String? errorMessage;

  BatchPredictionItem withPrediction(PredictionResult value) =>
      BatchPredictionItem(
        row: row,
        status: BatchProcessingStatus.predicted,
        prediction: value,
      );

  BatchPredictionItem withFailure(String message) => BatchPredictionItem(
    row: row,
    status: BatchProcessingStatus.inferenceFailed,
    errorMessage: message,
  );

  BatchPredictionItem withStatus(BatchProcessingStatus value) =>
      BatchPredictionItem(row: row, status: value, errorMessage: errorMessage);
}

class BatchPredictionRunResult {
  BatchPredictionRunResult({
    required this.fileName,
    required this.startedAt,
    required this.duration,
    required List<BatchPredictionItem> items,
    required this.cancelled,
    required this.modelIdentifier,
  }) : items = List.unmodifiable(items);

  final String fileName;
  final DateTime startedAt;
  final Duration duration;
  final List<BatchPredictionItem> items;
  final bool cancelled;
  final String modelIdentifier;

  int get total => items.length;
  int get predictedCount => items
      .where((item) => item.status == BatchProcessingStatus.predicted)
      .length;
  int get invalidCount => items
      .where((item) => item.status == BatchProcessingStatus.invalid)
      .length;
  int get failureCount => items
      .where((item) => item.status == BatchProcessingStatus.inferenceFailed)
      .length;
  int get unprocessedCount => items
      .where((item) => item.status == BatchProcessingStatus.unprocessed)
      .length;
}
