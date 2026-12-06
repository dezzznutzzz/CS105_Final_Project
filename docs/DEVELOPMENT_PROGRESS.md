# Development progress

## Current phase

Phase 10.4 — Final application branding.

## Completed

- Phases 1–5.2 provide the foundation, authentication, Firebase setup, dashboard, profile, and navigation.
- Phase 6 provides the five-step in-memory assessment, typed raw input, validation, review/edit flow, and nullable unknown values.
- Phase 7 adds an injected mock prediction service, validated result model, and dedicated simulated-results interface. Phase 8 now persists completed records without changing the simulated status.
- Phase 9.2 adds a CPU ONNX Runtime service and selected-feature engineering for the supplied Voting Ensemble. The active assessment flow now uses local ONNX inference; mock inference is no longer an active fallback.
- The project owner reports external verification of the dataset in the ChatGPT project environment. The CSV is not local and Codex did not inspect it.
- Phase 7 Dart formatting completed and Flutter analysis reported no issues.

## Owner actions / outstanding

- The project owner will perform physical Android review. No app launch, build, automated test, emulator/device check, Firebase Console change, or Git operation was performed for Phase 7.
- Phase 9.3 now provides per-assessment reference-value occlusion explanations; see the Phase 9.3 record below for its limits and verification status.
- Phases 6 and 7 are planned for one GitHub milestone; it has not been published or marked complete.
- The model contract is taken from the supplied artifact/metadata. Cross-runtime equivalence and Android device compatibility remain owner verification items.

## Phase 9.3 implementation record

- Added real ONNX reference-value occlusion, saved per-result explanation data, result explanation cards, answer-based general suggestions, About Model profile navigation/screen, viewport-aware animations, and model/privacy documentation.
- Project-owner-reported Android Low, Moderate, and High scenarios are recorded as reports. They are not claimed as Codex verification of numerical equivalence or missing-value behavior.
- Static analysis and formatting passed. Tests, build, app launch, device checks, Firestore rule deployment, and Git operations were not performed.
- Remaining evidence gaps: reference-value derivation, wellness-suggestion source review, reproducible ONNX equivalence, and Android verification of Phase 9.3 UI/explanations.

## Phase 9.3 supplementary training information

- The project owner supplied additional verified details after the ML team inspected the final training notebook, saved outputs, dataset, and deployment metadata. The notebook and CSV are not present locally; AI did not claim to inspect them.
- Added typed `ModelTrainingInfo` data and About Model presentation for dataset distribution, stratified split/tuning, soft-voting configuration, cross-validation comparisons, and held-out permutation importance.
- The remaining evidence gaps are reference-value derivation, wellness-suggestion source review, reproducible ONNX equivalence, and Android verification of Phase 9.3 UI/explanations.

## Phase 8 implementation record

- Added versioned SQLite storage for raw assessment inputs and prediction records, keyed by authenticated UID and stable assessment ID. Added per-user cloud-sync preference storage; SQLite is not encrypted.
- Added an assessment repository that saves locally first, scopes all reads/writes to the signed-in UID, restores remote records only when opted in, handles bounded retries, keeps cloud deletion tombstones, and does not overwrite same-ID conflicts.
- Added optional sync consent UI, manual/lifecycle sync, history filters and details, separated demo/model analytics charts, record deletion, and dashboard values sourced from local history.
- Updated `firestore.rules` for the owner-only assessment subcollection. Rules were not deployed or emulator-validated. The owner must publish them in Firebase Console before cloud sync can be verified.
- `dart format lib` and `flutter analyze` passed. No automated tests, build, app launch, emulator/physical-device test, Firebase Console changes, or Git operations were performed.
- Physical layout, local database behavior on device, offline/online recovery, sync consent, cross-account isolation, deletion retry, and Firestore rules remain owner verification items. Phase 8 acceptance is pending.

## Phase 9.2 implementation record

- Inspected `assets/models/stress_model_final.onnx`, `assets/models/model_metadata_final.json`, and the available `assets/models/ml_utils_final.py` reference. The brief's `docs/model_reference/ml_utils_final.py` path does not exist in this workspace.
- Added `flutter_onnxruntime` 1.10.0 (ONNX Runtime 1.28.0), bundled only the ONNX and JSON metadata assets, and added the plugin's Android ProGuard keep rule. No Android SDK, Gradle, or app launch/device check was run.
- Verified the ONNX protobuf contract locally: 14 named float feature tensors shaped `[dynamic_batch, 1]`; outputs `label` (string) and `probabilities` (float, 3 classes); class order High, Low, Moderate. App initialization additionally validates runtime I/O metadata.
- Confirmed graph Imputer uses NaN as missing sentinel and embeds fitted values; Scaler is also embedded. Dart feature engineering mirrors the Python source and does not impute or scale.
- The metadata reports 69.77% accuracy and 70.29% macro F1. Conversion agreement/difference are ML-team reported only, not independently verified. No reference prediction vectors are present.
- `dart format lib` and `flutter analyze` results are recorded in `docs/TESTING.md`. Automated tests, build, app launch, device checks, Firebase changes, and Git operations were not performed. Android inference and numerical equivalence remain pending owner testing.

## Phase 10.1 — CSV batch prediction

AI authored the local CSV import/parser/validator, synthetic template and CSV export, route-only batch models/results, sequential baseline-only ONNX batch service with a shared-session lock and cooperative cancellation, dashboard entry card, four-stage import/preview/process/results UI, analytics/search/filters/details, and the requested documentation. Added `csv 8.0.0` and `file_picker 13.4.1`; `flutter pub get` passed. `dart format` passed for changed Dart files and `flutter analyze --no-pub` passed with no issues. Automated tests were explicitly not run. No APK build, app launch, emulator/device inspection, or physical-phone check was performed. The project owner must verify actual picker/save, model inference, cancellation, edge-case CSV validation, results/export, and small-screen behavior on Android. No owner-authored code contribution or completed test is claimed.


## Phase 10.3 — dark mode and accessibility

Added Material 3 light/dark palettes, device-local Light/Dark/System preference, startup loading, Profile appearance selection, and theme-aware application surfaces and stress/chart semantics. Android status/navigation bars and a night launch color now follow the selected/system theme. Phase 10.2 retraining was intentionally skipped because of submission deadline constraints. dart format lib and lutter analyze --no-pub passed. Tests, build, app launch, and device checks were not run; Android acceptance remains owner work. Limitations and checklist: docs/THEME_AND_ACCESSIBILITY.md.


## Phase 10.4 implementation record

- Reused the existing wellness Material icon for high-resolution launcher, adaptive, monochrome, and native splash art. Updated Android name resources and visible platform labels; Android application ID remains `com.example.final_project`.
- Added separate light/dark Android 12+ splash themes and logo-backed pre-12 launch layers that match the existing intro colors. The animated Flutter intro and tagline are unchanged.
- `flutter pub get`, `dart format lib` (83 files, 0 changed), and `flutter analyze --no-pub` passed. Launcher-generator execution stalled without output; assets/resources were generated directly. No tests, build, app launch, or device check was done.
- Android visual acceptance remains with the project owner. Phase 11 has not started.
