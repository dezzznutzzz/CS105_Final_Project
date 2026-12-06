import 'package:flutter/widgets.dart';

import 'theme_controller.dart';

class ThemeControllerScope extends InheritedWidget {
  const ThemeControllerScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final ThemeController controller;

  static ThemeController of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<ThemeControllerScope>()!
      .controller;

  @override
  bool updateShouldNotify(ThemeControllerScope oldWidget) =>
      controller != oldWidget.controller;
}
