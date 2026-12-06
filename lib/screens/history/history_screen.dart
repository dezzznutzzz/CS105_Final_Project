import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/repositories/assessment_repository.dart';
import '../../models/assessment_record.dart';
import '../../models/stress_level.dart';
import '../../widgets/analytics/history_analytics.dart';
import '../../widgets/dialogs/delete_assessment_confirmation_sheet.dart';
import '../../widgets/history/history_components.dart';

enum _HistoryFilter { all, low, moderate, high, simulated, actual }

extension on _HistoryFilter {
  String get label => switch (this) {
    _HistoryFilter.all => 'All',
    _HistoryFilter.low => 'Low',
    _HistoryFilter.moderate => 'Moderate',
    _HistoryFilter.high => 'High',
    _HistoryFilter.simulated => 'Demo results',
    _HistoryFilter.actual => 'Model results',
  };
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.userId,
    required this.onStartAssessment,
    required this.onOpenRecord,
  });

  final String userId;
  final VoidCallback onStartAssessment;
  final ValueChanged<String> onOpenRecord;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _repository = AssessmentRepository.instance;
  List<AssessmentRecord> _records = const [];
  StreamSubscription<String>? _subscription;
  _HistoryFilter _filter = _HistoryFilter.all;
  bool _loading = true;
  bool _loadFailed = false;
  bool _syncEnabled = false;
  bool _syncFailed = false;
  bool _busy = false;
  int _pendingCount = 0;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _listen();
    _load();
  }

  @override
  void didUpdateWidget(covariant HistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId == widget.userId) return;
    _generation++;
    _subscription?.cancel();
    _records = const [];
    _loading = true;
    _filter = _HistoryFilter.all;
    _listen();
    _load();
  }

  void _listen() {
    _subscription = _repository
        .watchChanges(widget.userId)
        .listen((_) => _load());
  }

  Future<void> _load() async {
    final generation = ++_generation;
    try {
      final results = await Future.wait<Object?>([
        _repository.getHistory(widget.userId),
        _repository.getCloudSyncEnabled(widget.userId),
        _repository.pendingCount(widget.userId),
      ]);
      if (!mounted || generation != _generation) return;
      setState(() {
        _records = results[0] as List<AssessmentRecord>;
        _syncEnabled = results[1] as bool;
        _pendingCount = results[2] as int;
        _loading = false;
        _loadFailed = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _records = const [];
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _refresh() async {
    if (_syncEnabled) await _runSync();
    await _load();
  }

  Future<void> _requestSyncChange(bool enabled) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(enabled ? 'Enable cloud sync?' : 'Turn off cloud sync?'),
        content: Text(
          enabled
              ? 'Assessment history stays on this device. Enabling sync uploads assessment answers and results to your private Firebase account. This is optional; you can keep using local history without it.'
              : 'This stops new sync work after any in-progress request settles. Records already copied to your Firebase account remain there; turning sync off does not delete those cloud copies.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(enabled ? 'Not now' : 'Keep sync on'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(enabled ? 'Enable sync' : 'Turn off sync'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final report = await _repository.setCloudSyncEnabled(
        widget.userId,
        enabled,
      );
      if (!mounted) return;
      setState(() {
        _syncEnabled = enabled;
        _syncFailed = !report.succeeded;
      });
      if (enabled && !report.succeeded) {
        _message('Sync is pending. Check your connection and published rules.');
      }
      await _load();
    } catch (_) {
      if (mounted) _message('We could not update the sync preference.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _runSync() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final report = await _repository.syncPending(widget.userId);
      if (!mounted) return;
      setState(() => _syncFailed = !report.succeeded);
      if (_syncEnabled) {
        _message(
          report.succeeded
              ? 'Sync finished. Your local history is up to date.'
              : 'Some items are still pending. Check your connection and published rules.',
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _syncFailed = true);
      _message('Sync could not finish. Your local history is still available.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        await _load();
      }
    }
  }

  Future<void> _delete(AssessmentRecord record) async {
    final confirmed = await showDeleteAssessmentConfirmationSheet(
      context,
      classification: record.prediction.stressLevel.label,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      final deletion = await _repository.deleteAssessment(
        widget.userId,
        record.assessmentId,
      );
      if (!mounted) return;
      _message(
        deletion.cloudDeletionPending
            ? 'Removed from this device. Cloud deletion is pending and will retry.'
            : deletion.cloudLinked
            ? 'Assessment deleted from this device and your account.'
            : 'Assessment deleted from this device.',
      );
    } catch (_) {
      if (mounted) {
        _message('This assessment could not be deleted. Please retry.');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        await _load();
      }
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  List<AssessmentRecord> get _filteredRecords => _records
      .where((record) {
        final level = record.prediction.stressLevel;
        return switch (_filter) {
          _HistoryFilter.all => true,
          _HistoryFilter.low => level == StressLevel.low,
          _HistoryFilter.moderate => level == StressLevel.moderate,
          _HistoryFilter.high => level == StressLevel.high,
          _HistoryFilter.simulated => record.prediction.isSimulated,
          _HistoryFilter.actual => !record.prediction.isSimulated,
        };
      })
      .toList(growable: false);

  @override
  void dispose() {
    _generation++;
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final records = _filteredRecords;
    final demoRecords = records
        .where((record) => record.prediction.isSimulated)
        .toList(growable: false);
    final modelRecords = records
        .where((record) => !record.prediction.isSimulated)
        .toList(growable: false);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Assessment history'),
        actions: [
          IconButton(
            tooltip: 'Refresh history',
            onPressed: _busy ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 38),
            children: [
              Text(
                'Your wellness journey',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Review completed check-ins saved on this device.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              HistorySyncCard(
                enabled: _syncEnabled,
                pendingCount: _pendingCount,
                busy: _busy,
                hasSyncError: _syncFailed,
                onToggle: _requestSyncChange,
                onSync: _runSync,
              ),
              const SizedBox(height: 30),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(36),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_loadFailed)
                _loadErrorState(context)
              else if (_records.isEmpty)
                HistoryEmptyState(
                  title: 'No assessments yet',
                  message:
                      'Completed check-ins you save will appear here. You can begin whenever you are ready.',
                  actionLabel: 'Start assessment',
                  onAction: widget.onStartAssessment,
                )
              else ...[
                if (records.isNotEmpty) ...[
                  Text(
                    'Activity overview',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 14),
                  if (demoRecords.isNotEmpty) ...[
                    AssessmentActivityCard(
                      records: demoRecords,
                      isSimulated: true,
                    ),
                    const SizedBox(height: 18),
                    StressDistributionChart(
                      records: demoRecords,
                      isSimulated: true,
                    ),
                    const SizedBox(height: 18),
                    StressTrendChart(records: demoRecords, isSimulated: true),
                    const SizedBox(height: 18),
                  ],
                  if (modelRecords.isNotEmpty) ...[
                    AssessmentActivityCard(
                      records: modelRecords,
                      isSimulated: false,
                    ),
                    const SizedBox(height: 18),
                    StressDistributionChart(
                      records: modelRecords,
                      isSimulated: false,
                    ),
                    const SizedBox(height: 18),
                    StressTrendChart(records: modelRecords, isSimulated: false),
                    const SizedBox(height: 18),
                  ],
                ],
                const SizedBox(height: 18),
                Text(
                  'Your check-ins',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final filter in _HistoryFilter.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: HistoryFilterChip(
                            label: filter.label,
                            selected: _filter == filter,
                            onSelected: () => setState(() => _filter = filter),
                            color: switch (filter) {
                              _HistoryFilter.low => StressLevel.low.colorFor(
                                context,
                              ),
                              _HistoryFilter.moderate =>
                                StressLevel.moderate.colorFor(context),
                              _HistoryFilter.high => StressLevel.high.colorFor(
                                context,
                              ),
                              _ => null,
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (records.isEmpty)
                  HistoryEmptyState(
                    title: 'No matching assessments',
                    message: 'There are no saved records for this filter yet.',
                    actionLabel: 'Clear filters',
                    onAction: () =>
                        setState(() => _filter = _HistoryFilter.all),
                    filtered: true,
                  )
                else
                  for (final record in records)
                    AssessmentHistoryTile(
                      record: record,
                      onTap: () => widget.onOpenRecord(record.assessmentId),
                      onDelete: () => _delete(record),
                    ),
              ],
              if (_records.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Analytics separate demonstration results from model results. Ordinal categories are not a numerical stress score.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _loadErrorState(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Icon(
            Icons.storage_outlined,
            size: 36,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 10),
          Text(
            'History is unavailable',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 5),
          const Text(
            'Your records were not changed. Retry loading local history.',
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
          ),
        ],
      ),
    ),
  );
}
