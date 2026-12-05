# Phase 3 — Functional Firebase authentication

## Implemented

- Added `google_sign_in 7.2.0` and used the v7 singleton `initialize()` / `authenticate()` API.
- Added authentication and Firestore profile services, a user profile model, an auth-state gate, a Google sign-in button, and a temporary authenticated screen.
- Connected email/password login, account creation, password reset, Google sign-in, sign-out, and persistent auth-state handling.
- Profile documents use `users/{uid}` with `uid`, `fullName`, `email`, `authProvider`, `createdAt`, `updatedAt`, and `lastLoginAt`. Transactions preserve `createdAt` and existing names, update provider metadata, and use server timestamps.
- Added `firestore.rules`: authenticated users can read/create/update only their own validated profile; UID and creation time are immutable; deletes and undefined collections are denied.
- Updated login/signup navigation to hand successful registration to the auth gate. Firestore profile failures are shown as a non-blocking warning without logging or exposing raw exceptions.
- The supplied Google Services JSON includes a matching Android OAuth client, a web OAuth client, and an Android certificate hash. No OAuth IDs or keys are recorded here.

## Verification

- `dart format lib test` passed (18 Dart files checked).
- `flutter analyze` passed with no issues.
- Automated tests, Android build, app launch, and physical-device testing were not run during Phase 3.

## Owner Console actions and limitations

1. In Firebase Console → Authentication → Sign-in method, enable Email/Password and Google; provide a project support email for Google sign-in.
2. Firestore is currently in Test Mode. Open Firestore → Rules, paste `firestore.rules`, and publish it before using real profile data. Test Mode permits unauthenticated access.
3. Confirm the existing Firestore database location; database locations cannot be changed after provisioning.
4. No Firebase Console configuration was changed by AI. Functional authentication depends on the relevant providers being enabled and the rules being published.

The authenticated page is a temporary Phase 3 verification placeholder, not the Phase 4 dashboard.
