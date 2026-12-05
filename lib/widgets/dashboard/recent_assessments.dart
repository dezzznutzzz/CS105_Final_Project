import 'package:flutter/material.dart';

class RecentAssessments extends StatelessWidget {
  const RecentAssessments({super.key, required this.onViewHistory});

  final VoidCallback onViewHistory;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Icon(Icons.inbox_outlined, size: 34, color: colors.primary),
            const SizedBox(height: 10),
            Text(
              'No assessments yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Your completed check-ins will appear here.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            TextButton(
              onPressed: onViewHistory,
              child: const Text('View history'),
            ),
          ],
        ),
      ),
    );
  }
}
