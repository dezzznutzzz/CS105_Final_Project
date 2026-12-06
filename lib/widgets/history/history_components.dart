import 'package:flutter/material.dart';

import '../../models/assessment_record.dart';
import '../../models/assessment_sync_status.dart';
import '../entrance_animation.dart';

class HistoryEmptyState extends StatelessWidget {
  const HistoryEmptyState({
    super.key,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.filtered = false,
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final bool filtered;

  @override
  Widget build(BuildContext context) => EntranceAnimation(
    child: Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 30, 24, 26),
        child: Column(
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                filtered ? Icons.filter_alt_off_rounded : Icons.history_rounded,
                size: 40,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 17),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 7),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 19),
            FilledButton.icon(
              onPressed: onAction,
              icon: Icon(
                filtered
                    ? Icons.filter_alt_off_rounded
                    : Icons.assignment_outlined,
              ),
              label: Text(actionLabel),
            ),
          ],
        ),
      ),
    ),
  );
}

class HistorySyncCard extends StatelessWidget {
  const HistorySyncCard({
    super.key,
    required this.enabled,
    required this.pendingCount,
    required this.busy,
    required this.onToggle,
    required this.onSync,
    this.hasSyncError = false,
  });

  final bool enabled;
  final int pendingCount;
  final bool busy;
  final bool hasSyncError;
  final ValueChanged<bool> onToggle;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    final status = !enabled
        ? 'Off · history remains local; existing cloud copies are not deleted.'
        : hasSyncError
        ? 'Sync pending. Check your connection and confirm the updated rules are published.'
        : pendingCount > 0
        ? '$pendingCount item${pendingCount == 1 ? '' : 's'} waiting to sync or delete.'
        : 'On · new records can sync to your private account.';
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(19, 18, 17, 18),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    enabled
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_off_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Optional cloud sync',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        status,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: enabled,
                  onChanged: busy ? null : onToggle,
                ),
              ],
            ),
            const Divider(height: 26),
            Row(
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    enabled
                        ? 'Your private Firebase account stores a copy when sync succeeds.'
                        : 'Assessments stay on this device unless you opt in.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                TextButton.icon(
                  onPressed: busy ? null : onSync,
                  icon: busy
                      ? const SizedBox.square(
                          dimension: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync_rounded, size: 17),
                  label: const Text('Sync now'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class AssessmentHistoryTile extends StatelessWidget {
  const AssessmentHistoryTile({
    super.key,
    required this.record,
    required this.onTap,
    required this.onDelete,
  });

  final AssessmentRecord record;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final level = record.prediction.stressLevel;
    final date = record.completedAtUtc.toLocal();
    return EntranceAnimation(
      child: Card(
        margin: const EdgeInsets.only(bottom: 14),
        child: ListTile(
          contentPadding: const EdgeInsets.fromLTRB(17, 12, 8, 12),
          leading: CircleAvatar(
            backgroundColor: level.colorFor(context).withValues(alpha: .12),
            child: Icon(level.icon, color: level.colorFor(context)),
          ),
          title: Text('${level.label} stress pattern'),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${_formatDate(date)} · ${_formatTime(date)}'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 9,
                  runSpacing: 7,
                  children: [
                    _Tag(
                      label: record.prediction.isSimulated
                          ? 'Demo result'
                          : 'Model result',
                    ),
                    _Tag(label: record.syncStatus.label),
                  ],
                ),
              ],
            ),
          ),
          trailing: PopupMenuButton<String>(
            tooltip: 'Assessment actions',
            onSelected: (_) => onDelete(),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline_rounded),
                    SizedBox(width: 10),
                    Text('Delete'),
                  ],
                ),
              ),
            ],
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}

class HistoryFilterChip extends StatelessWidget {
  const HistoryFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.color,
  });

  final String label;
  final bool selected;
  final Color? color;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) => FilterChip(
    label: Text(label),
    selected: selected,
    onSelected: (_) => onSelected(),
    avatar: color == null ? null : CircleAvatar(backgroundColor: color),
    selectedColor: Theme.of(context).colorScheme.secondaryContainer,
    checkmarkColor: Theme.of(context).colorScheme.primary,
    shape: StadiumBorder(
      side: BorderSide(
        color: selected
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.secondaryContainer,
      ),
    ),
  );
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(30),
      border: Border.all(
        color: Theme.of(context).colorScheme.secondaryContainer,
      ),
    ),
    child: Text(label, style: Theme.of(context).textTheme.labelSmall),
  );
}

String _formatDate(DateTime date) => '${date.month}/${date.day}/${date.year}';

String _formatTime(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
