# Prediction model integration

## Current interface

`PredictionService.predict(AssessmentInput)` is the asynchronous boundary used by the assessment flow. The authenticated app shell currently injects `MockPredictionService`; replace that composition binding with an ONNX implementation during Phase 10. The result screen consumes `PredictionResult` and does not depend on the mock service.

`PredictionResult` carries the predicted `StressLevel`, raw input snapshot, completion time, source, model identifier/version, explicit `isSimulated` flag, optional real `probabilityDistribution`, optional `simulatedClassDistribution`, optional confidence, and optional `PredictionFactor` observations or model explanation text. The two distribution fields cannot be mixed. Mock distributions are validated and are never presented as actual model confidence.

## Demo service status

The current service is deterministic, offline, and temporary. Its rule thresholds and illustrative class distributions are hand-authored demonstration values, not trained or calibrated with `S5_student_stress_level.csv`. It has no accuracy, precision, recall, F1, or medical meaning. Replace it once an approved model artifact and contract are available.

## Required before ONNX inference

The training team must provide and approve:

- Final selected input feature names and exact feature order.
- Category encodings, numeric types, scaling, normalization, and all training-time preprocessing.
- Missing-value strategy for heart rate and weekly exercise; the app preserves these as `null` and performs no imputation.
- Final handling of values outside observed training ranges.
- ONNX input/output tensor names, shapes, data types, class index mapping, model identifier/version, and output calibration/interpretation.
- Whether reliable per-class probabilities, confidence, or individual explanations are available. Do not populate unavailable outputs or invent explanation importance values.

No model-specific preprocessing or ONNX runtime is part of Phase 7. The project owner reports independent dataset verification through the ChatGPT project environment; the CSV was not available for Codex to inspect locally. Observed ranges are documented in `DATASET.md` as externally verified by report, separate from Codex's local file checks.
