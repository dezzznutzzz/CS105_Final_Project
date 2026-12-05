# StressLens

StressLens is a proposed educational mobile application for exploring student stress patterns using the `S5_student_stress_level.csv` dataset. Its intended purpose is educational wellness support, not medical diagnosis.

## Technology

- Flutter and Dart
- Planned offline ONNX Runtime for multiclass Low, Moderate, and High stress classification
- Firebase Authentication, Cloud Firestore, and SQLite are future plans only

## Current status

Combined Phase 1 and Phase 1.1 are in progress. The app foundation and minimal StressLens theme-check screen are implemented. Login/signup GUI is pending. The student reports that the Flutter/Android development environment is verified. No backend, database, or model is connected.

## Run locally

Install the Flutter SDK and an available device or emulator, then run:

```sh
flutter pub get
flutter run
```

## Planned work

The phased roadmap is in [docs/PROJECT_PLAN.md](docs/PROJECT_PLAN.md). Offline ONNX integration is planned for a later authorized phase.

## Educational use

This project is for coursework and educational exploration. Stress categories are not a clinical assessment or diagnosis. Follow the instructor's AI-use policy; see [docs/AI_USE_STATEMENT.md](docs/AI_USE_STATEMENT.md).
