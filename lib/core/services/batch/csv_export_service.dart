import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/constants/batch_constants.dart';
import '../../../models/batch_prediction_result.dart';
import '../../../models/stress_level.dart';

class CsvExportService {
  const CsvExportService();

  String templateCsv() => Csv().encode([
    BatchConstants.templateColumns,
    _exampleRow('SYNTHETIC-EXAMPLE-01', age: 19, sex: 'Female'),
    _exampleRow(
      'SYNTHETIC-EXAMPLE-02',
      age: 21,
      sex: 'Male',
      restingHeartRate: '',
    ),
    _exampleRow(
      'SYNTHETIC-EXAMPLE-03',
      age: 23,
      sex: 'Female',
      weeklyExercise: '',
    ),
  ]);

  Future<bool> saveTemplate() => _save(
    fileName: 'stresslens_batch_template.csv',
    contents: templateCsv(),
    title: 'Save StressLens CSV template',
  );

  Future<bool> saveResults(BatchPredictionRunResult result) => _save(
    fileName: 'stresslens_batch_${_timestamp(DateTime.now())}.csv',
    contents: encodeResults(result),
    title: 'Save batch prediction results',
  );

  String encodeResults(BatchPredictionRunResult result) {
    final rows = <List<Object?>>[
      const [
        'record_id',
        'source_row_number',
        'processing_status',
        'predicted_stress_level',
        'probability_low',
        'probability_moderate',
        'probability_high',
        'predicted_class_probability',
        'error_message',
        'model_identifier',
        'prediction_timestamp',
      ],
    ];
    for (final item in result.items) {
      final prediction = item.prediction;
      final probabilities = prediction?.probabilityDistribution;
      rows.add([
        _safeText(item.row.recordId),
        item.row.sourceRowNumber,
        _statusName(item.status),
        prediction?.stressLevel.label ?? '',
        _probability(probabilities?[StressLevel.low]),
        _probability(probabilities?[StressLevel.moderate]),
        _probability(probabilities?[StressLevel.high]),
        _probability(
          probabilities == null ? null : probabilities[prediction!.stressLevel],
        ),
        _safeText(
          item.errorMessage ??
              (item.status == BatchProcessingStatus.invalid
                  ? item.row.issues
                        .map((issue) => '${issue.field}: ${issue.message}')
                        .join('; ')
                  : ''),
        ),
        _safeText(result.modelIdentifier),
        prediction?.completedAt.toUtc().toIso8601String() ?? '',
      ]);
    }
    return Csv().encode(rows);
  }

  Future<bool> _save({
    required String fileName,
    required String contents,
    required String title,
  }) async {
    final uri = await FilePicker.saveFile(
      dialogTitle: title,
      fileName: fileName,
      bytes: Uint8List.fromList(utf8.encode(contents)),
    );
    return uri != null;
  }

  List<String> _exampleRow(
    String id, {
    required int age,
    required String sex,
    String restingHeartRate = '72',
    String weeklyExercise = '120',
  }) => [
    id,
    '$age',
    sex,
    '18',
    '2.25',
    '6.5',
    restingHeartRate,
    '5.0',
    weeklyExercise,
    '4',
    '1',
    '2',
    '4',
  ];

  String _statusName(BatchProcessingStatus status) => switch (status) {
    BatchProcessingStatus.predicted => 'predicted',
    BatchProcessingStatus.invalid => 'invalid',
    BatchProcessingStatus.inferenceFailed => 'inference_failed',
    BatchProcessingStatus.unprocessed => 'unprocessed',
  };

  String _probability(double? value) =>
      value == null ? '' : value.toStringAsFixed(6);

  String _safeText(String value) {
    if (RegExp(r'^\s*[=+\-@\t\r]').hasMatch(value)) return "'$value";
    return value;
  }

  String _timestamp(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}'
      '${value.month.toString().padLeft(2, '0')}'
      '${value.day.toString().padLeft(2, '0')}_'
      '${value.hour.toString().padLeft(2, '0')}'
      '${value.minute.toString().padLeft(2, '0')}'
      '${value.second.toString().padLeft(2, '0')}';
}
