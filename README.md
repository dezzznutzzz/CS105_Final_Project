# StressLens

StressLens is an educational student-wellness application for exploring student stress patterns. It provides assessment and reflection tools; it is not a clinical assessment or diagnosis.

## Application

The Flutter app includes Firebase authentication, a student dashboard, assessment and history flows, local ONNX inference, CSV batch prediction, and Light/Dark/System appearance. Phase 10.4 applies the existing StressLens identity to Android launcher and splash resources and visible application names across the existing platform targets. The Android application ID and Firebase configuration are preserved.

The existing Flutter `self_improvement_rounded` mark is reused in the launcher icon and native splash. Phase 10.2 model retraining remains intentionally skipped. See [the development roadmap](docs/PROJECT_PLAN.md), [Phase 10.4 record](docs/phases/PHASE_10_4.md), and [AI-use disclosure](docs/AI_USE_STATEMENT.md).

## Local development

From the project directory, install dependencies with `flutter pub get`. The project owner performs manual Android testing and Git operations.

## Educational use

Stress categories support educational reflection and are not a diagnosis. Follow the instructor's AI-use policy and consult the contribution/AI-use records for attributed assistance.
