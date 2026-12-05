# Phase 2 — Firebase configuration

## Implemented

- Added `firebase_core`, `firebase_auth`, and `cloud_firestore` Flutter dependencies.
- Configured Google Services Gradle plugin 4.6.0 in the Kotlin DSL settings and app module.
- Initialized Firebase for Android in initialization-only `lib/main.dart`, using the native Google Services configuration.
- Detected Firebase project ID `cs105-finalproject`; Android package `com.example.final_project` matched the registered client.
- During Phase 3 follow-up, corrected the supplied config filename from `google-services .json` to `google-services.json` without changing its contents.

## Verification and outstanding items

- Dart formatting and Flutter static analysis passed during Phase 2.
- The Google Services resource-processing Gradle task passed at the time; full APK compilation was not completed.
- Email/Password and Google providers, Firestore database location, and Firestore security rules require owner Console actions. See Phase 3 notes and `firestore.rules`.
- No device launch or Firebase Console changes were performed by AI.
