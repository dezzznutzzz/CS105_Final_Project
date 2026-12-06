import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_colors.dart';
import 'wellness_illustration.dart';

class AuthHero extends StatelessWidget {
  const AuthHero({super.key, this.compact = false, this.subtitle});

  final bool compact;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final height = compact ? 188.0 : 218.0;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? [AppColors.darkHeroStart, AppColors.darkHeroEnd]
              : [AppColors.primary, const Color(0xFF216A66)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              right: -28,
              top: -30,
              child: _SoftShape(size: compact ? 120 : 150),
            ),
            Positioned(
              left: -36,
              bottom: -72,
              child: _SoftShape(size: compact ? 150 : 190),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.self_improvement_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              AppConstants.appName,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(color: Colors.white),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          subtitle ?? AppConstants.tagline,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Colors.white.withValues(alpha: .94),
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  WellnessIllustration(compact: compact),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SoftShape extends StatelessWidget {
  const _SoftShape({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: .10),
      ),
    ),
  );
}
