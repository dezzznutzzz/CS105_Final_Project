import 'package:flutter/material.dart';

import '../../models/assessment_record.dart';

class RecentAssessments extends StatelessWidget {
  const RecentAssessments({
    super.key,
    required this.records,
    required this.onViewHistory,
    required this.onOpenAssessment,
  });

  final List<AssessmentRecord> records;
  final VoidCallback onViewHistory;
  final ValueChanged<String> onOpenAssessment;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
        child: Column(
          children: [
            if (records.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: colors.secondaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.event_note_rounded,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'No assessments yet',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Your check-ins will appear here.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else
              for (var i = 0; i < records.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 58),
                _RecentAssessmentTile(
                  record: records[i],
                  onTap: () => onOpenAssessment(records[i].assessmentId),
                ),
              ],
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onViewHistory,
                icon: const Icon(Icons.history_rounded, size: 18),
                label: const Text('View history'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentAssessmentTile extends StatelessWidget {
  const _RecentAssessmentTile({required this.record, required this.onTap});

  final AssessmentRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final level = record.prediction.stressLevel;
    final date = record.completedAtUtc.toLocal();
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      leading: CircleAvatar(
        backgroundColor: level.colorFor(context).withValues(alpha: .12),
        child: Icon(level.icon, color: level.colorFor(context)),
      ),
      title: Text('${level.label} stress pattern'),
      subtitle: Text(
        '${_formatDate(date)} · ${record.prediction.isSimulated ? 'Demo result' : 'Model result'}',
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }

  static String _formatDate(DateTime date) =>
      '${date.month}/${date.day}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}
