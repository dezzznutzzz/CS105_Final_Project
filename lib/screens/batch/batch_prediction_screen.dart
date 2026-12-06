import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';

import '../../core/constants/batch_constants.dart';
import '../../core/services/batch/batch_prediction_service.dart';
import '../../core/services/batch/csv_export_service.dart';
import '../../core/services/batch/csv_import_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/stresslens_theme_extension.dart';
import '../../models/batch_assessment_row.dart';
import '../../widgets/batch/batch_stage_indicator.dart';
import 'batch_results_screen.dart';

class BatchPredictionScreen extends StatefulWidget {
  const BatchPredictionScreen({
    super.key,
    required this.userId,
    required this.onStartAnother,
  });

  final String userId;
  final VoidCallback onStartAnother;

  @override
  State<BatchPredictionScreen> createState() => _BatchPredictionScreenState();
}

enum _BatchStage { import, preview, processing }

class _BatchPredictionScreenState extends State<BatchPredictionScreen> {
  final _importService = const CsvImportService();
  final _exportService = const CsvExportService();
  final _predictionService = BatchPredictionService();
  _BatchStage _stage = _BatchStage.import;
  BatchCsvDocument? _document;
  BatchProgress? _progress;
  bool _busy = false;
  bool _cancelRequested = false;
  StreamSubscription<User?>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user?.uid == widget.userId || !mounted) return;
      _cancelRequested = true;
      _document = null;
      Navigator.of(context).popUntil((route) => route.isFirst);
    });
  }

  @override
  void dispose() {
    if (_stage == _BatchStage.processing) _cancelRequested = true;
    _authSubscription?.cancel();
    // Imported rows are memory-only and become unreachable with this route.
    _document = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _stage != _BatchStage.processing,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop && _stage == _BatchStage.processing) _confirmCancel();
    },
    child: Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Batch Prediction'),
        backgroundColor: Theme.of(context).colorScheme.surface,
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
              child: BatchStageIndicator(
                currentIndex: switch (_stage) {
                  _BatchStage.import => 0,
                  _BatchStage.preview => 1,
                  _BatchStage.processing => 2,
                },
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 280),
                child: switch (_stage) {
                  _BatchStage.import => _importView(
                    key: const ValueKey('import'),
                  ),
                  _BatchStage.preview => _previewView(
                    key: const ValueKey('preview'),
                  ),
                  _BatchStage.processing => _processingView(
                    key: const ValueKey('processing'),
                  ),
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _importView({required Key key}) => ListView(
    key: key,
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
    children: [
      _ImportHero(animate: !_busy),
      const SizedBox(height: 18),
      _surface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionHeading(
              icon: Icons.upload_file_rounded,
              title: 'Choose an assessment file',
              subtitle: 'UTF-8 CSV · up to 2 MB · maximum 500 records',
            ),
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _busy ? null : _pickFile,
                icon: const Icon(Icons.folder_open_rounded),
                label: const Text('Choose CSV file'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.center,
              child: TextButton.icon(
                onPressed: _busy ? null : _saveTemplate,
                icon: const Icon(Icons.download_rounded),
                label: const Text('Save synthetic CSV template'),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _surface(
        padding: EdgeInsets.zero,
        child: ExpansionTile(
          leading: Icon(
            Icons.table_chart_outlined,
            color: Theme.of(context).colorScheme.primary,
          ),
          title: const Text('CSV format and accepted values'),
          subtitle: const Text('Required fields, units, and missing values'),
          childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
          children: const [
            _GuideLine(
              title: 'Required model columns',
              body:
                  'units_enrolled, current_gwa, sleep_hours, resting_heart_rate, daily_screen_time_hrs, weekly_exercise_min, deadlines_this_week, caffeine_cups_per_day, social_support_1to5, financial_worry_1to5.',
            ),
            _GuideLine(
              title: 'Units and dataset coverage',
              body:
                  'Units: enrollment 15–26; GWA 1–3; sleep 2.5–10 hours/night; heart rate 52–113 bpm; screen time 0.5–18 hours/day; exercise 0–600 minutes/week; deadlines 0–12/week; caffeine 0–7 cups/day; ratings 1–5. Optional age is 17–25; optional sex is Male or Female. These are reported dataset ranges, not health thresholds.',
            ),
            _GuideLine(
              title: 'Optional context and identifiers',
              body:
                  'age and sex are optional and never inferred. Add respondent_id or record_id if useful. stress_level is ignored. Extra columns are ignored.',
            ),
            _GuideLine(
              title: 'Supported missing values',
              body:
                  'Leave resting_heart_rate or weekly_exercise_min blank to use the model’s embedded missing-value handling. Other required values cannot be blank.',
            ),
            _GuideLine(
              title: 'Ranges and rating scales',
              body:
                  'Use the synthetic example template for units. Ratings must be whole numbers from 1 to 5. Values outside the app’s supported dataset ranges are rejected, not rounded or clamped.',
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _privacyNotice(),
    ],
  );

  Widget _previewView({required Key key}) {
    final document = _document!;
    final rows = document.rows.take(BatchConstants.previewRows).toList();
    return ListView(
      key: key,
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
      children: [
        _surface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.description_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      document.fileName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Replace file',
                    onPressed: _busy ? null : _pickFile,
                    icon: const Icon(Icons.swap_horiz_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _CountChip(label: 'Records', count: document.rows.length),
                  _CountChip(
                    label: 'Valid',
                    count: document.validCount,
                    good: true,
                  ),
                  _CountChip(
                    label: 'Invalid',
                    count: document.invalidCount,
                    good: false,
                  ),
                ],
              ),
            ],
          ),
        ),
        if (document.targetColumnIgnored ||
            document.ignoredColumns.isNotEmpty) ...[
          const SizedBox(height: 10),
          _NoticeCard(
            icon: Icons.info_outline_rounded,
            message: [
              if (document.targetColumnIgnored)
                'stress_level is ignored during prediction.',
              if (document.ignoredColumns.isNotEmpty)
                'Ignored extra columns: ${document.ignoredColumns.join(', ')}.',
            ].join(' '),
          ),
        ],
        const SizedBox(height: 14),
        Text('Preview', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        Text(
          'Showing ${rows.length} of ${document.rows.length} records. Swipe the table horizontally to inspect fields.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: .68),
          ),
        ),
        const SizedBox(height: 10),
        _previewTable(rows),
        const SizedBox(height: 12),
        _issueList(document),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: document.validCount == 0 || _busy
                ? null
                : _confirmProcess,
            icon: const Icon(Icons.memory_rounded),
            label: Text(
              document.invalidCount == 0
                  ? 'Process ${document.validCount} valid records'
                  : 'Process ${document.validCount} valid records',
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        if (document.validCount == 0)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Prediction is unavailable because every record is invalid.',
            ),
          ),
        const SizedBox(height: 7),
        TextButton(
          onPressed: _busy ? null : _pickFile,
          child: const Text('Choose a different file'),
        ),
        _privacyNotice(),
      ],
    );
  }

  Widget _previewTable(List<BatchAssessmentRow> rows) => _surface(
    padding: EdgeInsets.zero,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 42,
          dataRowMinHeight: 43,
          dataRowMaxHeight: 52,
          columns: const [
            DataColumn(label: Text('Record')),
            DataColumn(label: Text('CSV row')),
            DataColumn(label: Text('Units')),
            DataColumn(label: Text('Sleep')),
            DataColumn(label: Text('GWA')),
            DataColumn(label: Text('Status')),
          ],
          rows: [
            for (final row in rows)
              DataRow(
                cells: [
                  DataCell(
                    SizedBox(
                      width: 112,
                      child: Text(
                        row.recordId,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  DataCell(Text('${row.sourceRowNumber}')),
                  DataCell(Text(row.values['units_enrolled'] ?? '—')),
                  DataCell(Text(row.values['sleep_hours'] ?? '—')),
                  DataCell(Text(row.values['current_gwa'] ?? '—')),
                  DataCell(_StatusLabel(valid: row.isValid)),
                ],
              ),
          ],
        ),
      ),
    ),
  );

  Widget _issueList(BatchCsvDocument document) {
    final invalid = document.rows.where((row) => !row.isValid).toList();
    return _surface(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        leading: Icon(
          invalid.isEmpty
              ? Icons.check_circle_outline
              : Icons.warning_amber_rounded,
          color: invalid.isEmpty
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.error,
        ),
        title: Text(
          invalid.isEmpty
              ? 'Validation passed'
              : '${invalid.length} records need attention',
        ),
        subtitle: Text(
          invalid.isEmpty
              ? 'All records are ready'
              : 'Issues include the original CSV row number',
        ),
        children: [
          if (invalid.isEmpty)
            const ListTile(
              title: Text('Every record passed the local input checks.'),
            )
          else
            for (final row in invalid)
              ListTile(
                dense: true,
                leading: Icon(
                  Icons.error_outline_rounded,
                  color:
                      Theme.of(
                        context,
                      ).extension<StressLensThemeExtension>()?.warning ??
                      Theme.of(context).colorScheme.tertiary,
                ),
                title: Text(
                  'Row ${row.sourceRowNumber} · ${row.recordId}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  row.issues
                      .map((issue) => '${issue.field}: ${issue.message}')
                      .join('\n'),
                ),
              ),
        ],
      ),
    );
  }

  Widget _processingView({required Key key}) {
    final progress = _progress;
    final fraction = progress == null || progress.totalValid == 0
        ? 0.0
        : progress.completedAttempts / progress.totalValid;
    return ListView(
      key: key,
      padding: const EdgeInsets.fromLTRB(22, 35, 22, 28),
      children: [
        Center(
          child: Semantics(
            container: true,
            label: 'Batch processing progress',
            value:
                '${_progress?.completedAttempts ?? 0} of ${_progress?.totalValid ?? 0} valid rows attempted',
            child: SizedBox(
              width: 184,
              height: 184,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: fraction),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 250),
                    builder: (context, value, _) => SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: value,
                        strokeWidth: 10,
                        strokeCap: StrokeCap.round,
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.outlineVariant,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${(fraction * 100).round()}%',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Text(
                        '${progress?.completedAttempts ?? 0} / ${progress?.totalValid ?? _document?.validCount ?? 0}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Running on-device predictions',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(
          progress?.currentRowNumber == null
              ? 'Preparing the shared model session…'
              : 'Completed ${progress!.completedAttempts} actual inference attempts. Last completed row: ${progress.currentRowNumber}.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: .7),
          ),
        ),
        const SizedBox(height: 18),
        _privacyNotice(),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _cancelRequested ? null : _confirmCancel,
          icon: const Icon(Icons.stop_circle_outlined),
          label: Text(
            _cancelRequested ? 'Finishing current inference…' : 'Cancel batch',
          ),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
          ),
        ),
      ],
    );
  }

  Future<void> _pickFile() async {
    if (_busy || _stage == _BatchStage.processing) return;
    setState(() => _busy = true);
    try {
      final document = await _importService.pickAndParse();
      if (!mounted || !_sameUser) return;
      if (document == null) return;
      setState(() {
        _document = document;
        _stage = _BatchStage.preview;
        _progress = null;
      });
    } on BatchCsvException catch (error) {
      if (mounted) {
        _message(error.message);
      }
    } catch (_) {
      if (mounted) {
        _message('The file could not be opened. Choose another CSV file.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveTemplate() async {
    try {
      final saved = await _exportService.saveTemplate();
      if (mounted) {
        _message(saved ? 'Synthetic CSV template saved.' : 'Save cancelled.');
      }
    } catch (_) {
      if (mounted) _message('The template could not be saved. Try again.');
    }
  }

  Future<void> _confirmProcess() async {
    final document = _document!;
    if (document.validCount == 0) return;
    if (document.invalidCount > 0) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Skip invalid records?'),
          content: Text(
            '${document.invalidCount} invalid records will be skipped. Continue with ${document.validCount} valid records?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Review again'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Process valid records'),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
    }
    await _process(document);
  }

  Future<void> _process(BatchCsvDocument document) async {
    setState(() {
      _stage = _BatchStage.processing;
      _busy = true;
      _cancelRequested = false;
      _progress = BatchProgress(
        completedAttempts: 0,
        totalValid: document.validCount,
        currentRowNumber: null,
      );
    });
    try {
      final result = await _predictionService.process(
        document,
        shouldCancel: () => _cancelRequested || !_sameUser || !mounted,
        onProgress: (progress) {
          if (mounted && _sameUser) setState(() => _progress = progress);
        },
      );
      if (!mounted) return;
      if (!_sameUser) {
        _document = null;
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }
      await Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute<void>(
          builder: (_) => BatchResultsScreen(
            result: result,
            userId: widget.userId,
            onStartAnother: widget.onStartAnother,
          ),
        ),
      );
    } on BatchFatalException catch (error) {
      if (!mounted) return;
      setState(() => _stage = _BatchStage.preview);
      _message(error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _stage = _BatchStage.preview);
      _message('Batch prediction stopped before results could be prepared.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmCancel() async {
    if (_cancelRequested || _stage != _BatchStage.processing) return;
    final cancel = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this batch?'),
        content: const Text(
          'The current on-device inference will finish safely. Completed results will be kept for review.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep processing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel batch'),
          ),
        ],
      ),
    );
    if (cancel == true && mounted) {
      setState(() => _cancelRequested = true);
    }
  }

  Widget _privacyNotice() => _NoticeCard(
    icon: Icons.lock_outline_rounded,
    message:
        'CSV data and batch results stay in memory for this session. Nothing is added to personal history or uploaded. Exported files may contain sensitive information.',
  );

  Widget _surface({required Widget child, EdgeInsetsGeometry? padding}) =>
      Container(
        width: double.infinity,
        padding: padding ?? const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          boxShadow: [
            BoxShadow(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: .035),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: child,
      );

  bool get _sameUser => FirebaseAuth.instance.currentUser?.uid == widget.userId;

  void _message(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class _ImportHero extends StatelessWidget {
  const _ImportHero({required this.animate});
  final bool animate;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(20, 19, 20, 20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [AppColors.darkHeroStart, AppColors.darkHeroEnd],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(26),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Multiple records, one local workflow',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'Import, validate, run the model, and review results.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: .86),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        _AnimatedCsvIcon(animate: animate),
      ],
    ),
  );
}

