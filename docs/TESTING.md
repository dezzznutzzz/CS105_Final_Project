# Testing and verification

## Environment inspection

- Student-reported regular VS Code terminal verification: Flutter 3.44.7 stable, Dart 3.12.2 stable, Android SDK 36.0.0, Java 21.0.5, Windows 11, Flutter at `C:\flutter`; Android SDK licenses accepted.
- Codex shell: formatting and `flutter analyze` commands ran successfully. Version/device discovery from earlier attempts remains unavailable in the Codex shell.
- Android emulator/connected device: not reported; run `flutter devices` in VS Code when ready.
- `dart format lib test`: passed; 6 files checked, 0 changed.
- `flutter analyze`: passed; no issues found.
- `flutter test`: passed; 1 foundation widget test verifies app title, tagline, initial screen, wellness icon, and Material 3.
- Manual UI acceptance: not run.

## Phase 1 acceptance checklist

- [x] `dart format lib test`.
- [x] `flutter analyze`.
- [x] Foundation widget test; authentication widget tests remain pending with the authentication GUI.
- [ ] Check navigation, required fields, email format, signup password length and confirmation, and independent visibility toggles.
- [ ] Inspect controller disposal and verify passwords are neither stored nor logged.
- [ ] Inspect keyboard behavior, scrolling, small-screen layout, accessibility, and contrast on an emulator/device.
- [x] Inspect `main.dart` architecture: it contains only imports, `main`, binding initialization, and `runApp`.
- [ ] Inspect documentation updates.

Record command output and device details only after executing each check.

## VS Code terminal diagnostics (if needed)

Environment versions and license acceptance are already reported as verified. Run this from the project directory to capture current device availability and diagnostics if needed:

```powershell
$env:Path -split ';' | Where-Object { $_ -match 'flutter|dart' }
Get-Command flutter,dart -All
flutter --version
dart --version
flutter doctor -v
flutter devices
```

If a Flutter command remains stuck, run `flutter doctor -v` and share the last printed line; do not reinstall or change global settings until the cause is known.

## Authentication GUI update

- dart format lib test: passed after auth GUI changes (12 files checked).
- flutter analyze: passed with no issues.
- Widget test expectation now targets the login screen; test was not run after this change.
- Application/device testing is left to the project owner as requested.

Phase 2 configuration verification: `dart format lib` passed (11 files, 0 changed); `flutter analyze` passed. `:app:processDebugGoogleServices` succeeded and processed the matching JSON. Full `flutter build apk --debug` was stopped after over 150 seconds without further output. Gradle emitted existing AGP 9/Kotlin compatibility deprecation warnings. No app launch or device checks were performed.

Phase 3: `dart format lib test` passed (18 files); `flutter analyze` passed. No automated tests, Android build, app launch, or device tests were run. Firestore rules require owner publication in Firebase Console.

## Phase 8 verification

- `dart format lib`: passed; no unformatted Dart files remain.
- `flutter analyze`: passed with no issues.
- Automated tests, build, app launch, emulator/device checks, Firebase rules deployment, and Git operations were not performed. Android behavior and Firestore sync remain for owner verification after publishing `firestore.rules`.
- Recommended owner acceptance: create records offline and verify local save; verify UID separation across sign-out/sign-in; opt in and publish rules, then check pending/synced status; test disabling sync, retry, deletion/tombstone retry, filtering/charts, and dashboard totals on Android.

## Phase 9.2 verification

- `flutter pub get`: passed; resolved `flutter_onnxruntime` 1.10.0 and the existing dependency set.
- `dart format lib`: passed; 59 Dart files checked, 0 changed on final run.
- `flutter analyze`: passed with no issues after removing the integration lint warning.
- No automated tests, build, app launch, device check, or Android inference was run as requested.
- Owner Android checklist: complete an assessment with both optional inputs present and missing; confirm actual label/probabilities and no demo banner; verify age/sex remain visible in review/history but do not affect model inputs; retry after disabling/unavailable model assets; confirm local save and later optional Firestore sync.

## Phase 9.3 verification

- `dart format lib`: passed; all 67 Dart files checked, 0 changed on final run after the supplementary model-info update.
- `flutter analyze`: passed with no issues after the supplementary model-info update.
- Automated tests were not run as explicitly requested. No build, launch, emulator/device check, or physical-phone verification was performed in this session.
- The project owner reports physical Android scenarios for Low, Moderate, and High from Phase 9.2; they do not verify Phase 9.3 explanation values or UI behavior.
- Manual checks: review all ten individual comparisons; check fixed predicted-class basis, percentage-point sign, omitted heart-rate/exercise handling, retry, local history persistence, Firestore explanation update after publishing rules, offline operation, scroll-triggered motion, reduced motion, text scaling, and small Android screens.
- The project owner supplied the training facts after ML-team inspection of notebook/dataset artifacts; those files were not locally available, so no local artifact validation or claim of assistant inspection is made. The Python helper is under `assets/models/` but is not listed in `pubspec.yaml` assets.

## Phase 10.1 verification — CSV batch prediction

- `flutter pub get`: passed; added `csv` and `file_picker` dependencies.
- `dart format lib test`: passed; 78 files checked, 0 changed on the final formatting pass.
- `flutter analyze --no-pub`: passed with no issues.
- Automated tests, app launch, Android build, and device checks were not run. The project owner will test on a physical Android phone.
- Manual acceptance checklist: download and use the CSV template; import valid rows and files with malformed headers, values, quotes, and size/row-limit violations; confirm missing heart-rate/exercise values are accepted while target/protected fields are ignored; verify review/skip-invalid confirmation; process a mixed batch and confirm inference failures do not stop later rows; check progress and cancellation; filter/search result classes and inspect probabilities; export and verify the exported file contains no submitted feature values; sign out/change account and confirm batch data is cleared.

## Phase 10.3 verification — dark theme and accessibility

- `flutter pub get`: passed after adding `shared_preferences 2.5.6`.
- `dart format lib test`: passed; 84 Dart files checked.
- `flutter analyze --no-pub`: passed with no issues.
- Automated tests, APK build, app launch, emulator/device checks, and physical-phone verification were not run as requested. Full WCAG conformance was not measured and is not claimed.
- Manual Android acceptance: confirm saved Light/Dark/System selection after force-stop/restart and sign-out; ensure System follows Android setting changes; inspect both status/navigation bars and native splash/keyboard; check profile selector on narrow width and large text; inspect auth, five assessment steps, dialogs, results, history/detail, charts, About Model, batch import/results and system picker; verify stress labels remain visible without color; enable Android Remove animations and review key transitions; check contrast/readability and overflow at increased system font sizes.



## Phase 10.4 verification

- `flutter pub get` passed and resolved `flutter_launcher_icons 0.14.4`.
- The configured `dart run flutter_launcher_icons` and `flutter pub run flutter_launcher_icons` commands were attempted but stalled without output. The Android launcher/splash resources were generated from the logo sources with Windows drawing tools and visually inspected.
- `dart format lib` passed (83 files, 0 changed); `flutter analyze --no-pub` passed with no issues.
- Automated tests, Android build, app launch, Android device/emulator checks, and Git operations were not run.
- Owner Android checklist: confirm StressLens label and icon in launcher/app info/recent apps; inspect adaptive circle/square and themed icon where supported; inspect splash on API <31 and API 31+ under light and dark system appearance; confirm transition into the existing Flutter intro.
