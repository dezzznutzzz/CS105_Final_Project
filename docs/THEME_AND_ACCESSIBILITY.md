# Theme and accessibility

## Appearance behavior

StressLens uses Flutter Material 3 `ThemeData` for Light and Dark, selected through the system `ThemeMode` (`light`, `dark`, or `system`). The root loads `appearance_theme_mode` from device-local SharedPreferences before `runApp`; absent, invalid, or unavailable storage falls back to System. A profile appearance sheet applies changes immediately and persists them locally. Sign-out does not clear this preference, and no appearance value is written to Firebase or Firestore.

`AppColors` contains the established light StressLens palette and dark teal palette. `AppTheme` builds both `ColorScheme`s and shared component defaults. `StressLensThemeExtension` centralizes elevated and muted surfaces, secondary text, borders, status colors, chart gridlines, class colors, and explanation contribution colors. `StressLevel.colorFor(context)` supplies the theme-specific Low, Moderate, or High color; class labels and statuses remain textual as well.

## Updated areas

The Material 3 application shell, navigation, login/signup input surfaces, profile and appearance settings, assessment controls and dialogs, history classifications and charts, result surfaces and contributions, About Model card/text surfaces, and CSV batch screens now consume the active theme. Branded teal heroes remain intentional color surfaces, with dark variants for auth, dashboard, and profile headers. Android Flutter status/navigation bars follow the active brightness; `values-night` provides a dark native launch background.

Appearance previews are locally drawn Light, Dark, and System cards. Theme changes animate for 260 ms unless the platform requests reduced motion. Existing entrance, model, chart, validation, and batch animations continue to respect reduced-motion settings where implemented. Shared buttons have at least 48 logical pixels for icon controls where practical; the theme keeps text scaling unrestricted and forms/content remain scrollable.

## Limits and verification

This is a focused theme and accessibility pass, not a complete WCAG audit or certification. The themed controls, surfaces, class colors, shared chart axes, and system bars were checked in code and static analysis, but contrast ratios and behavior at enlarged Android font scales have not been measured on-device. The native Android launch background follows Android's system day/night resource before Flutter starts, so it cannot reflect an app-level Light/Dark override until the Flutter UI is drawn. Some About Model decorative painter accents, branded white-on-teal overlays, third-party/system picker surfaces, and platform-controlled keyboard/splash presentation remain intentionally specialized or platform-owned. Manually verify actual contrast, status/navigation icons, keyboard and splash transitions, picker surfaces, layouts at large text scales, reduced motion, history charts, result explanations, and assessment/batch flows on Android.

Phase 10.2 model retraining was intentionally skipped for the current submission because of deadline constraints. It is not implemented and may be revisited later.
