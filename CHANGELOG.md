# Changelog

## Phase 7

- Added replaceable prediction-service abstraction and deterministic, offline mock rules with validated simulated class distributions.
- Connected assessment submission to the injected service and added a premium results screen with explicit demo labeling, class distribution, answer observations/summary, wellness guidance, and Home/new-assessment actions.
- Added stale-request protection and kept results local and temporary. No model inference, persistence, tests, app launch, or device checks were performed.
- Phases 6 and 7 are planned to be published together; publication remains pending owner-managed Git operations.

## Phase 5.1

- Added a reduced-motion-aware animated StressLens intro and matching teal Android launch background.
- Redesigned login and signup with original vector wellness artwork, shared visual styling, and staggered entrance animations.
- Added Google sign-in to signup and preserved the existing Firebase auth flows.
- Refined dashboard cards, empty states, reminder, primary-button loading feedback, and Material 3 navigation styling.
- Tightened login/signup spacing, added labeled fields and hint examples, removed arrow icons from the auth buttons, and removed the stray teal illustration dots.
- Added login/signup section headings, softened input backgrounds, and updated primary buttons to the StressLens teal gradient.
- Removed decorative green artwork accents and prevented the auth-loading spinner from appearing between the intro and login/dashboard.
- Restored the original illustration accents, moved auth headings outside any form panel, removed the login subtitle, and held the intro frame until Firebase auth state resolves.
- Added animated signup password checks, confirmation-match feedback, oversized bottom background circles, and the “John Doe” name hint.
# Changelog

## Phase 10.3 — Application-wide dark mode and accessibility

- Added persistent Light, Dark, and System appearance preferences, a premium Profile appearance selector, centralized Material 3 dark colors, and active Android status/navigation bar styling.
- Updated major assessment, result, history/chart, About Model, authentication, profile, navigation, and CSV batch surfaces to follow semantic theme colors; made stress-class and explanation colors theme-aware.
- Added a dark Android night launch background and reduced-motion-aware theme/selection transitions. No model, authentication, storage, sync, or batch prediction behavior was changed.
- Phase 10.2 model retraining is intentionally skipped for this submission because of deadline constraints.

## Phase 10.1 — CSV batch prediction

- Added an offline dashboard entry and four-stage CSV batch workflow with bounded import, schema/range validation, preview, explicit invalid-row skipping, sequential ONNX inference, progress/cancellation, per-row result details, searchable/filterable results, distribution analytics, synthetic template saving, and machine-readable CSV export.
- Kept batch data in memory and outside personal history, dashboard totals, and Firestore. Added `csv` and `file_picker` dependencies. Android device verification remains pending.

## Phase 9.3

- Added sequential ONNX reference-value occlusion for individual assessment explanations and retry/persistence through the existing local record, with owner-scoped explanation-only Firestore updates.
- Added signed percentage-point explanation cards, method details, and simple answer-based supportive suggestions separate from the model.
- Added the Profile-linked About Model screen with verified metadata, limitations, scroll-triggered/reduced-motion-aware presentation, and model card documentation.
- Added owner-supplied, source-attributed training details, soft-voting estimator cards, cross-validation comparison, dataset class/split facts, and exact held-out permutation-importance values.
- No new dependency was added. Formatting and analysis passed; tests, build, launch, device checks, Firestore deployment, and Git operations were not performed.

## Phase 8

- Added local-first, UID-scoped SQLite assessment history with schema versioning, per-user cloud-sync preferences, stable record IDs, and deletion tombstones.
- Added opt-in Firestore synchronization with bounded retry, remote restore, conflict handling, lifecycle/manual sync, and local/cloud status feedback. Local rules remain unpublished pending owner action.
- Connected assessment results, dashboard summaries, history details/deletion, filters, and separate categorical demo/model analytics.
- Added Phase 8 architecture, privacy, Firebase setup, progress, and AI-use records. Formatting and Flutter analysis passed; no tests, build, launch, device checks, Firebase Console changes, or Git operations were performed.

## Phase 6

- Replaced the Assessment placeholder with a five-step student wellness assessment and review flow.
- Added a typed raw `AssessmentInput` model, dataset-key map serialization, centralized format/range validation, and explicit nullable heart-rate/exercise inputs.
- Kept drafts in memory across navigation, added confirmed reset, and kept prediction, persistence, and external transmission out of scope.
- Added dataset and Phase 6 documentation; formatting and Flutter analysis passed. No automated, device, or app-launch checks were run.

## Phase 5.2

- Refined the dashboard hero, overview, recent-activity empty state, and wellness reminder.
- Added a structured Profile screen with cached Firestore profile enrichment and Firebase Auth fallback.
- Added account, security, About, and Privacy information sheets plus a separate confirmed sign-out sheet.
- Added a floating rounded four-destination Material 3 navigation surface and refined Assessment/History placeholders.

## Phase 9.2

- Integrated the provided ONNX artifact through `flutter_onnxruntime` for on-device CPU inference.
- Added the locally inspected named feature input/output contract, Python-matched feature engineering, embedded NaN-sentinel imputer/scaler use, probability checks, and non-simulated result persistence via the existing Phase 8 repository.
- Added the Android model keep rule and model metadata/reference documentation. Dependency resolution, formatting, and static analysis passed; no Android inference is claimed.


## Phase 10.4 — final application branding

- Reused the existing Flutter Material `self_improvement_rounded` logo in high-resolution launcher and splash raster assets; added standard density icons, Android adaptive and monochrome layers, and Android 12+ splash resources.
- Changed visible application names to StressLens on Android and existing iOS, macOS, web, Linux, and Windows display surfaces where present. Android application ID and Firebase settings were preserved.
- Added the `flutter_launcher_icons` dev dependency/config. Dependency resolution passed; generator execution stalled in the current shell, so equivalent Android resources were created and inspected directly. Static analysis/formatting and Android execution remain unverified.
