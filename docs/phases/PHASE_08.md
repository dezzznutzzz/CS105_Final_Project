# Phase 8 — Offline assessment history, cloud synchronization, and analytics

## Implemented

- Added `sqflite`, `path`, and `fl_chart` for on-device history, path handling, and analytics charts.
- Added a versioned, UID-scoped SQLite store for assessment records and per-user sync preferences. Stored records include stable IDs, raw answers, result/source metadata, simulation status, UTC timestamps, schema version, and sync/tombstone state.
- Added `AssessmentRepository` for local-first saves, scoped reads, optional Firestore restore/upload, bounded retry, manual/lifecycle sync, and deletion tombstones. Cloud sync is disabled by default and can be enabled with explicit consent.
- Added Firestore rules for immutable owner-only assessment documents under `users/{uid}/assessments/{assessmentId}`. These local rules have not been published or emulator-validated.
- Added History filters, record details, local/cloud deletion handling, separate demo/model activity charts, and dashboard totals/latest/recent records backed by local history.
- Kept mock results visibly separate from model results. Analytics show ordinal categories and categorical counts only; they do not produce a numeric stress score.

## Privacy and limitations

- SQLite is not encrypted. Records remain on the device under their original UID after logout and are not shown through a different signed-in UID.
- Cloud sync sends raw assessment answers and results to the owner's Firestore account only after the user opts in. Disabling sync stops new sync work after an in-progress request settles; existing cloud copies are not removed.
- Firestore access depends on the owner publishing the updated `firestore.rules` in Firebase Console. Cloud sync is unverified until then.
- No app/device launch, automated test, build, Firebase Console operation, or Git operation was performed. The owner is responsible for Android acceptance testing.
- Phase 8 acceptance remains pending physical-device review and Firebase rules publication/verification.
