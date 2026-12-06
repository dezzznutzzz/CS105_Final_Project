import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class ModelSection extends StatelessWidget {
  const ModelSection({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
  });
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.w600,
          letterSpacing: -.2,
        ),
      ),
      if (subtitle != null) ...[
        const SizedBox(height: 5),
        Text(
          subtitle!,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: .68),
            height: 1.4,
          ),
        ),
      ],
      const SizedBox(height: 14),
      child,
    ],
  );
}

class ModelSurface extends StatelessWidget {
  const ModelSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      boxShadow: [
        BoxShadow(
          color: Theme.of(
            context,
          ).colorScheme.onSurface.withValues(alpha: .035),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: child,
  );
}

class ModelFact extends StatelessWidget {
  const ModelFact({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
  });
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 21, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(body, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    ),
  );
}

class AnimatedMetricRing extends StatelessWidget {
  const AnimatedMetricRing({
    super.key,
    required this.label,
    required this.value,
    required this.animate,
    this.decimalPlaces = 1,
  });
  final String label;
  final double value;
  final bool animate;
  final int decimalPlaces;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 132,
    child: Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: animate ? value : 0),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 1100),
          curve: Curves.easeOutCubic,
          builder: (context, progress, _) => SizedBox(
            width: 94,
            height: 94,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 8,
                  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                  color: Theme.of(context).colorScheme.primary,
                ),
                Text(
                  '${(progress * 100).toStringAsFixed(decimalPlaces)}%',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 9),
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            letterSpacing: .1,
          ),
        ),
      ],
    ),
  );
}

class MetricBar extends StatelessWidget {
  const MetricBar({
    super.key,
    required this.label,
    required this.value,
    required this.animate,
    this.valueLabel,
  });
  final String label;
  final double value;
  final bool animate;
  final String? valueLabel;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            Text(
              valueLabel ?? '${(value * 100).toStringAsFixed(2)}%',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: animate ? value : 0),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 950),
          curve: Curves.easeOutCubic,
          builder: (context, current, _) => LinearProgressIndicator(
            value: current,
            minHeight: 7,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ],
    ),
  );
}

class PermutationImportanceBar extends StatelessWidget {
  const PermutationImportanceBar({
    super.key,
    required this.label,
    required this.value,
    required this.maxValue,
    required this.animate,
  });

  final String label;
  final double value;
  final double maxValue;
  final bool animate;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.bodySmall),
            ),
            Text(
              value.toStringAsFixed(4),
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ],
        ),
        const SizedBox(height: 4),
        TweenAnimationBuilder<double>(
          tween: Tween(
            begin: 0,
            end: animate && maxValue > 0 ? value / maxValue : 0,
          ),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, progress, _) => LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ],
    ),
  );
}

class AlgorithmInfoCard extends StatelessWidget {
  const AlgorithmInfoCard({
    super.key,
    required this.name,
    required this.description,
    required this.settings,
    required this.icon,
    required this.animate,
    required this.order,
  });

  final String name;
  final String description;
  final String settings;
  final IconData icon;
  final bool animate;
  final int order;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: animate ? 0 : 0, end: animate ? 1 : 0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 760),
    curve: Curves.easeOutCubic,
    builder: (context, progress, _) {
      final radius = BorderRadius.circular(23);
      return Transform.translate(
        offset: Offset(0, (1 - progress) * 18),
        child: Transform.scale(
          scale: .91 + progress * .09,
          child: Opacity(
            opacity: .25 + progress * .75,
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: radius,
                border: Border.all(
                  color: Color.lerp(
                    Theme.of(context).colorScheme.outlineVariant,
                    AppColors.secondary,
                    progress,
                  )!,
                  width: 1 + progress * .5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: progress * .15),
                    blurRadius: 12 + progress * 16,
                    offset: Offset(0, 5 + progress * 3),
                  ),
                  BoxShadow(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: .035),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ESTIMATOR  /  ${order.toString().padLeft(2, '0')}',
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary
                                          .withValues(alpha: .78),
                                      fontFamily: 'monospace',
                                      letterSpacing: .8,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                name,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _EstimatorGlyph(icon: icon, progress: progress),
                      ],
                    ),
                    const SizedBox(height: 11),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: .78),
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: Theme.of(
                            context,
                          ).colorScheme.outlineVariant.withValues(alpha: .8),
                        ),
                      ),
                      child: Text(
                        settings,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: .82),
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 3,
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.secondaryContainer,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Text(
                          'VOTE INPUT',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.primary.withValues(alpha: .78),
                                fontFamily: 'monospace',
                                letterSpacing: .5,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _EstimatorGlyph extends StatelessWidget {
  const _EstimatorGlyph({required this.icon, required this.progress});

  final IconData icon;
  final double progress;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 58,
    height: 58,
    child: Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(
          size: const Size.square(58),
          painter: _EstimatorNetworkPainter(
            progress: progress,
            primary: Theme.of(context).colorScheme.primary,
            secondary: Theme.of(context).colorScheme.secondary,
          ),
        ),
        Transform.scale(
          scale: .78 + progress * .22,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: progress * .18),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Icon(
              icon,
              color: Theme.of(context).colorScheme.primary,
              size: 19,
            ),
          ),
        ),
      ],
    ),
  );
}

class _EstimatorNetworkPainter extends CustomPainter {
  const _EstimatorNetworkPainter({
    required this.progress,
    required this.primary,
    required this.secondary,
  });

  final double progress;
  final Color primary;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * .43;
    final nodes = List.generate(3, (index) {
      final angle = -1.5708 + index * 2.0944;
      return center + Offset(math.cos(angle), math.sin(angle)) * radius;
    });
    final linePaint = Paint()
      ..color = primary.withValues(alpha: .42 * progress)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final node in nodes) {
      final path = Path()
        ..moveTo(node.dx, node.dy)
        ..quadraticBezierTo(
          (node.dx + center.dx) / 2,
          (node.dy + center.dy) / 2,
          center.dx,
          center.dy,
        );
      final metric = path.computeMetrics().first;
      canvas.drawPath(
        metric.extractPath(0, metric.length * progress),
        linePaint,
      );
      canvas.drawCircle(
        node,
        3.2 * progress,
        Paint()..color = secondary.withValues(alpha: progress),
      );
    }
    canvas.drawCircle(
      center,
      radius + 3,
      Paint()
        ..color = primary.withValues(alpha: .12 * progress)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _EstimatorNetworkPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary;
}
