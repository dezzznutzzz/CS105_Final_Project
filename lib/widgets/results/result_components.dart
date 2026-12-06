import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/repositories/assessment_repository.dart';
import '../../models/assessment_record.dart';
import '../../models/assessment_input.dart';
import '../../models/assessment_sync_status.dart';
import '../../models/prediction_factor.dart';
import '../../models/stress_level.dart';
import '../entrance_animation.dart';

class DemoModeBanner extends StatelessWidget {
  const DemoModeBanner({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF4DE),
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: const Color(0xFFE8CF9F)),
    ),
    child: Row(
      children: [
        const Icon(Icons.science_outlined, color: Color(0xFF815C1A)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Demo mode — simulated prediction',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: const Color(0xFF67490F),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Temporary local rules; unknown values are not replaced.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: const Color(0xFF67490F)),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class AssessmentPersistenceCard extends StatefulWidget {
  const AssessmentPersistenceCard({
    super.key,
    required this.record,
    required this.repository,
    this.initialSaveFailed = false,
  });

  final AssessmentRecord record;
  final AssessmentRepository repository;
  final bool initialSaveFailed;

  @override
  State<AssessmentPersistenceCard> createState() =>
      _AssessmentPersistenceCardState();
}

class _AssessmentPersistenceCardState extends State<AssessmentPersistenceCard> {
  late AssessmentRecord _record = widget.record;
  late bool _saveFailed = widget.initialSaveFailed;
  bool _syncFailed = false;
  bool _syncEnabled = false;
  bool _working = false;
  StreamSubscription<String>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = widget.repository
        .watchChanges(widget.record.userId)
        .listen((_) => _refresh());
    _refresh();
    if (!_saveFailed) _syncIfEnabled();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final values = await Future.wait<Object?>([
        widget.repository.getRecord(
          widget.record.userId,
          widget.record.assessmentId,
        ),
        widget.repository.getCloudSyncEnabled(widget.record.userId),
      ]);
      if (!mounted) return;
      setState(() {
        _record = (values[0] as AssessmentRecord?) ?? _record;
        _syncEnabled = values[1] as bool;
      });
    } catch (_) {
      // Keep the result available even if the local store needs attention.
    }
  }

  Future<void> _syncIfEnabled() async {
    try {
      if (await widget.repository.getCloudSyncEnabled(widget.record.userId)) {
        final report = await widget.repository.syncPending(
          widget.record.userId,
        );
        if (mounted) setState(() => _syncFailed = !report.succeeded);
      }
    } catch (_) {
      if (mounted) setState(() => _syncFailed = true);
    }
  }

  Future<void> _retry() async {
    if (_working) return;
    setState(() => _working = true);
    if (_saveFailed) {
      try {
        _record = await widget.repository.saveCompletedRecord(_record);
        _saveFailed = false;
      } catch (_) {
        if (mounted) setState(() => _working = false);
        return;
      }
    }
    try {
      _syncEnabled = await widget.repository.getCloudSyncEnabled(
        widget.record.userId,
      );
      if (_syncEnabled) {
        final report = await widget.repository.syncPending(
          widget.record.userId,
        );
        _syncFailed = !report.succeeded;
      }
      await _refresh();
    } catch (_) {
      _syncFailed = true;
    }
    if (mounted) setState(() => _working = false);
  }

  @override
  Widget build(BuildContext context) {
    final savedText = _saveFailed
        ? 'Unable to save — retry'
        : _record.syncStatus.label;
    final message = _saveFailed
        ? 'The result is still open, but it was not saved to this device.'
        : switch (_record.syncStatus) {
            AssessmentSyncStatus.localOnly =>
              'Your history is stored on this device. Optional cloud sync is off.',
            AssessmentSyncStatus.pendingUpload =>
              _syncFailed
                  ? 'The local copy is safe. Cloud sync is pending; check your connection and published Firestore rules.'
                  : 'The local copy is safe and waiting for your private account sync.',
            AssessmentSyncStatus.synced =>
              'This assessment is available in your private account and on this device.',
            AssessmentSyncStatus.pendingDelete =>
              'Deletion is queued and will be retried.',
          };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              _saveFailed
                  ? Icons.error_outline_rounded
                  : _record.syncStatus == AssessmentSyncStatus.synced
                  ? Icons.cloud_done_outlined
                  : Icons.cloud_sync_outlined,
              color: _saveFailed
                  ? Theme.of(context).colorScheme.error
                  : Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    savedText,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(message, style: Theme.of(context).textTheme.bodySmall),
                  if (_saveFailed ||
                      (_syncEnabled &&
                          _record.syncStatus ==
                              AssessmentSyncStatus.pendingUpload)) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _working ? null : _retry,
                      icon: _working
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh_rounded, size: 17),
                      label: Text(_saveFailed ? 'Retry save' : 'Sync now'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StressClassificationCard extends StatelessWidget {
  const StressClassificationCard({
    super.key,
    required this.level,
    required this.isSimulated,
  });

  final StressLevel level;
  final bool isSimulated;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return EntranceAnimation(
      duration: const Duration(milliseconds: 420),
      offset: const Offset(0, .035),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: level.colorFor(context).withValues(alpha: .30),
          ),
          boxShadow: [
            BoxShadow(
              color: level.colorFor(context).withValues(alpha: .08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 320),
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: level.colorFor(context).withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(19),
                  ),
                  child: Icon(
                    level.icon,
                    color: level.colorFor(context),
                    size: 29,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isSimulated ? 'Simulated result' : 'Model prediction',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: .67),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${level.label} stress pattern',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: level.colorFor(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 17),
            Text(
              level.description(simulated: isSimulated),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 8),
            Text(
              isSimulated
                  ? 'This is a temporary demonstration based on simple rules. It is not a diagnosis or a finding about your health.'
                  : 'This is an educational model output, not a diagnosis, clinical advice, or a guarantee about an individual outcome.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(height: 1.45),
            ),
            const SizedBox(height: 20),
            Semantics(
              label: 'Stress classification: ${level.label}',
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 360),
                curve: Curves.easeOutCubic,
                builder: (context, progress, _) => Row(
                  children: [
                    for (final item in StressLevel.values) ...[
                      if (item != StressLevel.values.first)
                        const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          height: 39,
                          decoration: BoxDecoration(
                            color: item == level
                                ? level
                                      .colorFor(context)
                                      .withValues(alpha: .14 * progress)
                                : Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: item == level
                                  ? level
                                        .colorFor(context)
                                        .withValues(alpha: progress)
                                  : Theme.of(
                                      context,
                                    ).colorScheme.outlineVariant,
                              width: item == level ? 1 + (.5 * progress) : 1,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              item.label,
                              style: TextStyle(
                                color: item == level
                                    ? level.colorFor(context)
                                    : Theme.of(context).colorScheme.onSurface,
                                fontSize: 12,
                                fontWeight: item == level
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ClassDistributionCard extends StatelessWidget {
  const ClassDistributionCard({
    super.key,
    required this.distribution,
    required this.isSimulated,
  });

  final Map<StressLevel, double>? distribution;
  final bool isSimulated;

  @override
  Widget build(BuildContext context) {
    final valid =
        distribution != null &&
        StressLevel.values.every(distribution!.containsKey) &&
        distribution!.values.every((value) => value.isFinite && value >= 0) &&
        (distribution!.values.fold<double>(0, (sum, value) => sum + value) - 1)
                .abs() <
            1e-9;
    if (!valid) return const SizedBox.shrink();

    return _ResultCard(
      title: isSimulated
          ? 'Simulated class distribution'
          : 'Class distribution',
      subtitle: isSimulated
          ? 'Demonstration values only · not model confidence'
          : 'ONNX model probabilities; not guaranteed correctness',
      icon: Icons.equalizer_rounded,
      child: Column(
        children: [
          for (final level in StressLevel.values)
            _DistributionBar(
              level: level,
              value: distribution![level]!,
              isSimulated: isSimulated,
            ),
        ],
      ),
    );
  }
}

class _DistributionBar extends StatelessWidget {
  const _DistributionBar({
    required this.level,
    required this.value,
    required this.isSimulated,
  });

  final StressLevel level;
  final double value;
  final bool isSimulated;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final percent = (value * 100).round();
    final percentLabel = isSimulated
        ? '$percent%'
        : '${(value * 100).toStringAsFixed(1)}%';
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  level.label,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Text(percentLabel, style: Theme.of(context).textTheme.labelLarge),
              if (isSimulated) ...[
                const SizedBox(width: 5),
                const Icon(Icons.info_outline_rounded, size: 15),
              ],
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value),
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 620),
              curve: Curves.easeOutCubic,
              builder: (context, progress, _) => Semantics(
                label:
                    '${level.label}${isSimulated ? ' simulated' : ''} distribution',
                value: '$percentLabel probability',
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 9,
                  color: level.colorFor(context),
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.outlineVariant.withValues(alpha: .55),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PredictionObservationsCard extends StatelessWidget {
  const PredictionObservationsCard({
    super.key,
    required this.factors,
    required this.isSimulated,
  });

  final List<PredictionFactor> factors;
  final bool isSimulated;

  @override
  Widget build(BuildContext context) => _ResultCard(
    title: 'Your submitted observations',
    subtitle: factors.isEmpty
        ? 'No additional observation details are available.'
        : isSimulated
        ? 'These are the answers you provided, not causes or feature-importance scores.'
        : 'These describe your submitted answers only; they are not individual model explanations or causes.',
    icon: Icons.fact_check_outlined,
    child: factors.isEmpty
        ? const SizedBox.shrink()
        : Column(
            children: [
              for (var index = 0; index < factors.length; index++)
                EntranceAnimation(
                  delay: Duration(milliseconds: 35 * index),
                  child: _ObservationRow(factor: factors[index]),
                ),
            ],
          ),
  );
}

class _ObservationRow extends StatelessWidget {
  const _ObservationRow({required this.factor});

  final PredictionFactor factor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.only(top: 6),
          decoration: const BoxDecoration(
            color: AppColors.secondary,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(factor.title, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 2),
              Text(
                factor.observation,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (factor.explanation != null) ...[
                const SizedBox(height: 4),
                Text(
                  factor.explanation!,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class WellnessGuidanceCard extends StatelessWidget {
  const WellnessGuidanceCard({super.key, required this.input});

  final AssessmentInput input;

  List<String> get _suggestions => [
    if (input.deadlinesThisWeek > 0)
      'You reported ${input.deadlinesThisWeek} deadline${input.deadlinesThisWeek == 1 ? '' : 's'} this week. If it helps, choose one manageable next step and plan a short pause between tasks.',
    if (input.financialWorryRating >= 4)
      'You marked financial worry near the higher end of the scale. If you want support, consider speaking with someone you trust or a campus service.',
    if (input.socialSupportRating <= 2)
      'You marked social support near the lower end of the scale. A check-in with a trusted person could be an option if that feels comfortable.',
    'When it suits your schedule, make space for rest, movement, and regular meals.',
  ];

  @override
  Widget build(BuildContext context) => _ResultCard(
    title: 'Suggestions for your well-being',
    subtitle:
        'General, supportive suggestions selected by simple rules from your answers. The prediction model does not generate this advice.',
    icon: Icons.spa_outlined,
    child: Column(
      children: [
        for (final suggestion in _suggestions)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: 19,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    suggestion,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        const Divider(height: 22),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: 19,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'StressLens is an educational tool, not a diagnosis or substitute for professional assessment.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(height: 1.45),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class AssessmentSummaryCard extends StatelessWidget {
  const AssessmentSummaryCard({super.key, required this.input});

  final AssessmentInput input;

  @override
  Widget build(BuildContext context) => _ResultCard(
    title: 'Assessment summary',
    subtitle: 'Review the answers included in this session result.',
    icon: Icons.assignment_outlined,
    child: Column(
      children: [
        _SummaryRow(
          'Age',
          input.age == null ? 'Not supplied' : '${input.age} years',
        ),
        _SummaryRow('Sex', input.sex ?? 'Not supplied'),
        _SummaryRow('Units enrolled', '${input.unitsEnrolled} units'),
        _SummaryRow('Current GWA', input.currentGwa.toString()),
        _SummaryRow('Sleep', '${input.sleepHours} hours/night'),
        _SummaryRow(
          'Resting heart rate',
          input.restingHeartRate == null
              ? 'Unknown'
              : '${input.restingHeartRate} bpm',
        ),
        _SummaryRow(
          'Daily screen time',
          '${input.dailyScreenTimeHours} hours/day',
        ),
        _SummaryRow(
          'Weekly exercise',
          input.weeklyExerciseMinutes == null
              ? 'Unknown'
              : '${input.weeklyExerciseMinutes} minutes/week',
        ),
        _SummaryRow('Deadlines this week', '${input.deadlinesThisWeek}'),
        _SummaryRow('Caffeine', '${input.caffeineCupsPerDay} cups/day'),
        _SummaryRow('Social support', '${input.socialSupportRating} out of 5'),
        _SummaryRow(
          'Financial worry',
          '${input.financialWorryRating} out of 5',
          isLast: true,
        ),
      ],
    ),
  );
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(this.label, this.value, {this.isLast = false});

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: BoxDecoration(
      border: isLast
          ? null
          : Border(
              bottom: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
        const SizedBox(width: 14),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class ResultActionButtons extends StatelessWidget {
  const ResultActionButtons({
    super.key,
    required this.onBackHome,
    this.onTakeAnother,
    this.backActionLabel = 'Back to Home',
  });

  final VoidCallback onBackHome;
  final VoidCallback? onTakeAnother;
  final String backActionLabel;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FilledButton.icon(
        onPressed: onBackHome,
        icon: Icon(
          backActionLabel == 'Back to Home'
              ? Icons.home_outlined
              : Icons.arrow_back_rounded,
        ),
        label: Text(backActionLabel),
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
          ),
        ),
      ),
      if (onTakeAnother != null) ...[
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: onTakeAnother,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Take another assessment'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(17),
            ),
          ),
        ),
      ],
    ],
  );
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(19),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  size: 21,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4),
          ),
          const SizedBox(height: 15),
          child,
        ],
      ),
    ),
  );
}
