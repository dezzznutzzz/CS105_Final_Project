import 'assessment_input.dart';

class BatchValidationIssue {
  const BatchValidationIssue({required this.field, required this.message});

  final String field;
  final String message;
}

class BatchAssessmentRow {
  BatchAssessmentRow({
    required this.recordId,
    required this.sourceRowNumber,
    required Map<String, String> values,
    required List<BatchValidationIssue> issues,
    this.input,
  }) : values = Map.unmodifiable(values),
       issues = List.unmodifiable(issues);

  final String recordId;
  final int sourceRowNumber;
  final Map<String, String> values;
  final List<BatchValidationIssue> issues;
  final AssessmentInput? input;

  bool get isValid => input != null && issues.isEmpty;
}
