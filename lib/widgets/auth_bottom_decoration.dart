import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Large, low-contrast circles that sit behind the bottom of auth forms.
class AuthBottomDecoration extends StatelessWidget {
  const AuthBottomDecoration({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: SizedBox(
          height: 230,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: -76,
                bottom: -150,
                child: _Circle(
                  size: 270,
                  color: AppColors.secondary.withValues(alpha: .42),
                ),
              ),
              Positioned(
                right: -86,
                bottom: -132,
                child: _Circle(
                  size: 250,
                  color: AppColors.mistBlue.withValues(alpha: .78),
                ),
              ),
              Positioned(
                left: MediaQuery.sizeOf(context).width * .38,
                bottom: -178,
                child: _Circle(
                  size: 210,
                  color: AppColors.primary.withValues(alpha: .12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