class _AnimatedCsvIcon extends StatelessWidget {
  const _AnimatedCsvIcon({required this.animate});
  final bool animate;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: animate ? .7 : 1, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 700),
    curve: Curves.easeOutBack,
    builder: (context, scale, child) => Transform.translate(
      offset: Offset(0, (1 - scale) * -12),
      child: Transform.scale(scale: scale, child: child),
    ),
    child: Container(
      width: 70,
      height: 78,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: .23)),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.table_chart_rounded, color: Colors.white, size: 29),
          SizedBox(height: 3),
          Text(
            'CSV',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'monospace',
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),
        ],
      ),
    ),
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: Theme.of(context).colorScheme.primary),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: .65),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _GuideLine extends StatelessWidget {
  const _GuideLine({required this.title, required this.body});
  final String title;
  final String body;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 3),
        Text(
          body,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.45),
        ),
      ],
    ),
  );
}

class _CountChip extends StatelessWidget {
  const _CountChip({
    required this.label,
    required this.count,
    this.good = true,
  });
  final String label;
  final int count;
  final bool good;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: good
          ? Theme.of(context).colorScheme.primaryContainer
          : Theme.of(context).colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(
      '$label  $count',
      style: TextStyle(
        color: good
            ? Theme.of(context).colorScheme.onPrimaryContainer
            : Theme.of(context).colorScheme.onErrorContainer,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.valid});
  final bool valid;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 220),
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: Icon(
          key: ValueKey(valid),
          valid ? Icons.check_circle_rounded : Icons.error_rounded,
          size: 15,
          color: valid
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.error,
        ),
      ),
      const SizedBox(width: 4),
      AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 220),
        child: Text(
          key: ValueKey(valid),
          valid ? 'Valid' : 'Invalid',
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ),
    ],
  );
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.icon, required this.message});
  final IconData icon;
  final String message;
  @override
  Widget build(BuildContext context) => Container(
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
        Icon(icon, color: Theme.of(context).colorScheme.primary, size: 19),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            message,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4),
          ),
        ),
      ],
    ),
  );
}
