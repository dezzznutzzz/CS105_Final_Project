# Phase 9.2 — Actual ONNX model integration

## Implementation

- Added `flutter_onnxruntime` 1.10.0, which bundles ONNX Runtime 1.28.0; the assessment uses the CPU execution provider and invokes no remote prediction endpoint.
- Registered `assets/models/stress_model_final.onnx` and `assets/models/model_metadata_final.json`. The metadata already names the correct model filename. The Python reference available in the project is `assets/models/ml_utils_final.py`; the brief's `docs/model_reference/` path was absent.
- Added validated model metadata, separate Dart feature engineering, and a reusable lazy ONNX session. Runtime input/output names, types, and shapes are checked. Fourteen named float inputs are each supplied as a `[1,1]` tensor; returned output is one string label and three float probabilities.
- Model/metadata class order is High, Low, Moderate. The service maps by this explicit order, checks probability count/range/finiteness/sum, and checks that the output label matches its highest probability.
- Dart matches the Python feature formulas. Missing heart rate and exercise are sent as NaN. The ONNX graph has a NaN-sentinel Imputer with embedded fitted values and a Scaler; Dart does not duplicate them. The original fitted Python pipeline is not present, so the exact imputation statistic and scaler fit procedure were not independently revalidated.
- The existing 12 assessment values, including age and sex, remain in review, result, SQLite, and optional Firestore records. Only the selected 10 numeric values plus 4 engineered features are sent to the model; the form clarifies that age and sex are not used for prediction.
- Actual results carry the `onnx` source, non-simulated flag, model/file identifier (the metadata contains no explicit version), UTC timestamp, and actual probability distribution. Result observations are labeled as descriptions of submitted answers, not individual model explanations. Prior mock records remain marked simulated.
- Model load/inference/output failures do not fall back to mock predictions or save fabricated results. Assessment answers stay available and the user can retry. Native tensors and outputs are disposed after each inference; the loaded session is reused.

## Model facts and limits

- The supplied metadata reports accuracy 69.77% and macro F1 70.29%.
- The ML team's conversion notebook reportedly found 99.8% classification agreement and maximum probability difference 0.007225. These are reported conversion results, not independently verified Android measurements.
- Reference predictions were not supplied, so cross-runtime numerical equivalence remains pending. No inference has been verified on an Android device.
- SQLite/Firestore persistence remains compatible with Phase 8 fields and UID scoping; no migration was needed. Actual model predictions use the existing opt-in synchronization.
- SQLite remains unencrypted. Cloud rules/consent behavior are unchanged.

## Verification status

- Dart formatting and Flutter analysis results are recorded in `docs/TESTING.md`.
- Automated tests, Android build, application launch, emulator/device checks, and Git operations were not performed as requested.
- Owner should verify successful and missing-input predictions on Android, output probabilities and class mapping, error/retry behavior, offline local persistence, and optional Firestore sync. Until then, Android runtime/operator compatibility is not confirmed.
