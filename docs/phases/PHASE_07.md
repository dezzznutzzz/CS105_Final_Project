# Phase 7 — Mock prediction and results

## Objective and architecture

Added a replaceable `PredictionService` interface and injects its implementation at the authenticated application shell. `MainScreen` currently supplies `MockPredictionService`; assessment UI code depends only on the interface. Phase 10 can replace that binding with ONNX-backed inference without coupling the result UI to ONNX.

`PredictionResult` keeps the predicted `StressLevel`, original `AssessmentInput`, completion timestamp, source, model identifier, simulation flag, optional real probability distribution, optional simulated class distribution, optional real confidence, and optional `PredictionFactor` observations. Simulated values and real probability values use separate fields; the result model validates completeness, finite nonnegative values, normalization, and predicted-class agreement. The demo does not include confidence or actual model probabilities.

## Temporary mock behavior

`MockPredictionService` runs locally and deterministically, with no artificial wait or network access. Its explicitly temporary rule points use self-reported sleep, weekly deadlines, screen time, known weekly exercise (unknown is skipped, not substituted), social support, financial worry, caffeine, and enrolled units to select Low, Moderate, or High. Thresholds and class distributions are invented demonstration logic; they are not trained on the dataset, medically validated, or performance metrics. Fixed normalized distributions are labeled simulated and selected so their largest value agrees with the selected class. Remove/replace these rules and simulated distributions when the approved trained model contract is available in Phase 10.

## Submission and results interface

Assessment submission revalidates the complete draft, constructs `AssessmentInput`, prevents duplicate requests, awaits the injected service, and opens a dedicated result route. Failures show a short retryable message without a fallback result. Request generations and active-tab tracking discard stale results after reset, navigation away, or widget disposal.

The results screen includes a persistent demo-mode banner for simulated output, classification card and categorical three-level indicator, simulated class bars, submitted-answer observations, general nonmedical wellness suggestions, a complete answer summary with units and Unknown values, and Back to Home / Take Another Assessment actions. It does not save or transmit results. The result route retains the completed result while displayed; Home statistics and History remain honest empty states.

Result entrances, category emphasis, and distribution bars use Flutter animations and honor reduced-motion settings. No new dependency was added.

## Dataset and missing values

The project owner reports independent verification of the 2,200-row, 14-column dataset, 12 candidate features, target classes, missing counts, and observed ranges through the ChatGPT project environment. The CSV was not available in the local workspace; Codex did not independently inspect it. Final training feature selection, category encoding, feature order, preprocessing, missing-value treatment, rating interpretation, and out-of-range policy are still pending the training team. The mock safely leaves unknown exercise unused; heart rate is not imputed or substituted.

## Files

- Added `lib/models/stress_level.dart`, `prediction_factor.dart`, `prediction_result.dart`.
- Added `lib/core/services/prediction/prediction_service.dart` and `mock_prediction_service.dart`.
- Added `lib/screens/assessment/assessment_result_screen.dart` and `lib/widgets/results/result_components.dart`.
- Updated `lib/screens/assessment/assessment_screen.dart` and `lib/screens/main/main_screen.dart` for submission, injection, request lifecycle, and result navigation.
- Updated dataset, Phase 7, model integration, progress, changelog, contribution, and AI-use records.

## Verification and boundaries

`dart format` completed for the changed Dart files; `flutter analyze` reported no issues. Per the project workflow, no tests, app launch, build, device check, or Git operation were run. Phases 6 and 7 are planned for one GitHub milestone, but publication is not claimed complete.

No ONNX inference, trained probabilities, confidence, preprocessing, Firebase/SQLite result storage, history, analytics, or evaluation metrics are included.

## AI assistance

AI authored the Phase 7 models, service abstraction, deterministic demo service, result UI, assessment integration, and documentation from the supplied project brief. No manual or physical-device verification is claimed.
