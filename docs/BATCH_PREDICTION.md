# CSV batch prediction

## Current implementation

Batch Prediction imports and validates a CSV on-device, previews row-level issues, runs sequential baseline predictions through the app's existing ONNX session, summarizes the outcomes, and saves a machine-readable result CSV. Batch data is held in memory only for the active batch route. It is not written to SQLite, personal history, dashboard totals, or Firestore.

## CSV input contract

CSV must be UTF-8 (a UTF-8 BOM is accepted), comma-separated, and at most **2 MiB** with at most **500 data records**. Quoted fields, doubled quote escapes, LF/CRLF/CR endings, blank trailing lines, and whitespace around header names are supported. The importer checks the content, not only the filename extension. File and row limits live in `BatchConstants`.

Required columns, in any order:

| Column | Accepted value / reported dataset range |
| --- | --- |
| `units_enrolled` | Whole units; 15–26 |
| `current_gwa` | Number; 1–3 |
| `sleep_hours` | Hours per night; 2.5–10 |
| `resting_heart_rate` | Whole beats per minute; 52–113, or blank |
| `daily_screen_time_hrs` | Hours per day; 0.5–18 |
| `weekly_exercise_min` | Minutes per week; 0–600, or blank |
| `deadlines_this_week` | Whole count; 0–12 |
| `caffeine_cups_per_day` | Whole cups; 0–7 |
| `social_support_1to5` | Whole rating; 1–5 |
| `financial_worry_1to5` | Whole rating; 1–5 |

These are the app's reported dataset-coverage ranges, not health thresholds. Values outside them are rejected. The implementation also checks the broader plausibility bounds in `AssessmentConstants`; it never clamps or rounds values. Blank cells are supported only for heart rate and weekly exercise. The blanks remain null until the existing feature engineering maps them to NaN for the ONNX graph's embedded imputer. No separate Dart imputation or scaling is performed.

Optional contextual columns are `age` (whole number, reported range 17–25) and `sex` (`Male` or `Female`). They are not required or inferred, and they are excluded from model input. Optional `respondent_id` or `record_id` identifies a row; if neither has a value, a stable batch-local ID based on its CSV row is assigned. If both are present, `respondent_id` is used. `stress_level` is ignored as a target and is never used as input. Other columns are ignored and listed in the preview.

The downloadable template contains three synthetic examples. It contains no personal records or target labels. Its second example leaves heart rate blank; its third leaves weekly exercise blank.

## Validation and inference

Header errors (missing or duplicate columns, blank header names, unsupported UTF-8, malformed quoting, oversized files, and empty files) stop import. Row errors include the original physical CSV line number and field-specific reasons. A row with an incorrect field count is invalid. Users must explicitly confirm before valid rows are processed while invalid rows are skipped. Prediction is disabled if no rows are valid.

The batch service acquires a job token on the existing `OnnxPredictionService`, preloads the shared `OnnxModelService` once, and runs records sequentially. The lock prevents personal assessment or explanation inference from overlapping the batch. Each baseline result uses the existing feature engineering, model metadata class order, output validation, and probability validation. Batch processing does not run reference-value explanations; no explanation is represented as generated.

Progress advances after each completed inference attempt, including a row-level inference failure. Cancellation is checked between rows, so an active native call is allowed to finish. The result retains predicted, invalid, failed, and unprocessed rows as separate statuses. Initialization failure stops the job; individual inference failures are recorded and processing continues. Duration is measured with a stopwatch and includes model preparation.

## Results and export

The results view reports imported, predicted, invalid, failed, and unprocessed counts, elapsed duration, and the model identifier. The Low/Moderate/High doughnut chart uses successfully predicted rows as its denominator and is omitted when there are no predictions. Results can be searched by record ID or CSV row and filtered by predicted class and processing status. A detail view shows the source row, actual label/probabilities, supplied inputs, missing-value details, and an educational/non-diagnostic disclaimer.

Export uses the Android system save-file picker. It includes every row and the status plus `record_id`, `source_row_number`, `processing_status`, `predicted_stress_level`, `probability_low`, `probability_moderate`, `probability_high`, `predicted_class_probability`, `error_message`, `model_identifier`, and `prediction_timestamp`. Probability columns use the **0–1 scale**, formatted to six decimal places. Prediction fields remain empty for rows without predictions. CSV encoding quotes/escapes values; user-controlled text fields are prefixed when they could be interpreted as spreadsheet formulas. Original assessment answers are not exported.

Leaving a results route that has not been exported requires confirmation. Exported files can contain row identifiers and predictions; the user chooses where to save them and is responsible for handling them safely.

## Dependencies

- `csv 8.0.0` parses and encodes quoted CSV records.
- `file_picker 13.4.1` uses the platform document picker for import and save operations; no broad storage permission is requested by this feature.

## Manual Android verification still required

Automated tests, application launch, Android build, and device checks were not run for Phase 10.1. On an Android phone, verify template save/cancel, local file selection/cancel, BOM and line endings, quoted/escaped and multiline fields, malformed quotes, duplicate/missing headers, each range/blank-value rule, unknown columns and ignored target warning, valid-row confirmation, all-invalid disabled state, actual model outputs/probabilities, progress/cancel during inference, row failure handling, account change during processing/results, all filters/detail states, zero-success chart state, export/cancel and opened CSV values, formula-like record IDs, leaving unexported results, and small-screen/text-scale layout. Confirm that imported records never appear in personal history or dashboard totals.

This feature is educational and non-diagnostic. It must not be used to diagnose, grade, discipline, or make consequential decisions about students. Training data is synthetic and results may be wrong or fail to generalize.
