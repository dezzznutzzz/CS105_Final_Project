/// Empty-by-default assessment data until the assessment phase provides a
/// real persistence source.
class AssessmentSummary {
  const AssessmentSummary({this.totalCount = 0, this.latestStressLevel});

  final int totalCount;
  final String? latestStressLevel;
}
