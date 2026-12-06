import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/services/batch/csv_export_service.dart';
import '../../core/theme/app_colors.dart';
import '../../models/assessment_input.dart';
import '../../models/batch_prediction_result.dart';
import '../../models/stress_level.dart';
import '../../widgets/batch/batch_stage_indicator.dart';
import 'batch_prediction_screen.dart';

class BatchResultsScreen extends StatefulWidget {
  const BatchResultsScreen({
    super.key,
    required this.result,
    required this.userId,
    required this.onStartAnother,
  });

  final BatchPredictionRunResult result;
  final String userId;
  final VoidCallback onStartAnother;

  @override
  State<BatchResultsScreen> createState() => _BatchResultsScreenState();
}

class _BatchResultsScreenState extends State<BatchResultsScreen> {
  final _searchController = TextEditingController();
  final _exportService = const CsvExportService();
  String _stressFilter = 'All classes';
  String _statusFilter = 'All statuses';
  bool _exported = false;
  bool _allowPop = false;
  StreamSubscription<User?>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user?.uid == widget.userId || !mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _exported || _allowPop,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) _confirmLeave();
    },
    child: Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Batch results'),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: _exported ? () => Navigator.pop(context) : _confirmLeave,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        backgroundColor: Theme.of(context).colorScheme.surface,
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 4, 18, 10),
              child: BatchStageIndicator(currentIndex: 3),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
                children: [
                  _CompletionHero(result: widget.result),
                  const SizedBox(height: 14),
                  _summaryGrid(),
                  const SizedBox(height: 14),
                  _distributionCard(),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Record results',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      Text(
                        '${_filteredItems.length} shown',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      hintText: 'Search record ID or CSV row',
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _filterDropdown(
                          'All classes',
                          [
                            'All classes',
                            ...StressLevel.values.map((level) => level.label),
                          ],
                          (value) => setState(() => _stressFilter = value),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _filterDropdown(
                          'All statuses',
                          [
                            'All statuses',
                            'Predicted',
                            'Invalid',
                            'Inference failed',
                            'Unprocessed',
                          ],
                          (value) => setState(() => _statusFilter = value),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  for (var index = 0; index < _filteredItems.length; index++)
                    _BatchResultTile(
                      item: _filteredItems[index],
                      index: index,
                      onTap: () => _openDetails(_filteredItems[index]),
                    ),
                  if (_filteredItems.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text('No records match these filters.'),
                      ),
                    ),
                  const SizedBox(height: 14),
                  _privacyNotice(),
                  const SizedBox(height: 15),
                  FilledButton.icon(
                    onPressed: _export,
                    icon: const Icon(Icons.file_download_outlined),
                    label: Text(
                      _exported
                          ? 'Exported — save again'
                          : 'Export results CSV',
                    ),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _startAnother,
                    icon: const Icon(Icons.restart_alt_rounded),
                    label: const Text('Start another batch'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  List<BatchPredictionItem> get _filteredItems {
    final query = _searchController.text.trim().toLowerCase();
    return widget.result.items
        .where((item) {
          final matchesQuery =
              query.isEmpty ||
              item.row.recordId.toLowerCase().contains(query) ||
              item.row.sourceRowNumber.toString().contains(query);
          final matchesLevel =
              _stressFilter == 'All classes' ||
              item.prediction?.stressLevel.label == _stressFilter;
          final matchesStatus =
              _statusFilter == 'All statuses' ||
              _statusLabel(item.status) == _statusFilter;
          return matchesQuery && matchesLevel && matchesStatus;
        })
        .toList(growable: false);
  }

  Widget _summaryGrid() => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth < 360 ? 2 : 3;
      final width = (constraints.maxWidth - (columns - 1) * 9) / columns;
      final stats = [
        _SummaryStat('Imported', widget.result.total, Icons.table_rows_rounded),
        _SummaryStat(
          'Predicted',
          widget.result.predictedCount,
          Icons.check_circle_outline_rounded,
        ),
        _SummaryStat(
          'Invalid',
          widget.result.invalidCount,
          Icons.error_outline_rounded,
        ),
        _SummaryStat(
          'Failures',
          widget.result.failureCount,
          Icons.warning_amber_rounded,
        ),
        _SummaryStat(
          'Unprocessed',
          widget.result.unprocessedCount,
          Icons.hourglass_empty_rounded,
        ),
        _SummaryStat(
          'Seconds',
          widget.result.duration.inMilliseconds / 1000,
          Icons.timer_outlined,
          decimal: true,
        ),
      ];
      return Wrap(
        spacing: 9,
        runSpacing: 9,
        children: [
          for (final stat in stats)
            SizedBox(
              width: width,
              child: _StatCard(stat: stat),
            ),
        ],
      );
    },
  );

  Widget _distributionCard() {
    final counts = {for (final level in StressLevel.values) level: 0};
    for (final item in widget.result.items) {
      if (item.status == BatchProcessingStatus.predicted &&
          item.prediction != null) {
        counts[item.prediction!.stressLevel] =
            counts[item.prediction!.stressLevel]! + 1;
      }
    }
    final total = widget.result.predictedCount;
    return _surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Predicted stress distribution',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 3),
          Text(
            'Percentages use successful predictions only ($total).',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: .65),
            ),
          ),
          if (total == 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 26),
              child: Center(child: Text('No successful predictions to chart.')),
            )
          else ...[
            SizedBox(
              height: 174,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      sections: [
                        for (final level in StressLevel.values)
                          if (counts[level]! > 0)
                            PieChartSectionData(
                              value: counts[level]!.toDouble(),
                              color: level.colorFor(context),
                              title: '',
                              radius: 32,
                              borderSide: BorderSide(
                                color: Theme.of(context).colorScheme.surface,
                                width: 3,
                              ),
                            ),
                      ],
                      centerSpaceRadius: 48,
                      sectionsSpace: 2,
                      pieTouchData: PieTouchData(enabled: false),
                    ),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 520),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$total',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'predicted',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            for (final level in StressLevel.values)
              _DistributionLine(
                level: level,
                count: counts[level]!,
                total: total,
              ),
          ],
        ],
      ),
    );
  }

  Widget _filterDropdown(
    String initial,
    List<String> values,
    ValueChanged<String> onChanged,
  ) => DropdownButtonFormField<String>(
    initialValue: initial == 'All classes' ? _stressFilter : _statusFilter,
    isExpanded: true,
    decoration: InputDecoration(
      filled: true,
      fillColor: Theme.of(context).colorScheme.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
    ),
    items: [
      for (final value in values)
        DropdownMenuItem(
          value: value,
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ),
    ],
    onChanged: (value) {
      if (value != null) onChanged(value);
    },
  );

  Widget _surface({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      boxShadow: [
        BoxShadow(
          color: Theme.of(context).colorScheme.shadow.withValues(alpha: .12),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );

  Widget _privacyNotice() => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: Theme.of(
        context,
      ).colorScheme.outlineVariant.withValues(alpha: .62),
      borderRadius: BorderRadius.circular(17),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.lock_outline_rounded,
          color: Theme.of(context).colorScheme.primary,
          size: 19,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            'Batch results remain in memory for this session. Exported CSV files may contain sensitive information and should be handled responsibly.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4),
          ),
        ),
      ],
    ),
  );

  Future<void> _export() async {
    try {
      final saved = await _exportService.saveResults(widget.result);
      if (!mounted) return;
      if (saved) setState(() => _exported = true);
      _message(saved ? 'Batch results saved as CSV.' : 'Export cancelled.');
    } catch (_) {
      if (mounted) _message('The results file could not be saved. Try again.');
    }
  }

  Future<void> _confirmLeave() async {
    if (_exported || _allowPop) {
      Navigator.of(context).pop();
      return;
    }
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave batch results?'),
        content: const Text(
          'These results are only in memory. Export the CSV before leaving if you need a copy.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Leave anyway'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      setState(() => _allowPop = true);
      Navigator.of(context).pop();
    }
  }

  Future<void> _startAnother() async {
    if (!_exported) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Start a new batch?'),
          content: const Text(
            'The current results are only in memory. Export them before continuing if you need a copy.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep results'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Start new batch'),
            ),
          ],
        ),
      );
      if (leave != true || !mounted) return;
    }
    await Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(
        builder: (_) => BatchPredictionScreen(
          userId: widget.userId,
          onStartAnother: widget.onStartAnother,
        ),
      ),
    );
  }

  Future<void> _openDetails(BatchPredictionItem item) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => BatchResultDetailScreen(item: item),
        ),
      );

  String _statusLabel(BatchProcessingStatus status) => switch (status) {
    BatchProcessingStatus.predicted => 'Predicted',
    BatchProcessingStatus.invalid => 'Invalid',
    BatchProcessingStatus.inferenceFailed => 'Inference failed',
    BatchProcessingStatus.unprocessed => 'Unprocessed',
  };

  void _message(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class _CompletionHero extends StatelessWidget {
  const _CompletionHero({required this.result});
  final BatchPredictionRunResult result;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 720),
    curve: Curves.easeOutBack,
    builder: (context, value, child) =>
        Transform.scale(scale: .93 + .07 * value, child: child),
    child: Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.darkHeroStart, AppColors.darkHeroEnd],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              result.cancelled ? Icons.pause_rounded : Icons.check_rounded,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.cancelled
                      ? 'Batch paused safely'
                      : 'Batch processing complete',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${result.predictedCount} predictions · ${result.duration.inSeconds}s · ${result.modelIdentifier}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: .84),
                    height: 1.35,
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

