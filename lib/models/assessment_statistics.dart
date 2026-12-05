import 'assessment_record.dart';
import 'stress_level.dart';

class AssessmentStatistics {
  AssessmentStatistics._({
    required this.records,
    required this.counts,
    required this.simulatedCount,
    required this.actualCount,
  });

  final List<AssessmentRecord> records;
  final Map<StressLevel, int> counts;
  final int simulatedCount;
  final int actualCount;

  int get totalCount => records.length;
  AssessmentRecord? get latest => records.isEmpty ? null : records.first;

  StressLevel? get mostFrequent {
    if (records.isEmpty) return null;
    return StressLevel.values.reduce(
      (a, b) => counts[a]! >= counts[b]! ? a : b,
    );
  }

  factory AssessmentStatistics.fromRecords(Iterable<AssessmentRecord> source) {
    final records = source.toList()
      ..sort((a, b) => b.completedAtUtc.compareTo(a.completedAtUtc));
    final counts = {for (final level in StressLevel.values) level: 0};
    var simulated = 0;
    var actual = 0;
    for (final record in records) {
      counts[record.prediction.stressLevel] =
          counts[record.prediction.stressLevel]! + 1;
      if (record.prediction.isSimulated) {
        simulated++;
      } else {
        actual++;
      }
    }
    return AssessmentStatistics._(
      records: List.unmodifiable(records),
      counts: Map.unmodifiable(counts),
      simulatedCount: simulated,
      actualCount: actual,
    );
  }
}
