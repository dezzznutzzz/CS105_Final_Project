import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../wellness_illustration.dart';

class AssessmentBanner extends StatelessWidget {
  const AssessmentBanner({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, Color(0xFF65A99A)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: .18),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          const Positioned(
            right: -12,
            top: 6,
            child: IgnorePointer(
              child: Opacity(
                opacity: .65,
                child: WellnessIllustration(compact: true),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 285),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.spa_rounded, color: colors.onPrimary, size: 26),
                  const SizedBox(height: 12),
                  Text(
                    'Check your stress level',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: colors.onPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Pause and reflect on how school and daily life feel.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colors.onPrimary.withValues(alpha: 0.94),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.tonalIcon(
                    onPressed: onStart,
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text('Start assessment'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
