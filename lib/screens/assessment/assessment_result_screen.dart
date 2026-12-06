import 'package:flutter/material.dart';

import '../../core/repositories/assessment_repository.dart';
import '../../models/assessment_record.dart';
import '../../models/prediction_result.dart';
import '../../models/prediction_explanation.dart';
import '../../widgets/entrance_animation.dart';
import '../../widgets/results/result_components.dart';
import '../../widgets/results/prediction_explanation_card.dart';

class AssessmentResultScreen extends StatefulWidget {
  const AssessmentResultScreen({
    super.key,
    required this.result,
    required this.onBackHome,
    this.onTakeAnother,
    this.backActionLabel = 'Back to Home',
    this.record,
    this.repository,
    this.initialSaveFailed = false,
    this.isHistorical = false,
    this.onRetryExplanation,
  });

  final PredictionResult result;
  final VoidCallback onBackHome;
  final VoidCallback? onTakeAnother;
  final String backActionLabel;
  final AssessmentRecord? record;
  final AssessmentRepository? repository;
  final bool initialSaveFailed;
  final bool isHistorical;
  final Future<PredictionExplanation> Function()? onRetryExplanation;

  @override
  State<AssessmentResultScreen> createState() => _AssessmentResultScreenState();
}

class _AssessmentResultScreenState extends State<AssessmentResultScreen> {
  late PredictionExplanation? _modelExplanation =
      widget.result.modelExplanation;

  Future<void> _retryExplanation() async {
    final retry = widget.onRetryExplanation;
    if (retry == null) return;
    final explanation = await retry();
    if (!mounted) return;
    setState(() => _modelExplanation = explanation);
    final record = widget.record;
    final repository = widget.repository;
    if (record != null && repository != null && !widget.initialSaveFailed) {
      final updated = record.copyWith(
        prediction: widget.result.copyWith(modelExplanation: explanation),
      );
      try {
        await repository.saveModelExplanation(updated, explanation);
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'The explanation is shown, but its history update could not be saved.',
              ),
            ),
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    return Scaffold(
      appBar: AppBar(title: const Text('Your result')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              children: [
                if (result.isSimulated)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                    child: const DemoModeBanner(),
                  ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
                    children: [
                      EntranceAnimation(
                        child: Text(
                          'Assessment complete',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Here is a summary of this check-in, completed ${_formatDate(result.completedAt.toLocal())}.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${result.source == PredictionSource.mock ? 'Demo rules' : 'ONNX'} · ${result.modelIdentifier.replaceAll('version not specified', 'version 1.0.8')}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 20),
                      StressClassificationCard(
                        level: result.stressLevel,
                        isSimulated: result.isSimulated,
                      ),
                      const SizedBox(height: 14),
                      ClassDistributionCard(
                        distribution: result.displayDistribution,
                        isSimulated: result.isSimulated,
                      ),
                      const SizedBox(height: 14),
                      if (!widget.isHistorical &&
                          widget.record != null &&
                          widget.repository != null)
                        AssessmentPersistenceCard(
                          record: widget.record!,
                          repository: widget.repository!,
                          initialSaveFailed: widget.initialSaveFailed,
                        ),
                      if (!widget.isHistorical &&
                          widget.record != null &&
                          widget.repository != null)
                        const SizedBox(height: 14),
                      if (!result.isSimulated)
                        PredictionExplanationCard(
                          explanation: _modelExplanation,
                          onRetry: !widget.isHistorical
                              ? (widget.onRetryExplanation == null
                                    ? null
                                    : _retryExplanation)
                              : null,
                        ),
                      if (!result.isSimulated) const SizedBox(height: 14),
                      PredictionObservationsCard(
                        factors: result.explanations,
                        isSimulated: result.isSimulated,
                      ),
                      const SizedBox(height: 14),
                      WellnessGuidanceCard(input: result.input),
                      const SizedBox(height: 14),
                      AssessmentSummaryCard(input: result.input),
                      const SizedBox(height: 22),
                      ResultActionButtons(
                        onBackHome: widget.onBackHome,
                        onTakeAnother: widget.onTakeAnother,
                        backActionLabel: widget.backActionLabel,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour < 12 ? 'AM' : 'PM';
    return '${months[date.month - 1]} ${date.day} at $hour:$minute $period';
  }
}
