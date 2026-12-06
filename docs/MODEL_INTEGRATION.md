# Prediction model integration

## Active implementation

The assessment shell injects `OnnxPredictionService`, which uses `flutter_onnxruntime` 1.10.0 / ONNX Runtime 1.28.0 on CPU. One lazy session is reused; inference is local and there is no network prediction fallback. The deterministic `MockPredictionService` remains in the source only for explicitly selected development use and is not wired into the app.

Model assets are `assets/models/stress_model_final.onnx` and `assets/models/model_metadata_final.json`. The accompanying feature-engineering reference is present at `assets/models/ml_utils_final.py` (the Phase 9.2 brief named a `docs/model_reference/` path, which is absent from the workspace).

## Inspected model contract

The ONNX protobuf was inspected locally without modifying the binary. It contains 14 named `tensor(float)` inputs; each is shaped `[dynamic_batch, 1]`, and the app submits one `[1, 1]` tensor per feature. Outputs are `label` (`tensor(string)`, one label for the batch) and `probabilities` (`tensor(float)`, three class values). The embedded class strings and metadata class order are High, Low, Moderate. Runtime initialization also verifies input/output names, types, and compatible shapes before inference.

The graph contains `ai.onnx.ml` Imputer and Scaler nodes plus classifier/voting operators. The Imputer's missing-value sentinel is NaN and its fitted imputation values are embedded in the graph; the Scaler's offset/scale values are embedded too. Dart therefore passes NaN for missing resting heart rate and weekly exercise and does not duplicate preprocessing. The graph confirms these operations, but the workspace does not contain the original fitted Python pipeline needed to independently establish the imputation statistic and scaler fit procedure. The model metadata filename already matches `stress_model_final.onnx`.

## Feature engineering and result handling

`FeatureEngineeringService` mirrors `assets/models/ml_utils_final.py::add_features`: `max(0, 7 - sleep_hours)`, deadlines per unit (NaN when units are zero, matching the Python zero-to-NaN behavior), financial worry minus social support, and deadlines multiplied by sleep deficit. Age and sex remain in the assessment input, record, and review, but are omitted from the selected model features.

The prediction service validates one supported output label, three finite probabilities in [0, 1], sum within 0.001 of one, and agreement between the model label and its probability maximum. It maps by the metadata's High/Low/Moderate order into the app's stress enum and stores the original 12 answers, actual probability map, `onnx` source, `isSimulated: false`, UTC timestamp, and model/file identifier. Result observations remain separate from model explanations.

## Reported model metrics and limitations

The supplied metadata reports accuracy 69.77%, macro precision 69.92%, macro recall 70.85%, macro F1 70.29%, and macro ROC-AUC 0.8700. These are original model evaluation metrics, not the probability that an individual prediction is correct. The application displays model version 1.0.8 as the project's requested app version; the supplied metadata itself has no version field. The ML team reportedly measured 99.8% classification agreement and maximum probability difference 0.007225 against the Python model during conversion; these are team-reported figures, not independently reproduced here. Cross-runtime numerical equivalence remains unverified because reference prediction vectors are not supplied.

The Python reference verifies feature formulas, and the ONNX graph confirms embedded imputation/scaling nodes and NaN sentinel. The project owner reports successful Android scenarios for Low, Moderate, and High. Those scenarios do not verify numerical equivalence, missing-input behavior, or full offline operation. Unsupported operators, asset errors, invalid outputs, and concurrent calls fail visibly and leave answers available for retry.

## Phase 9.3 explanations and model card

- Newly generated ONNX assessments run one baseline inference followed by sequential single-feature reference-value occlusion for the ten original numeric model inputs. Each scenario rebuilds all engineered values. The four derived variables, age, and sex are not independently occluded.
- Contribution is baseline probability for the original winning class minus the modified-input probability for that same class. Signed results are shown in percentage points and sorted by absolute difference. Missing original values or reference entries are listed as omitted.
- `model_metadata_final.json` provides the values under `reference_values`; the artifact does not state their statistical derivation. They are comparison anchors, never health targets. The owner supplied verified global permutation-importance values and method from the training notebook; see `MODEL_CARD.md`.
- Explanations and unavailable states are serialized inside the existing record JSON. Older SQLite/Firestore records without the optional key remain readable. SQLite needs no schema migration. Retry writes the explanation-only local update; with sync consent, Firestore sync updates only that nested field under revised owner-scoped rules.
- The result screen clearly separates model sensitivity estimates from the app's simple answer-based wellness suggestions. Suggestion source review is pending; no research citations are claimed.
- The About Model screen uses viewport-aware, one-time section reveals, reduced-motion handling, count-up dataset facts, algorithm cards, soft-voting flow, model comparison, performance rings/bars, permutation-importance bars, and progressively revealed pipeline steps. Supplementary training details are kept separate from runtime metadata and attributed to the project owner, who reports inspection of the final ML notebook and dataset. They were not independently inspected in this workspace.
- See [`MODEL_CARD.md`](MODEL_CARD.md) and [`phases/PHASE_09_3.md`](phases/PHASE_09_3.md) for details and limitations.

## Owner-supplied training information

The project owner supplied training details after the ML team inspected `stress_level_model_final_main.ipynb`, its saved outputs, `S5_student_stress_level.csv`, and the final metadata. The notebook/CSV are not present locally. The typed Flutter constants `ModelTrainingInfo` include dataset counts/class shares, split and tuning, soft-voting estimators/configurations, tuned cross-validation comparisons, and held-out permutation importance. This information does not alter the ONNX runtime contract or source metadata JSON.
