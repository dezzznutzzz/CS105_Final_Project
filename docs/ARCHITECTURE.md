# Architecture

## Current application structure

```text
lib/
  main.dart                 # initialization and runApp only
  app.dart                  # root widget and MaterialApp
  core/theme/               # centralized palette and ThemeData
  core/constants/           # shared application constants
  core/routes/              # route names/navigation policy
  core/services/             # Firebase and SQLite adapters
  core/repositories/         # assessment persistence/sync coordination
  models/                    # auth, assessment, and prediction records
  screens/                   # modular app screens
  widgets/                   # reusable feature presentation
```

Keep the architecture proportionate. Screen state and form controllers belong to their owning screens; repositories coordinate persistence and services adapt external stores. Reusable widgets encapsulate presentation.

## Planned boundaries

Firebase Authentication and Cloud Firestore are isolated in services. SQLite is the local source of truth for completed assessments; `AssessmentRepository` scopes records and sync preferences by authenticated UID and coordinates optional cloud copies. `OnnxPredictionService` composes a reusable local runtime session with separate feature engineering and validated model metadata; results continue through the existing local-first repository. Cloudinary and image storage are excluded.

## Initialization and presentation boundaries

`main.dart` contains Flutter/Firebase initialization and `runApp`; `app.dart` owns `StressLensApp`, `MaterialApp`, routes, and application-level configuration. Colors and Material 3 styling are centralized under `core/theme/`.

## Phase 8 persistence and analytics

- SQLite database `stresslens_history.db` stores versioned, UID-keyed assessment records and per-user sync preferences. Queries are parameterized and never load another UID's rows through the repository.
- Records retain raw answers, classification, source/model identifier, simulation flag, and UTC completion time. Stable IDs are reused for Firestore documents at `users/{uid}/assessments/{assessmentId}`.
- Local history is available without network or cloud consent. Firebase sync is opt-in; successful local save precedes upload. Uploads are marked synced only after Firestore acknowledges them.
- Remote records are immutable. Same-ID content conflicts are reported as failures rather than overwritten. Local deletions of cloud-linked records remain tombstones until remote deletion succeeds.
- SQLite is **not encrypted**. UID scoping provides account-level query isolation, not encryption at rest. Logout retains records under their original UID on the device.
- Previously stored Phase 7 records remain simulated. History and analytics separate those demo records from new ONNX model results.

## Phase 9.2 local ONNX inference

- `PredictionService` is bound to `OnnxPredictionService`; the mock service is no longer active in the authenticated app.
- `OnnxModelService` loads the bundled model once, validates model I/O metadata, submits 14 named float tensors individually, and disposes per-run tensors and outputs.
- `FeatureEngineeringService` reproduces the provided Python formulas and passes missing heart-rate/exercise as NaN for the model's embedded median imputer. The ONNX graph owns imputation and scaling.
- The original 12 assessment fields (including age and sex) remain in result and history records; the model receives only the 14 selected numeric/engineered features.
- Android runtime inference, operator compatibility on target devices, and cross-runtime numerical equivalence remain unverified until owner testing.

## Phase 9.3 explanation and model-information flow

- `PredictionExplanationService` reuses `OnnxModelService` after the baseline run and evaluates one original numeric feature per sequential ONNX run. `FeatureEngineeringService` rebuilds the dependent feature map for each changed assessment. It excludes age, sex, engineered inputs as independent factors, and null original measurements.
- `PredictionResult.modelExplanation` is optional and serialized in the record JSON alongside (not in place of) submitted-answer observations. Older records parse with a null explanation. SQLite schema remains unchanged.
- Retry updates only the model explanation in local history. With sync consent, the repository syncs that explanation field to the owner’s Firestore record. `firestore.rules` validates the explanation structure and allows no other content update to an existing assessment. The owner must publish and verify the rules.
- `AboutModelScreen` owns the model explainer presentation. `RevealOnScroll` uses the screen's scroll controller, one-time viewport checks, and reduced-motion preference. No animation package was added.
- `ModelTrainingInfo` is a typed, supplementary constant model for notebook/dataset facts supplied by the project owner after ML-team inspection. Runtime inference contracts and evaluation metrics continue to come from `model_metadata_final.json`; the ONNX model and source metadata JSON are unchanged. `assets/models/ml_utils_final.py` is not listed as a Flutter asset.

## Phase 10.1 CSV batch flow

- Dashboard launches a full-screen batch route without changing bottom navigation.
- `CsvImportService` selects and decodes bounded CSV files, normalizes and checks headers, and creates immutable row inputs with row-level issues.
- `BatchPredictionService` holds an `OnnxPredictionService` batch token, warms the shared session once, then performs sequential baseline-only inference. The token prevents personal assessment or explanation inference from overlapping the batch.
- Batch result models and screens remain route-memory-only. They do not use `AssessmentRepository`, SQLite, dashboard aggregates, or Firestore.
- `CsvExportService` saves templates/results through the platform document picker and CSV encoder. Result exports omit submitted assessment answers.
- `AssessmentInput.age` and `sex` are nullable contextual fields so batch imports do not fabricate them. Personal assessment still supplies both; model feature engineering excludes them.
- The schema, validation, inference, result, and export contract is detailed in `docs/BATCH_PREDICTION.md`.

## Phase 10.3 appearance preferences

- `main.dart` initializes Firebase as before, loads the device-local `ThemeMode`, and launches `StressLensApp`; `app.dart` owns `MaterialApp`, both theme definitions, the animated theme transition, and the `ThemeControllerScope`.
- `ThemePreferenceService` reads/writes the `appearance_theme_mode` SharedPreferences value. `ThemeController` updates the in-memory mode immediately and persists it; failures retain the current in-memory choice and loading falls back to System.
- `AppTheme` and `StressLensThemeExtension` centralize Material 3 colors, surfaces, status/chart colors, contribution indicators, and themed stress classes. Profile Appearance selects Light, Dark, or System without adding a navigation tab.
- Appearance remains device-local and is not stored in Firebase/Firestore. See `docs/THEME_AND_ACCESSIBILITY.md` for coverage and known limitations.
