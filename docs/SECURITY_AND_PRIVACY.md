# Security and privacy notes

- Every assessment query and Firestore path is scoped to the authenticated Firebase UID. Firestore rules also require ownership of the parent UID and assessment document.
- Assessment data stays in local SQLite unless the signed-in user explicitly enables optional cloud sync. The data sent includes raw answers, classification, source/model metadata, and timestamps.
- SQLite is **not encrypted**. UID scoping is application-level isolation, not encryption at rest. Logging out does not delete local records; signing in with another UID does not expose the previous UID's records through the app.
- Turning cloud sync off stops later sync work but does not remove cloud copies already uploaded. Deleting a cloud-linked local record creates a tombstone until Firestore confirms deletion; failed deletion remains pending for retry.
- Firestore rules are restrictive and deny writes except validated owner profile/assessment operations. The Phase 8 rule changes have not been published or emulator-validated. Do not use unrestricted public rules.
- No administrative credential, service-account key, or password is stored by the Phase 8 implementation.

## Phase 9.3 explanation data

- Explanation method, baseline class/probability, observed and reference values, signed differences, and omitted-feature labels are stored inside the same UID-scoped assessment record as prediction data. The information can include the student's original answers and remains subject to existing local retention/deletion behavior.
- Local SQLite remains unencrypted. Optional Firestore sync includes the explanation only when the existing cloud-sync consent is enabled.
- Updated `firestore.rules` permits only the optional explanation field to change on an existing owner record; prediction inputs/classification remain fixed. The rules have not been deployed or emulator-validated. The project owner must publish the updated rules before cloud retry updates can succeed.
- ONNX inference and occlusion comparisons use the local model/session and do not send requests to an external prediction service.

## Phase 10.1 batch CSV data

- A selected CSV is parsed in memory and limited to 2 MiB/500 data rows. The feature does not save a copy of the imported file or write imported rows to SQLite, personal history, dashboard totals, or Firestore.
- Batch predictions, validation issues, and raw fields are held by the active batch route only. Signing out or changing the authenticated UID removes the batch route; leaving the results route clears its in-memory batch data.
- Baseline predictions reuse the local ONNX session. No external inference endpoint, cloud upload, or automatic per-row explanation is used.
- Export includes row ID, row number, status, predicted class/probabilities, error, model identifier, and prediction timestamp; it omits original assessment answers. Formula-like user-controlled text is prefixed before CSV encoding.
- The user selects a save destination through the Android document picker. An exported file may still contain row identifiers and predictions, so the user must handle it responsibly. Unexported in-memory results require confirmation before leaving.
- The synthetic template contains no personal records. The target `stress_level` is ignored and not retained as an input value.
