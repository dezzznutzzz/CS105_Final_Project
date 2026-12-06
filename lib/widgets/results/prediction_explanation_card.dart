import 'package:flutter/material.dart';

import '../../core/theme/stresslens_theme_extension.dart';
import '../../models/prediction_explanation.dart';
import '../../models/feature_contribution.dart';

class PredictionExplanationCard extends StatefulWidget {
  const PredictionExplanationCard({
    super.key,
    required this.explanation,
    this.onRetry,
  });

  final PredictionExplanation? explanation;
  final Future<void> Function()? onRetry;

  @override
  State<PredictionExplanationCard> createState() =>
      _PredictionExplanationCardState();
}

class _PredictionExplanationCardState extends State<PredictionExplanationCard> {
  bool _expanded = false;
  bool _retrying = false;
  String? _retryError;

  @override
  Widget build(BuildContext context) {
    final explanation = widget.explanation;
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const _IconBadge(icon: Icons.insights_rounded),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'What influenced your result?',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'How this explanation works',
                  onPressed: () => _showMethod(context),
                  icon: const Icon(Icons.info_outline_rounded),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              explanation == null
                  ? 'An individual comparison is not available for this saved result.'
                  : explanation.isAvailable
                  ? 'Estimated sensitivity for the ${explanation.baselineClass} class, compared with supplied training reference values.'
                  : explanation.unavailableReason ??
                        'An individual comparison is not available.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (explanation != null && explanation.isAvailable) ...[
              const SizedBox(height: 14),
              _ContributionLegend(predictedClass: explanation.baselineClass),
              const SizedBox(height: 10),
              ..._visibleFactors(explanation).map(
                (factor) => _ContributionRow(
                  factor: factor,
                  maxMagnitude: explanation.contributions
                      .map((item) => item.probabilityDifference.abs())
                      .fold<double>(0, (a, b) => a > b ? a : b),
                ),
              ),
              if (explanation.omittedFeatures.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Not compared: ${explanation.omittedFeatures.join(' ')}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (explanation.contributions.length > 3)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _expanded = !_expanded),
                    icon: Icon(
                      _expanded ? Icons.expand_less : Icons.expand_more,
                    ),
                    label: Text(
                      _expanded ? 'Show fewer factors' : 'Show all factors',
                    ),
                  ),
                ),
            ],
            if ((explanation == null || !explanation.isAvailable) &&
                widget.onRetry != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _retrying ? null : _retry,
                icon: _retrying
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
                label: Text(_retrying ? 'Retrying…' : 'Try explanation again'),
              ),
              if (_retryError != null) ...[
                const SizedBox(height: 6),
                Text(
                  _retryError!,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _retry() async {
    setState(() {
      _retrying = true;
      _retryError = null;
    });
    try {
      await widget.onRetry!();
    } catch (_) {
      if (mounted) {
        setState(
          () => _retryError =
              'The explanation could not be saved or generated. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  List<FeatureContribution> _visibleFactors(PredictionExplanation explanation) {
    final count = _expanded ? explanation.contributions.length : 3;
    return explanation.contributions.take(count).toList(growable: false);
  }

  void _showMethod(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 30),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'About this comparison',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                const Text(
                  'StressLens replaces one selected original answer at a time with its supplied training reference value, recalculates dependent features, and runs the same on-device model again. The displayed difference is the baseline predicted-class probability minus the changed-input probability, shown in percentage points.',
                ),
                const SizedBox(height: 12),
                const Text(
                  'These are model-sensitivity estimates. They are not causal effects, clinical findings, additive SHAP values, or recommendations. Reference values are comparison anchors, not healthy targets. A positive value means the original answer raised the model probability of the predicted class relative to that reference; it does not mean the answer is harmful.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ContributionRow extends StatelessWidget {
  const _ContributionRow({required this.factor, required this.maxMagnitude});

  final FeatureContribution factor;
  final double maxMagnitude;

  @override
  Widget build(BuildContext context) {
    final positive = factor.probabilityDifference >= 0;
    final magnitude = factor.probabilityDifference.abs();
    final themeColors = Theme.of(context).extension<StressLensThemeExtension>();
    final color = positive
        ? themeColors?.positiveContribution ??
              Theme.of(context).colorScheme.primary
        : themeColors?.negativeContribution ??
              Theme.of(context).colorScheme.tertiary;
    final width = maxMagnitude == 0 ? 0.0 : magnitude / maxMagnitude;
    final points = (factor.probabilityDifference * 100).abs();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_featureIcon(factor.feature), size: 19, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  factor.label,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              Text(
                '${positive ? '+' : '−'}${points.toStringAsFixed(1)} pp',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            '${factor.observedValue}  ·  reference ${factor.referenceValue}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: width),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 7,
                color: color,
                backgroundColor: Theme.of(
                  context,
                ).colorScheme.surfaceContainerHighest,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            positive
                ? 'Raised this predicted-class probability relative to the reference.'
                : 'Lowered this predicted-class probability relative to the reference.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  IconData _featureIcon(String feature) => switch (feature) {
    'units_enrolled' ||
    'current_gwa' ||
    'deadlines_this_week' => Icons.school_outlined,
    'sleep_hours' || 'resting_heart_rate' => Icons.bedtime_outlined,
    'weekly_exercise_min' => Icons.directions_walk_rounded,
    'daily_screen_time_hrs' => Icons.devices_outlined,
    'caffeine_cups_per_day' => Icons.coffee_outlined,
    'social_support_1to5' => Icons.groups_outlined,
    _ => Icons.tune_rounded,
  };
}

class _ContributionLegend extends StatelessWidget {
  const _ContributionLegend({required this.predictedClass});

  final String predictedClass;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 6,
    children: [
      _LegendChip(
        label: 'Raises $predictedClass probability',
        color:
            Theme.of(
              context,
            ).extension<StressLensThemeExtension>()?.positiveContribution ??
            Theme.of(context).colorScheme.primary,
      ),
      _LegendChip(
        label: 'Lowers $predictedClass probability',
        color:
            Theme.of(
              context,
            ).extension<StressLensThemeExtension>()?.negativeContribution ??
            Theme.of(context).colorScheme.tertiary,
      ),
    ],
  );
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(label, style: Theme.of(context).textTheme.labelSmall),
  );
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 42,
    height: 42,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Icon(icon, color: Theme.of(context).colorScheme.primary),
  );
}
