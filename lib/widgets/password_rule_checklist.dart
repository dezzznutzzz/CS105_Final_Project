import 'package:flutter/material.dart';

class PasswordRequirement {
  const PasswordRequirement({required this.label, required this.isMet});

  final String label;
  final bool isMet;
}

class PasswordRuleChecklist extends StatelessWidget {
  const PasswordRuleChecklist({super.key, required this.requirements});

  final List<PasswordRequirement> requirements;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final requirement in requirements)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale: animation,
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: Icon(
                      requirement.isMet
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      key: ValueKey(requirement.isMet),
                      size: 17,
                      color: requirement.isMet
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.onSurfaceVariant
                                .withValues(alpha: .7),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedDefaultTextStyle(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    style: Theme.of(context).textTheme.bodySmall!.copyWith(
                      color: requirement.isMet
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: requirement.isMet
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                    child: Text(requirement.label),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
