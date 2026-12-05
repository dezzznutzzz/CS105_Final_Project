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

Firebase Authentication and Cloud Firestore are isolated in services. SQLite is the local source of truth for completed assessments; `AssessmentRepository` scopes records and sync preferences by authenticated UID and coordinates optional cloud copies. Prediction remains behind a service abstraction. ONNX inference is not integrated. Cloudinary and image storage are excluded.

## Initialization and presentation boundaries

`main.dart` contains Flutter/Firebase initialization and `runApp`; `app.dart` owns `StressLensApp`, `MaterialApp`, routes, and application-level configuration. Colors and Material 3 styling are centralized under `core/theme/`.

## Phase 8 persistence and analytics

- SQLite database `stresslens_history.db` stores versioned, UID-keyed assessment records and per-user sync preferences. Queries are parameterized and never load another UID's rows through the repository.
- Records retain raw answers, classification, source/model identifier, simulation flag, and UTC completion time. Stable IDs are reused for Firestore documents at `users/{uid}/assessments/{assessmentId}`.
- Local history is available without network or cloud consent. Firebase sync is opt-in; successful local save precedes upload. Uploads are marked synced only after Firestore acknowledges them.
- Remote records are immutable. Same-ID content conflicts are reported as failures rather than overwritten. Local deletions of cloud-linked records remain tombstones until remote deletion succeeds.
- SQLite is **not encrypted**. UID scoping provides account-level query isolation, not encryption at rest. Logout retains records under their original UID on the device.
- The current Phase 7 prediction service is simulated. History and analytics separate demo records from model records and do not imply real model inference.
