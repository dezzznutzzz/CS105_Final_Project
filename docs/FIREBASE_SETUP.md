# Firebase setup

StressLens uses the existing Firebase project configured for Android. Firebase Authentication and Firestore profile services were configured in earlier phases.

## Phase 8 assessment history

Assessment documents use `users/{uid}/assessments/{assessmentId}`. Before using optional cloud history sync, the project owner must open **Firebase Console → Firestore Database → Rules**, replace the rules with the reviewed contents of the repository's `firestore.rules`, and publish them. Do not enable public access or loosen the owner checks.

The current client requires the signed-in Firebase UID to match the requested account. Firestore sync is optional and remains off until the user enables it in History. No service-account key or admin credential belongs in this Flutter project.

The rules were edited locally but not published or emulator-validated during Phase 8. Treat cloud sync as unverified until the owner publishes the rules and checks the app on their Android phone.
