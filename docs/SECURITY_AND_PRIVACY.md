# Security and privacy notes

- Every assessment query and Firestore path is scoped to the authenticated Firebase UID. Firestore rules also require ownership of the parent UID and assessment document.
- Assessment data stays in local SQLite unless the signed-in user explicitly enables optional cloud sync. The data sent includes raw answers, classification, source/model metadata, and timestamps.
- SQLite is **not encrypted**. UID scoping is application-level isolation, not encryption at rest. Logging out does not delete local records; signing in with another UID does not expose the previous UID's records through the app.
- Turning cloud sync off stops later sync work but does not remove cloud copies already uploaded. Deleting a cloud-linked local record creates a tombstone until Firestore confirms deletion; failed deletion remains pending for retry.
- Firestore rules are restrictive and deny writes except validated owner profile/assessment operations. The Phase 8 rule changes have not been published or emulator-validated. Do not use unrestricted public rules.
- No administrative credential, service-account key, or password is stored by the Phase 8 implementation.
