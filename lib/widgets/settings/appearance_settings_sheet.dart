import 'package:flutter/material.dart';

import '../../core/controllers/theme_controller_scope.dart';
import 'theme_preview_card.dart';

Future<void> showAppearanceSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => const AppearanceSettingsSheet(),
  );
}

class AppearanceSettingsSheet extends StatelessWidget {
  const AppearanceSettingsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = ThemeControllerScope.of(context);
    final selected = controller.mode;
    const modes = [ThemeMode.light, ThemeMode.dark, ThemeMode.system];
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Appearance', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          Text(
            'Choose the look that feels comfortable. Your choice is saved on this device.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 18),
          for (var index = 0; index < modes.length; index++) ...[
            if (index > 0) const SizedBox(height: 10),
            ThemePreviewCard(
              mode: modes[index],
              selected: selected == modes[index],
              onTap: () => controller.setMode(modes[index]),
            ),
          ],
        ],
      ),
    );
  }
}
