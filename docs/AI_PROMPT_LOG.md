# AI prompt log

## Phase 1

- **User prompt:** Requested Phase 1 of the project brief in the existing `final_project` workspace.
- **Assistance:** Workspace inspection, project guidance/documentation scaffolding, and an implementation learning guide in the completion report.
- **Code generation scope:** No assessed authentication UI or application feature code was generated.
- **Follow-up prompt:** Authorized completing combined Phase 1 and 1.1 in-session, required a permanent student-only Git history rule, SDK diagnostics, implementation guidance, testing assistance, and updated documentation while keeping Firebase, ONNX, and Cloudinary out of scope.
- **Follow-up assistance:** Inspected Phase 1.1 instructions and docs, checked Flutter/Dart command resolution and attempted timed SDK/device checks, updated Git policy and progress/testing/AI-use records. No feature implementation was generated.
- **Continuation prompt:** Supplied verified-environment details and requested practical implementation, testing/debugging, and updated records while preserving the instructor's AI-use scope and permanent student-only Git operations.
- **Continuation assistance:** Recorded the environment as student-reported (the Codex shell still cannot complete Flutter invocations), reviewed current implementation status, and prepared file-specific implementation direction. No assessed Flutter application code or test results were generated.
- **Phase 1.1 foundation request:** Authorized edits to the five application foundation files, counter removal, theme setup, and verification.
- **Assistance/code authored:** Implemented the app entrypoint/root, minimal branded foundation screen, centralized palette, Material 3 theme, and app-name/tagline constants. Ran formatting, library analysis, whole-project analysis, and widget tests; results are recorded in `docs/TESTING.md`. The existing widget test remains unchanged because test files were outside the requested edit scope.

- **Workflow update and Phase 1 continuation:** Revised `AGENTS.md` for related-file fixes and practical debugging. Replaced the stale counter test with a foundation test; formatting, analysis, and tests passed. Authentication implementation remains student-authored under the course AI-use requirement.

- **Phase 1 authentication GUI request:** AI created reusable branding, auth input/button widgets, login/signup screens, named routes, local validation, visibility toggles, and controller disposal. Updated app.dart to start at login and updated the existing login-screen widget test expectation. Ran formatting and static analysis; did not launch the app or run tests.

Phase 2: Added the requested Firebase Flutter packages. Firebase CLI discovery was blocked by sandbox permission to the user-level config file; FlutterFire CLI activation stalled in the shell and was stopped. Waiting for project owner to run Firebase login/project-list commands and provide the project ID.
Phase 2: Installed `firebase_core`, `firebase_auth`, and `cloud_firestore`; inspected the local Google Services JSON for project/app/package identifiers; configured the Google Services Gradle plugin and Android-only Firebase initialization; revised the phase roadmap and Git push milestone. Formatting and analysis passed; Android debug build stalled and was stopped. No device checks or Git operations were performed.
Phase 2 continuation: Inspected the supplied local JSON only for project ID, Firebase Android app ID, and package name. Confirmed project/package match, configured Google Services plugin and Android-only Firebase init, and revised Phase roadmap/push milestone. `:app:processDebugGoogleServices` passed; full APK build was stopped after no output for over 150 seconds. Formatting and analysis passed; no device checks or Git operations.
Phase 3: Added Google Sign-In 7.2.0, modular Firebase auth/profile services, user model, auth gate, authenticated placeholder, password reset, email/Google auth UI wiring, logout, and user-scoped Firestore rules. Detected and corrected the extra-space `google-services .json` filename; confirmed matching Android OAuth, web OAuth, and certificate-hash metadata without exposing identifiers. Formatting and analysis passed. No app/device testing, Console publication, or Git commands.

Phase 4: Added the authenticated four-destination navigation shell, wellness dashboard, honest empty states, assessment/history placeholders, and profile with sign-out. Formatting and Flutter analysis passed; no app launch, automated test, device test, or Git operation.

Phase 5.1: Following the project owner's selected visual reference and wellness design direction, added the animated auth intro, reduced-motion handling, original Flutter-drawn artwork, redesigned login/signup screens, signup Google action, staggered entrances, dashboard refinements, shared Material styling, and matching Android launch color. `dart format lib test` and `flutter analyze` passed. No automated tests, app launch/build, device testing, Firebase Console changes, or Git operations.
