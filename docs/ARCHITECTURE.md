# Architecture

## Phase 1 target structure

```text
lib/
  main.dart                 # initialization and runApp only
  app.dart                  # root widget and MaterialApp
  core/theme/               # centralized palette and ThemeData
  core/constants/           # small shared constants, if needed
  core/routes/              # route names/navigation policy, if useful
  screens/auth/             # login and signup screens
  widgets/                  # reusable branding, fields, and buttons
```

Keep the current phase proportionate; do not create empty service or repository layers. Screen state and form controllers belong to their owning screens. Reusable widgets should encapsulate repeated presentation, not authentication behavior.

## Planned boundaries

Future Firebase Authentication and Cloud Firestore access should be isolated from screen presentation. SQLite should own suitable local persistence. Offline ONNX inference should be isolated from UI and storage. These are architectural intentions only; none are connected in Phase 1. Cloudinary and image storage are excluded.

## Phase 1.1 status

The Phase 1.1 foundation is implemented in `main.dart`, `app.dart`, `core/theme/`, and `core/constants/`. `main.dart` only initializes Flutter and launches `StressLensApp`; `app.dart` configures `MaterialApp` and hosts a temporary theme-check screen. Authentication screens and their local forms remain pending.
