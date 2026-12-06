import '../../../core/services/prediction/onnx_prediction_service.dart';
import '../../../core/services/prediction/prediction_service.dart';
import '../../../models/batch_prediction_result.dart';
import 'csv_import_service.dart';

class BatchFatalException implements Exception {
  const BatchFatalException(this.message);
  final String message;
  @override
  String toString() => message;
}

class BatchProgress {
  const BatchProgress({
    required this.completedAttempts,
    required this.totalValid,
    required this.currentRowNumber,
  });

  final int completedAttempts;
  final int totalValid;
  final int? currentRowNumber;
}

class BatchPredictionService {
  BatchPredictionService({OnnxPredictionService? predictionService})
    : _predictionService = predictionService ?? OnnxPredictionService.instance;

  final OnnxPredictionService _predictionService;
  bool _running = false;

  Future<BatchPredictionRunResult> process(
    BatchCsvDocument document, {
    required bool Function() shouldCancel,
    required void Function(BatchProgress) onProgress,
  }) async {
    if (_running) {
      throw const BatchFatalException('A batch is already running.');
    }
    final token = _predictionService.beginBatchJob();
    _running = true;
    final startedAt = DateTime.now().toUtc();
    final stopwatch = Stopwatch()..start();
    try {
      try {
        await _predictionService.prepareBatchJob(token);
      } catch (_) {
        throw const BatchFatalException(
          'The on-device model could not be initialized. No records were processed.',
        );
      }
      final metadata = await _predictionService.modelMetadata;
      final validRows = document.rows.where((row) => row.isValid).toList();
      final items = <BatchPredictionItem>[
        for (final row in document.rows)
          if (!row.isValid)
            BatchPredictionItem(
              row: row,
              status: BatchProcessingStatus.invalid,
              errorMessage: row.issues
                  .map((issue) => '${issue.field}: ${issue.message}')
                  .join('; '),
            ),
      ];
      final resultsByRow = <int, BatchPredictionItem>{};
      var completed = 0;
      var cancelled = false;
      for (var index = 0; index < validRows.length; index++) {
        final row = validRows[index];
        if (shouldCancel()) {
          cancelled = true;
          for (final remaining in validRows.skip(index)) {
            resultsByRow[remaining.sourceRowNumber] = BatchPredictionItem(
              row: remaining,
              status: BatchProcessingStatus.unprocessed,
            );
          }
          break;
        }
        try {
          final prediction = await _predictionService.predictBatchBaseline(
            token: token,
            input: row.input!,
          );
          resultsByRow[row.sourceRowNumber] = BatchPredictionItem(
            row: row,
            status: BatchProcessingStatus.predicted,
          ).withPrediction(prediction);
        } on PredictionServiceException catch (error) {
          resultsByRow[row.sourceRowNumber] = BatchPredictionItem(
            row: row,
            status: BatchProcessingStatus.inferenceFailed,
            errorMessage: error.message,
          );
        } catch (_) {
          resultsByRow[row.sourceRowNumber] = BatchPredictionItem(
            row: row,
            status: BatchProcessingStatus.inferenceFailed,
            errorMessage: 'Inference failed for this record.',
          );
        }
        completed++;
        onProgress(
          BatchProgress(
            completedAttempts: completed,
            totalValid: validRows.length,
            currentRowNumber: row.sourceRowNumber,
          ),
        );
        // Yield to the UI between real inference attempts without adding delay.
        await Future<void>.delayed(Duration.zero);
      }
      final allItems = <BatchPredictionItem>[
        for (final row in document.rows)
          if (row.isValid)
            resultsByRow[row.sourceRowNumber] ??
                BatchPredictionItem(
                  row: row,
                  status: BatchProcessingStatus.unprocessed,
                )
          else
            items.firstWhere(
              (item) => item.row.sourceRowNumber == row.sourceRowNumber,
            ),
      ];
      stopwatch.stop();
      return BatchPredictionRunResult(
        fileName: document.fileName,
        startedAt: startedAt,
        duration: stopwatch.elapsed,
        items: allItems,
        cancelled: cancelled,
        modelIdentifier: metadata.modelIdentifier,
      );
    } finally {
      stopwatch.stop();
      _predictionService.endBatchJob(token);
      _running = false;
    }
  }
}