class _SummaryStat {
  const _SummaryStat(this.label, this.value, this.icon, {this.decimal = false});
  final String label;
  final num value;
  final IconData icon;
  final bool decimal;
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.stat});
  final _SummaryStat stat;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(stat.icon, size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 6),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: stat.value.toDouble()),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 700),
          builder: (context, value, _) => Text(
            stat.decimal ? value.toStringAsFixed(2) : value.round().toString(),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text(
          stat.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}

class _DistributionLine extends StatelessWidget {
  const _DistributionLine({
    required this.level,
    required this.count,
    required this.total,
  });
  final StressLevel level;
  final int count;
  final int total;
  @override
  Widget build(BuildContext context) {
    final percentage = total == 0 ? 0.0 : count / total * 100;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: level.colorFor(context),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              level.label,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          Text(
            '$count',
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 48,
            child: Text(
              '${percentage.toStringAsFixed(1)}%',
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _BatchResultTile extends StatelessWidget {
  const _BatchResultTile({
    required this.item,
    required this.index,
    required this.onTap,
  });
  final BatchPredictionItem item;
  final int index;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final level = item.prediction?.stressLevel;
    final icon = switch (item.status) {
      BatchProcessingStatus.predicted => level?.icon ?? Icons.check_rounded,
      BatchProcessingStatus.invalid => Icons.error_outline_rounded,
      BatchProcessingStatus.inferenceFailed => Icons.warning_amber_rounded,
      BatchProcessingStatus.unprocessed => Icons.hourglass_empty_rounded,
    };
    final color =
        level?.colorFor(context) ??
        Theme.of(context).colorScheme.onSurfaceVariant;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : Duration(milliseconds: 260 + (index.clamp(0, 8) * 45)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 7),
          child: child,
        ),
      ),
      child: Card(
        margin: const EdgeInsets.only(bottom: 7),
        color: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: ListTile(
          onTap: onTap,
          leading: CircleAvatar(
            backgroundColor: color.withValues(alpha: .12),
            child: Icon(icon, color: color, size: 20),
          ),
          title: Text(
            item.row.recordId,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            'CSV row ${item.row.sourceRowNumber} · ${_label(item.status)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: level == null
              ? const Icon(Icons.chevron_right_rounded)
              : Text(
                  level.label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: level.colorFor(context),
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    );
  }

  String _label(BatchProcessingStatus status) => switch (status) {
    BatchProcessingStatus.predicted => 'Prediction ready',
    BatchProcessingStatus.invalid => 'Skipped · invalid input',
    BatchProcessingStatus.inferenceFailed => 'Inference failed',
    BatchProcessingStatus.unprocessed => 'Not processed',
  };
}

class BatchResultDetailScreen extends StatelessWidget {
  const BatchResultDetailScreen({super.key, required this.item});
  final BatchPredictionItem item;

  @override
  Widget build(BuildContext context) {
    final prediction = item.prediction;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Batch record details'),
        backgroundColor: Theme.of(context).colorScheme.surface,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          _DetailCard(
            title: item.row.recordId,
            children: [
              _DetailLine('Original CSV row', '${item.row.sourceRowNumber}'),
              _DetailLine('Processing status', _status(item.status)),
              if (prediction != null) ...[
                _DetailLine(
                  'Predicted stress level',
                  prediction.stressLevel.label,
                  color: prediction.stressLevel.colorFor(context),
                ),
                _DetailLine('Model', prediction.modelIdentifier),
                for (final level in StressLevel.values)
                  _DetailLine(
                    '${level.label} probability',
                    '${((prediction.probabilityDistribution?[level] ?? 0) * 100).toStringAsFixed(2)}%',
                    color: level.colorFor(context),
                  ),
              ],
              if (item.errorMessage != null)
                _DetailLine('Record issue', item.errorMessage!),
            ],
          ),
          if (item.row.input case final input?) ...[
            const SizedBox(height: 12),
            _DetailCard(
              title: 'Submitted assessment values',
              children: _inputLines(input),
            ),
          ],
          const SizedBox(height: 12),
          const _PrivacyDisclaimer(),
        ],
      ),
    );
  }

  List<Widget> _inputLines(AssessmentInput input) => [
    _DetailLine('Age', input.age?.toString() ?? 'Not supplied'),
    _DetailLine('Sex', input.sex ?? 'Not supplied'),
    _DetailLine('Course units', '${input.unitsEnrolled}'),
    _DetailLine('Current GWA', '${input.currentGwa}'),
    _DetailLine('Sleep hours', '${input.sleepHours}'),
    _DetailLine(
      'Resting heart rate',
      input.restingHeartRate?.toString() ?? 'Missing — model imputer used',
    ),
    _DetailLine('Daily screen time', '${input.dailyScreenTimeHours}'),
    _DetailLine(
      'Weekly exercise minutes',
      input.weeklyExerciseMinutes?.toString() ?? 'Missing — model imputer used',
    ),
    _DetailLine('Deadlines this week', '${input.deadlinesThisWeek}'),
    _DetailLine('Caffeine cups per day', '${input.caffeineCupsPerDay}'),
    _DetailLine('Social support rating', '${input.socialSupportRating} / 5'),
    _DetailLine('Financial worry rating', '${input.financialWorryRating} / 5'),
  ];

  String _status(BatchProcessingStatus status) => switch (status) {
    BatchProcessingStatus.predicted => 'Prediction complete',
    BatchProcessingStatus.invalid => 'Invalid input — skipped',
    BatchProcessingStatus.inferenceFailed => 'Inference failed',
    BatchProcessingStatus.unprocessed => 'Unprocessed after cancellation',
  };
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.title, required this.children});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        ...children,
      ],
    ),
  );
}

class _DetailLine extends StatelessWidget {
  const _DetailLine(this.label, this.value, {this.color});
  final String label;
  final String value;
  final Color? color;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: .65),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: color ?? Theme.of(context).colorScheme.onSurface,
              fontWeight: color == null ? FontWeight.w500 : FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

class _PrivacyDisclaimer extends StatelessWidget {
  const _PrivacyDisclaimer();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(17),
    ),
    child: const Text(
      'Educational and non-diagnostic only. These predictions are based on synthetic training data and must not be used to diagnose, grade, discipline, or make consequential decisions about students.',
    ),
  );
}
