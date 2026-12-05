import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../widgets/entrance_animation.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.onStartAssessment});

  final VoidCallback onStartAssessment;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Assessment History')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 32),
          children: [
            Text('Your check-ins', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(
              'A place for your future assessment history.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            EntranceAnimation(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
                  child: Column(
                    children: [
                      Container(
                        width: 94,
                        height: 94,
                        decoration: BoxDecoration(
                          color: colors.secondaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.history_rounded,
                          size: 42,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'No assessments yet',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Your completed check-ins will appear here when assessment history is available.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: onStartAssessment,
                        icon: const Icon(Icons.assignment_outlined),
                        label: const Text('Go to assessment'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.mistBlue.withValues(alpha: .58),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_outline_rounded, color: colors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Assessment records are not being stored yet.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
