import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/constants/assessment_constants.dart';
import '../../../core/constants/batch_constants.dart';
import '../../../models/assessment_input.dart';
import '../../../models/batch_assessment_row.dart';

class BatchCsvException implements Exception {
  const BatchCsvException(this.message);
  final String message;
  @override
  String toString() => message;
}

class BatchCsvDocument {
  BatchCsvDocument({
    required this.fileName,
    required List<BatchAssessmentRow> rows,
    required List<String> ignoredColumns,
    required this.targetColumnIgnored,
  }) : rows = List.unmodifiable(rows),
       ignoredColumns = List.unmodifiable(ignoredColumns);

  final String fileName;
  final List<BatchAssessmentRow> rows;
  final List<String> ignoredColumns;
  final bool targetColumnIgnored;

  int get validCount => rows.where((row) => row.isValid).length;
  int get invalidCount => rows.length - validCount;
}

class CsvImportService {
  const CsvImportService();

  Future<BatchCsvDocument?> pickAndParse() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['csv'],
    );
    if (file == null) return null;
    try {
      final length = await file.length();
      if (length != null && length > BatchConstants.maxFileBytes) {
        throw const BatchCsvException('The CSV file exceeds the 2 MB limit.');
      }
      final bytes = await file.readAsBytes();
      return parse(fileName: file.name, bytes: bytes);
    } on BatchCsvException {
      rethrow;
    } catch (_) {
      throw const BatchCsvException(
        'The selected file could not be read. Choose an accessible UTF-8 CSV file.',
      );
    }
  }

  BatchCsvDocument parse({required String fileName, required List<int> bytes}) {
    if (bytes.isEmpty) {
      throw const BatchCsvException('The selected file is empty.');
    }
    if (bytes.length > BatchConstants.maxFileBytes) {
      throw const BatchCsvException('The CSV file exceeds the 2 MB limit.');
    }

    late String source;
    try {
      source = utf8.decode(bytes, allowMalformed: false);
    } on FormatException {
      throw const BatchCsvException(
        'The file is not valid UTF-8. Save it as UTF-8 CSV and try again.',
      );
    }
    if (source.startsWith('\uFEFF')) source = source.substring(1);
    if (source.trim().isEmpty) {
      throw const BatchCsvException('The CSV file does not contain a header.');
    }
    if (!_hasValidCsvQuotes(source)) {
      throw const BatchCsvException(
        'The CSV contains an unclosed or misplaced quotation mark.',
      );
    }

    late List<List<dynamic>> parsed;
    try {
      parsed = Csv().decode(source);
    } on FormatException {
      throw const BatchCsvException(
        'The CSV structure is malformed. Check quoted fields and separators.',
      );
    } catch (_) {
      throw const BatchCsvException(
        'The selected file could not be parsed as a standard comma-separated CSV.',
      );
    }
    if (parsed.isEmpty || parsed.first.isEmpty) {
      throw const BatchCsvException('The CSV file does not contain a header.');
    }

    final headers = parsed.first
        .map((value) => _normalizeHeader(value.toString()))
        .toList(growable: false);
    if (headers.any((header) => header.isEmpty)) {
      throw const BatchCsvException(
        'Every CSV column must have a header name.',
      );
    }
    final duplicates = headers.toSet().length != headers.length;
    if (duplicates) {
      throw const BatchCsvException(
        'The CSV contains duplicate column names after whitespace normalization.',
      );
    }
    final missing = BatchConstants.requiredColumns
        .where((column) => !headers.contains(column))
        .toList(growable: false);
    if (missing.isNotEmpty) {
      throw BatchCsvException(
        'Missing required columns: ${missing.join(', ')}.',
      );
    }

    final known = {
      ...BatchConstants.requiredColumns,
      ...BatchConstants.optionalContextColumns,
      ...BatchConstants.idColumns,
      ...BatchConstants.targetColumns,
    };
    final ignored = headers
        .where((header) => !known.contains(header))
        .toSet()
        .toList();
    final targetPresent = headers.any(BatchConstants.targetColumns.contains);
    final starts = _recordStartLines(source);
    final records = <BatchAssessmentRow>[];
    for (var index = 1; index < parsed.length; index++) {
      final cells = parsed[index]
          .map<String>((cell) => cell?.toString() ?? '')
          .toList(growable: false);
      if (cells.every((cell) => cell.trim().isEmpty)) continue;
      if (records.length == BatchConstants.maxDataRows) {
        throw const BatchCsvException(
          'The CSV exceeds the 500 record limit. Split it into smaller files.',
        );
      }
      final sourceRow = index < starts.length ? starts[index] : index + 1;
      if (cells.length != headers.length) {
        records.add(
          BatchAssessmentRow(
            recordId: 'row-$sourceRow',
            sourceRowNumber: sourceRow,
            values: const {},
            issues: [
              BatchValidationIssue(
                field: 'row',
                message:
                    'This record has ${cells.length} fields; the header has ${headers.length}.',
              ),
            ],
          ),
        );
        continue;
      }
      final values = <String, String>{};
      for (var column = 0; column < headers.length; column++) {
        if (ignored.contains(headers[column]) ||
            BatchConstants.targetColumns.contains(headers[column])) {
          continue;
        }
        values[headers[column]] = cells[column].trim();
      }
      records.add(_validateRow(values, sourceRow));
    }
    if (records.isEmpty) {
      throw const BatchCsvException('The CSV contains no assessment records.');
    }

    return BatchCsvDocument(
      fileName: fileName,
      rows: records,
      ignoredColumns: ignored,
      targetColumnIgnored: targetPresent,
    );
  }

  BatchAssessmentRow _validateRow(Map<String, String> values, int sourceRow) {
    final issues = <BatchValidationIssue>[];
    final parsedValues = <String, num?>{};
    const integerFields = {
      'units_enrolled',
      'deadlines_this_week',
      'caffeine_cups_per_day',
      'social_support_1to5',
      'financial_worry_1to5',
      'resting_heart_rate',
      'age',
    };
    const requiredNumeric = {
      'units_enrolled',
      'current_gwa',
      'sleep_hours',
      'daily_screen_time_hrs',
      'deadlines_this_week',
      'caffeine_cups_per_day',
      'social_support_1to5',
      'financial_worry_1to5',
    };
    final fields = {
      ...requiredNumeric,
      'resting_heart_rate',
      'weekly_exercise_min',
      if (values['age']?.isNotEmpty ?? false) 'age',
    };
    for (final field in fields) {
      final raw = values[field]?.trim() ?? '';
      final mayBeMissing =
          field == 'resting_heart_rate' || field == 'weekly_exercise_min';
      if (raw.isEmpty && mayBeMissing) {
        parsedValues[field] = null;
        continue;
      }
      if (raw.isEmpty) {
        issues.add(
          BatchValidationIssue(
            field: field,
            message: 'Required value is blank.',
          ),
        );
        continue;
      }
      final number = integerFields.contains(field)
          ? int.tryParse(raw)
          : double.tryParse(raw);
      if (number == null || !number.toDouble().isFinite) {
        issues.add(
          BatchValidationIssue(
            field: field,
            message: integerFields.contains(field)
                ? 'Enter a finite whole number.'
                : 'Enter a finite number.',
          ),
        );
        continue;
      }
      final plausible = AssessmentConstants.plausibleRanges[field];
      final observed = AssessmentConstants.observedRanges[field];
      if (plausible != null &&
          (number < plausible.$1 || number > plausible.$2)) {
        issues.add(
          BatchValidationIssue(
            field: field,
            message:
                'Value must be between ${plausible.$1} and ${plausible.$2}.',
          ),
        );
      } else if (observed != null &&
          (number < observed.$1 || number > observed.$2)) {
        issues.add(
          BatchValidationIssue(
            field: field,
            message:
                'Outside the dataset range (${observed.$1}–${observed.$2}); model coverage is not established.',
          ),
        );
      }
      parsedValues[field] = number;
    }

    String? sex;
    final rawSex = values['sex']?.trim();
    if (rawSex != null && rawSex.isNotEmpty) {
      sex = switch (rawSex.toLowerCase()) {
        'male' => 'Male',
        'female' => 'Female',
        _ => null,
      };
      if (sex == null) {
        issues.add(
          const BatchValidationIssue(
            field: 'sex',
            message: 'Use Male or Female, or leave this optional field blank.',
          ),
        );
      }
    }

    final suppliedId = [
      for (final column in BatchConstants.idColumns)
        if (values[column]?.trim().isNotEmpty ?? false) values[column]!.trim(),
    ].firstOrNull;
    final recordId = suppliedId ?? 'row-$sourceRow';
    AssessmentInput? input;
    if (issues.isEmpty) {
      input = AssessmentInput(
        age: (parsedValues['age'])?.toInt(),
        sex: sex,
        unitsEnrolled: parsedValues['units_enrolled']!.toInt(),
        currentGwa: parsedValues['current_gwa']!.toDouble(),
        sleepHours: parsedValues['sleep_hours']!.toDouble(),
        restingHeartRate: parsedValues['resting_heart_rate']?.toInt(),
        dailyScreenTimeHours: parsedValues['daily_screen_time_hrs']!.toDouble(),
        weeklyExerciseMinutes: parsedValues['weekly_exercise_min']?.toDouble(),
        deadlinesThisWeek: parsedValues['deadlines_this_week']!.toInt(),
        caffeineCupsPerDay: parsedValues['caffeine_cups_per_day']!.toInt(),
        socialSupportRating: parsedValues['social_support_1to5']!.toInt(),
        financialWorryRating: parsedValues['financial_worry_1to5']!.toInt(),
      );
    }
    return BatchAssessmentRow(
      recordId: recordId,
      sourceRowNumber: sourceRow,
      values: values,
      issues: issues,
      input: input,
    );
  }

  String _normalizeHeader(String value) =>
      value.replaceFirst(RegExp(r'^\uFEFF'), '').trim().toLowerCase();

  bool _hasValidCsvQuotes(String source) {
    var quoted = false;
    var fieldStart = true;
    var afterQuote = false;
    for (var index = 0; index < source.length; index++) {
      final character = source[index];
      if (quoted) {
        if (character == '"') {
          if (index + 1 < source.length && source[index + 1] == '"') {
            index++;
          } else {
            quoted = false;
            afterQuote = true;
          }
        }
        continue;
      }
      if (afterQuote) {
        if (character == ',') {
          afterQuote = false;
          fieldStart = true;
        } else if (character == '\r' || character == '\n') {
          afterQuote = false;
          fieldStart = true;
        } else if (character != ' ' && character != '\t') {
          return false;
        }
        continue;
      }
      if (character == '"') {
        if (!fieldStart) return false;
        quoted = true;
      } else if (character == ',') {
        fieldStart = true;
      } else if (character == '\r' || character == '\n') {
        fieldStart = true;
      } else {
        fieldStart = false;
      }
    }
    return !quoted;
  }

  List<int> _recordStartLines(String source) {
    final starts = <int>[1];
    var line = 1;
    var quoted = false;
    for (var index = 0; index < source.length; index++) {
      final char = source[index];
      if (char == '"') {
        if (quoted && index + 1 < source.length && source[index + 1] == '"') {
          index++;
        } else {
          quoted = !quoted;
        }
      } else if (char == '\r' || char == '\n') {
        if (char == '\r' &&
            index + 1 < source.length &&
            source[index + 1] == '\n') {
          index++;
        }
        line++;
        if (!quoted) starts.add(line);
      }
    }
    return starts;
  }
}
