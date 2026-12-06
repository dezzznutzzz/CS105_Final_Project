import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../wellness_illustration.dart';

class AssessmentBanner extends StatefulWidget {
  const AssessmentBanner({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  State<AssessmentBanner> createState() => _AssessmentBannerState();
}

class _AssessmentBannerState extends State<AssessmentBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _artController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion == _reduceMotion && _artController.isAnimating) return;
    _reduceMotion = reduceMotion;
    if (_reduceMotion) {
      _artController.stop();
      _artController.value = .25;
    } else {
      _artController.repeat();
    }
  }

  @override
  void dispose() {
    _artController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [AppColors.darkHeroStart, AppColors.darkHeroEnd]
              : [AppColors.primary, const Color(0xFF216A66)],
          stops: [0, 1],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: .20),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final textWidth = math.min(260.0, constraints.maxWidth * .72);
          return Stack(
            children: [
              Positioned(
                right: -12,
                top: 0,
                bottom: 0,
                child: Center(
                  child: AnimatedBuilder(
                    animation: _artController,
                    child: const Opacity(
                      opacity: .72,
                      child: WellnessIllustration(compact: true),
                    ),
                    builder: (context, child) {
                      final offset = _reduceMotion
                          ? 0.0
                          : math.sin(_artController.value * math.pi * 2) * 3;
                      return Transform.translate(
                        offset: Offset(0, offset),
                        child: child,
                      );
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(22),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: textWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.spa_rounded,
                        color: colors.onPrimary,
                        size: 26,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Check your stress level',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        'Pause and reflect on how school and daily life feel.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: .96),
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: widget.onStart,
                        style: FilledButton.styleFrom(
                          backgroundColor: dark
                              ? colors.primary
                              : colors.surface,
                          foregroundColor: dark
                              ? colors.onPrimary
                              : colors.primary,
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        icon: const Icon(Icons.arrow_forward_rounded),
                        label: const Text('Start assessment'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
