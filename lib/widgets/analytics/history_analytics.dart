import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/theme/stresslens_theme_extension.dart';
import '../../models/assessment_record.dart';
import '../../models/stress_level.dart';

class AssessmentActivityCard extends StatelessWidget {
  const AssessmentActivityCard({
    super.key,
    required this.records,
    required this.isSimulated,
  });

  final List<AssessmentRecord> records;
  final bool isSimulated;

  @override
  Widget build(BuildContext context) {
    final counts = {for (final level in StressLevel.values) level: 0};
    for (final record in records) {
      counts[record.prediction.stressLevel] =
          counts[record.prediction.stressLevel]! + 1;
    }
    final maximumCount = counts.values.fold<int>(0, math.max);
    final mostFrequent = records.isEmpty
        ? null
        : StressLevel.values
              .where((level) => counts[level] == maximumCount)
              .toList(growable: false);
    final latest = records.isEmpty ? null : records.first;
    return _AnalyticsCard(
      title: isSimulated ? 'Demo activity' : 'Model activity',
      subtitle: 'Completed assessments in this result group',
      icon: Icons.insights_outlined,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 10,
                child: _MetricValue(label: 'Total', value: '${records.length}'),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 13,
                child: _MetricValue(
                  label: 'Latest',
                  value: latest?.prediction.stressLevel.label ?? '—',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 15,
                child: _MetricValue(
                  label: 'Most frequent',
                  value: mostFrequent == null
                      ? '—'
                      : mostFrequent.length == 1
                      ? mostFrequent.single.label
                      : 'Tie',
                ),
              ),
            ],
          ),
          if (latest != null) ...[
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Latest check-in · ${_formatDate(latest.completedAtUtc.toLocal())}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class StressDistributionChart extends StatelessWidget {
  const StressDistributionChart({
    super.key,
    required this.records,
    required this.isSimulated,
  });

  final List<AssessmentRecord> records;
  final bool isSimulated;

  @override
  Widget build(BuildContext context) {
    final counts = {for (final level in StressLevel.values) level: 0};
    for (final record in records) {
      counts[record.prediction.stressLevel] =
          counts[record.prediction.stressLevel]! + 1;
    }
    final populated = StressLevel.values
        .where((level) => counts[level]! > 0)
        .toList(growable: false);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return _AnalyticsCard(
      title: 'Classification distribution',
      subtitle: isSimulated
          ? 'Saved demo classifications · simulated results only'
          : 'Saved model classifications',
      icon: Icons.donut_large_rounded,
      child: Column(
        children: [
          Semantics(
            container: true,
            label:
                'Classification distribution. Low ${counts[StressLevel.low]} of ${records.length}; Moderate ${counts[StressLevel.moderate]} of ${records.length}; High ${counts[StressLevel.high]} of ${records.length}.',
            child: SizedBox(
              height: 176,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      sections: [
                        for (final level in populated)
                          PieChartSectionData(
                            value: counts[level]!.toDouble(),
                            color: level.colorFor(context),
                            title: '',
                            radius: 31,
                            borderSide: BorderSide(
                              color: Theme.of(context).colorScheme.surface,
                              width: 3,
                            ),
                          ),
                      ],
                      centerSpaceRadius: 46,
                      sectionsSpace: 2,
                      pieTouchData: PieTouchData(enabled: false),
                    ),
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 420),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${records.length}',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(
                        'total',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          for (final level in StressLevel.values)
            _DistributionLegendRow(
              level: level,
              count: counts[level]!,
              total: records.length,
            ),
          const SizedBox(height: 12),
          Text(
            'Counts are categorical totals, not stress scores.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _DistributionLegendRow extends StatelessWidget {
  const _DistributionLegendRow({
    required this.level,
    required this.count,
    required this.total,
  });

  final StressLevel level;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final percentage = total == 0 ? 0 : (count / total * 100).round();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(level.icon, size: 19, color: level.colorFor(context)),
          const SizedBox(width: 9),
          Expanded(child: Text(level.label)),
          Text('$count'),
          const SizedBox(width: 14),
          SizedBox(
            width: 43,
            child: Text('$percentage%', textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }
}

class StressTrendChart extends StatelessWidget {
  const StressTrendChart({
    super.key,
    required this.records,
    required this.isSimulated,
  });

  final List<AssessmentRecord> records;
  final bool isSimulated;

  @override
  Widget build(BuildContext context) {
    if (records.isEmpty) return const SizedBox.shrink();
    final chronological = records.reversed.toList(growable: false);
    final spots = [
      for (var index = 0; index < chronological.length; index++)
        FlSpot(
          index.toDouble(),
          chronological[index].prediction.stressLevel.index.toDouble(),
        ),
    ];
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final dateInterval = math.max(1, (chronological.length / 4).ceil());

    return _AnalyticsCard(
      title: 'Classification trend',
      subtitle: isSimulated
          ? 'Demo results only · categories over time, not a clinical trend'
          : 'Model classifications over time · ordinal categories only',
      icon: Icons.show_chart_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            label:
                '${isSimulated ? 'Simulated' : 'Model'} classification trend. ${chronological.map((record) => '${record.prediction.stressLevel.label} on ${_formatDate(record.completedAtUtc.toLocal())}').join('; ')}',
            child: SizedBox(
              height: 214,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: math.max(1, chronological.length - 1).toDouble(),
                  minY: -.35,
                  maxY: 2.35,
                  lineTouchData: LineTouchData(
                    handleBuiltInTouches: true,
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (_) =>
                          Theme.of(context).colorScheme.inverseSurface,
                      getTooltipItems: (spots) => spots.map((spot) {
                        final index = spot.x.round().clamp(
                          0,
                          chronological.length - 1,
                        );
                        final record = chronological[index];
                        final date = record.completedAtUtc.toLocal();
                        return LineTooltipItem(
                          '${record.prediction.stressLevel.label}\n${_formatDate(date)} ${_formatTime(date)}',
                          TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onInverseSurface,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 1,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color:
                          Theme.of(
                            context,
                          ).extension<StressLensThemeExtension>()?.chartGrid ??
                          Theme.of(context).colorScheme.outlineVariant,
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        reservedSize: 74,
                        getTitlesWidget: (value, meta) {
                          final index = value.round();
                          if (index < 0 || index >= StressLevel.values.length) {
                            return const SizedBox.shrink();
                          }
                          return SideTitleWidget(
                            meta: meta,
                            child: Text(
                              StressLevel.values[index].label,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: chronological.length > 1,
                        interval: dateInterval.toDouble(),
                        reservedSize: 28,
                        getTitlesWidget: (value, meta) {
                          final index = value.round();
                          if (index < 0 ||
                              index >= chronological.length ||
                              (index % dateInterval != 0 &&
                                  index != chronological.length - 1)) {
                            return const SizedBox.shrink();
                          }
                          final date = chronological[index].completedAtUtc
                              .toLocal();
                          return SideTitleWidget(
                            meta: meta,
                            child: Text(
                              '${date.month}/${date.day}',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      color: Theme.of(context).colorScheme.primary,
                      barWidth: 2.5,
                      isCurved: false,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, bar, index) {
                          final level =
                              StressLevel.values[chronological[index]
                                  .prediction
                                  .stressLevel
                                  .index];
                          return FlDotCirclePainter(
                            radius: 5,
                            color: level.colorFor(context),
                            strokeWidth: 2,
                            strokeColor: Theme.of(context).colorScheme.surface,
                          );
                        },
                      ),
                    ),
                  ],
                ),
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 480),
              ),
            ),
          ),
          Text(
            'Oldest to newest · Low, Moderate, and High are categories, not numeric severity values.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _AnalyticsCard extends StatelessWidget {
  const _AnalyticsCard({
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
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: Theme.of(context).colorScheme.primary,
                  size: 21,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          child,
        ],
      ),
    ),
  );
}

class _MetricValue extends StatelessWidget {
  const _MetricValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        height: 32,
        child: AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 250),
          child: SizedBox.expand(
            key: ValueKey(value),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                softWrap: false,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 6),
      Text(label, maxLines: 2, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

String _formatDate(DateTime date) => '${date.month}/${date.day}/${date.year}';

String _formatTime(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
