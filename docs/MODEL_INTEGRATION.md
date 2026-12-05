# Prediction model integration

## Active implementation

The assessment shell injects `OnnxPredictionService`, which uses `flutter_onnxruntime` 1.10.0 / ONNX Runtime 1.28.0 on CPU. One lazy session is reused; inference is local and there is no network prediction fallback. The deterministic `MockPredictionService` remains in the source only for explicitly selected development use and is not wired into the app.

Model assets are `assets/models/stress_model_final.onnx` and `assets/models/model_metadata_final.json`. The accompanying feature-engineering reference is present at `assets/models/ml_utils_final.py` (the Phase 9.2 brief named a `docs/model_reference/` path, which is absent from the workspace).

## Inspected model contract

The ONNX protobuf was inspected locally without modifying the binary. It contains 14 named `tensor(float)` inputs; each is shaped `[dynamic_batch, 1]`, and the app submits one `[1, 1]` tensor per feature. Outputs are `label` (`tensor(string)`, one label for the batch) and `probabilities` (`tensor(float)`, three class values). The embedded class strings and metadata class order are High, Low, Moderate. Runtime initialization also verifies input/output names, types, and compatible shapes before inference.

The graph contains `ai.onnx.ml` Imputer and Scaler nodes plus classifier/voting operators. The Imputer's missing-value sentinel is NaN and its fitted imputation values are embedded in the graph; the Scaler's offset/scale values are embedded too. Dart therefore passes NaN for missing resting heart rate and weekly exercise and does not duplicate preprocessing. The graph confirms these operations, but the workspace does not contain the original fitted Python pipeline needed to independently establish the imputation statistic and scaler fit procedure. The model metadata filename already matches `stress_model_final.onnx`.

## Feature engineering and result handling

`FeatureEngineeringService` mirrors `assets/models/ml_utils_final.py::add_features`: `max(0, 7 - sleep_hours)`, deadlines per unit (NaN when units are zero, matching the Python zero-to-NaN behavior), financial worry minus social support, and deadlines multiplied by sleep deficit. Age and sex remain in the assessment input, record, and review, but are omitted from the selected model features.

The prediction service validates one supported output label, three finite probabilities in [0, 1], sum within 0.001 of one, and agreement between the model label and its probability maximum. It maps by the metadata's High/Low/Moderate order into the app's stress enum and stores the original 12 answers, actual probability map, `onnx` source, `isSimulated: false`, UTC timestamp, and metadata model/file identifier. No mock result is substituted on failure. Result observations describe submitted values only; they are not model explanations.

## Reported model metrics and limitations

The supplied metadata reports accuracy 69.77% and macro F1 70.29%. These are reported evaluation metrics, not a guarantee of an individual prediction. The supplied metadata does not specify an explicit model version, so results identify the `Voting Ensemble` and exact model filename and say the version was not specified. The ML team reportedly measured 99.8% classification agreement and maximum probability difference 0.007225 against the Python model during conversion; this Android integration has not independently verified those figures. Cross-runtime numerical equivalence remains pending because reference predictions are not supplied in the workspace.

The Python reference in the repo verifies feature formulas, and the ONNX graph confirms embedded imputation/scaling nodes and NaN sentinel. Android runtime compatibility is not yet established by an actual device inference. Unsupported operators, asset errors, invalid outputs, and concurrent calls fail visibly and leave answers available for retry.
