import 'package:flutter/material.dart';

class BatchStageIndicator extends StatelessWidget {
  const BatchStageIndicator({super.key, required this.currentIndex});
  final int currentIndex;

  static const labels = ['Import', 'Review', 'Process', 'Results'];

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var index = 0; index < labels.length; index++) ...[
        Expanded(
          child: Column(
            children: [
              AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 260),
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: index <= currentIndex
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.outlineVariant,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  index < currentIndex ? Icons.check_rounded : _icon(index),
                  size: 15,
                  color: index <= currentIndex
                      ? Theme.of(context).colorScheme.onPrimary
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                labels[index],
                maxLines: 1,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: index <= currentIndex
                      ? Theme.of(context).colorScheme.onSurface
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: index == currentIndex
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        if (index < labels.length - 1)
          Expanded(
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 260),
              height: 2,
              margin: const EdgeInsets.only(bottom: 18),
              color: index < currentIndex
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
      ],
    ],
  );

  IconData _icon(int index) => switch (index) {
    0 => Icons.upload_file_rounded,
    1 => Icons.fact_check_outlined,
    2 => Icons.memory_rounded,
    _ => Icons.insights_rounded,
  };
}
