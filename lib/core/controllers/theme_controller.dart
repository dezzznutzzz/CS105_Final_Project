import 'package:flutter/material.dart';

import '../services/preferences/theme_preference_service.dart';

class ThemeController extends ChangeNotifier {
  ThemeController({
    required ThemeMode initialMode,
    this._preferenceService = const ThemePreferenceService(),
  }) : _mode = initialMode,
       super();

  final ThemePreferenceService _preferenceService;
  ThemeMode _mode;

  ThemeMode get mode => _mode;

  Future<void> setMode(ThemeMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
    try {
      await _preferenceService.save(mode);
    } catch (_) {
      // Keep the in-memory choice active if local storage is unavailable.
    }
  }
}
