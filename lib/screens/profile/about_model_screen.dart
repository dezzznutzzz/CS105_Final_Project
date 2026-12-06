import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/model_training_info.dart';
import '../../core/services/prediction/onnx_model_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/stresslens_theme_extension.dart';
import '../../models/model_metadata.dart';
import '../../widgets/about_model/model_info_components.dart';
import '../../widgets/about_model/reveal_on_scroll.dart';

/// Project-facing model card built from the bundled, validated metadata.
class AboutModelScreen extends StatefulWidget {
  const AboutModelScreen({super.key});

  @override
  State<AboutModelScreen> createState() => _AboutModelScreenState();
}

class _AboutModelScreenState extends State<AboutModelScreen> {
  final _scrollController = ScrollController();
  late final Future<ModelMetadata> _metadata =
      OnnxModelService.instance.metadata;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    body: SafeArea(
      child: FutureBuilder<ModelMetadata>(
        future: _metadata,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Model information is temporarily unavailable.'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 38),
            children: [
              _revealedBuilder(
                (context, visible) => _hero(context, animate: visible),
                delay: 20,
              ),
              const SizedBox(height: 24),
              _revealedBuilder(
                (context, visible) => _dataset(context, animate: visible),
              ),
              const SizedBox(height: 24),
              _revealedBuilder(
                (context, visible) => _algorithms(context, animate: visible),
              ),
              const SizedBox(height: 24),
              _revealedBuilder(
                (context, visible) =>
                    _performance(context, snapshot.data!, animate: visible),
              ),
              const SizedBox(height: 24),
              _revealedBuilder(
                (context, visible) => _features(context, animate: visible),
              ),
              const SizedBox(height: 24),
              _revealedBuilder(
                (context, visible) => _importance(context, animate: visible),
              ),
              const SizedBox(height: 24),
              _revealed(_pipeline(context)),
              const SizedBox(height: 24),
              _revealedBuilder(
                (context, visible) => _privacy(context, animate: visible),
              ),
              const SizedBox(height: 24),
              _revealedBuilder(
                (context, visible) => _limitations(context, animate: visible),
              ),
              const SizedBox(height: 24),
              _revealed(_footer(context)),
            ],
          );
        },
      ),
    ),
  );

  Widget _revealed(Widget child, {int delay = 0}) => RevealOnScroll(
    controller: _scrollController,
    delay: Duration(milliseconds: delay),
    child: child,
  );

  Widget _revealedBuilder(
    Widget Function(BuildContext, bool) builder, {
    int delay = 0,
  }) => RevealOnScroll(
    controller: _scrollController,
    delay: Duration(milliseconds: delay),
    builder: builder,
  );

  Widget _hero(
    BuildContext context, {
    required bool animate,
  }) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: animate ? 1 : 0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 850),
    curve: Curves.easeOutCubic,
    builder: (context, progress, child) => Opacity(
      opacity: progress,
      child: Transform.translate(
        offset: Offset(0, (1 - progress) * 24),
        child: Transform.scale(scale: .96 + progress * .04, child: child),
      ),
    ),
    child: Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF216E6B), Color(0xFF55A58F), Color(0xFF84C7A9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: .22),
            blurRadius: 25,
            offset: const Offset(0, 11),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -58,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: .09),
                  width: 22,
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: Color(0xFFC8F1D7),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 7),
                            const Text(
                              'MODEL FLOW',
                              style: TextStyle(
                                color: Color(0xFFE1F4EA),
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),
                        Text(
                          'Stress\nprediction',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.surface,
                                fontWeight: FontWeight.w700,
                                height: 1.08,
                                letterSpacing: -.3,
                              ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'LR, SVM and RF combine your answers into a stress level.',
                          style: TextStyle(
                            color: Color(0xFFE8F5EF),
                            height: 1.4,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  _ModelIllustration(animate: animate),
                ],
              ),
              const SizedBox(height: 13),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .18),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.phone_android_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                    SizedBox(width: 7),
                    Text(
                      'ON-DEVICE  ·  v1.0.8',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.surface,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _dataset(BuildContext context, {required bool animate}) =>
      ModelSection(
        title: 'The dataset',
        subtitle: 'A synthetic, instructor-provided learning dataset.',
        child: Column(
          children: [
            ModelSurface(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 9,
                runSpacing: 9,
                children: [
                  _CountStat(
                    value: ModelTrainingInfo.datasetRows,
                    label: 'records',
                    animate: animate,
                  ),
                  _CountStat(
                    value: ModelTrainingInfo.classDistribution.length,
                    label: 'classes',
                    animate: animate,
                  ),
                  _CountStat(
                    value: ModelTrainingInfo.selectedOriginalFeatures,
                    label: 'original inputs',
                    animate: animate,
                  ),
                  _CountStat(
                    value: ModelTrainingInfo.engineeredFeatures,
                    label: 'engineered inputs',
                    animate: animate,
                  ),
                  _CountStat(
                    value: ModelTrainingInfo.datasetColumns,
                    label: 'dataset columns',
                    animate: animate,
                  ),
                  _CountStat(
                    value: ModelTrainingInfo.originalAssessmentFeatures,
                    label: 'assessment fields',
                    animate: animate,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _ClassDistributionChart(animate: animate),
            const SizedBox(height: 10),
            for (var index = 0; index < _datasetFacts.length; index++) ...[
              RevealOnScroll(
                controller: _scrollController,
                delay: Duration(milliseconds: index * 65),
                duration: const Duration(milliseconds: 520),
                builder: (context, visible) => _DatasetFactCard(
                  fact: _datasetFacts[index],
                  index: index,
                  animate: visible,
                ),
              ),
              if (index < _datasetFacts.length - 1) const SizedBox(height: 9),
            ],
          ],
        ),
      );

  List<_DatasetFact> get _datasetFacts => [
    const _DatasetFact(
      icon: Icons.dataset_outlined,
      category: 'DATASET  /  SOURCE',
      title: 'S5 student stress level',
      body:
          'Instructor-provided synthetic data: 14 columns including respondent ID and target, and 12 original assessment fields. These are not real surveyed students.',
    ),
    _DatasetFact(
      icon: Icons.category_outlined,
      category: 'TARGET  /  DISTRIBUTION',
      title: 'Class distribution',
      body: ModelTrainingInfo.classDistribution
          .map((share) => '${share.label} ${(share.share * 100).round()}%')
          .join(' · '),
    ),
    const _DatasetFact(
      icon: Icons.tune_rounded,
      category: 'MODEL  /  INPUT CONTRACT',
      title: 'Selected model inputs',
      body:
          '10 original numeric features plus four engineered features make 14 model inputs. Age and sex stay in the assessment record but are not model inputs.',
    ),
    _DatasetFact(
      icon: Icons.compare_arrows_rounded,
      category: 'TRAINING  /  TEST PARTITION',
      title: 'Training and test split',
      body:
          '${ModelTrainingInfo.splitDescription}: ${ModelTrainingInfo.trainRows} training and ${ModelTrainingInfo.testRows} held-out test records. Random state ${ModelTrainingInfo.randomState}.',
    ),
    _DatasetFact(
      icon: Icons.fact_check_outlined,
      category: 'SELECTION  /  TUNING',
      title: 'Model selection',
      body:
          '${ModelTrainingInfo.crossValidation}; ${ModelTrainingInfo.tuning}.',
    ),
    _DatasetFact(
      icon: Icons.source_outlined,
      category: 'PROVENANCE  /  NOTEBOOK',
      title: 'Source attribution',
      body:
          '${ModelTrainingInfo.sourceAttribution} ${ModelTrainingInfo.sourceCellAttribution}',
    ),
  ];

  Widget _algorithms(
    BuildContext context, {
    required bool animate,
  }) => ModelSection(
    title: 'The ensemble',
    subtitle:
        'Three tuned classifiers combine their class probabilities into one prediction.',
    child: Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = constraints.maxWidth >= 660
                ? (constraints.maxWidth - 20) / 3
                : constraints.maxWidth;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (
                  var index = 0;
                  index < ModelTrainingInfo.estimators.length;
                  index++
                )
                  SizedBox(
                    width: cardWidth,
                    child: RevealOnScroll(
                      controller: _scrollController,
                      delay: Duration(milliseconds: index * 80),
                      builder: (context, visible) => AlgorithmInfoCard(
                        name: ModelTrainingInfo.estimators[index].name,
                        description:
                            ModelTrainingInfo.estimators[index].description,
                        settings: ModelTrainingInfo.estimators[index].settings,
                        order: index + 1,
                        icon: _algorithmIcon(
                          ModelTrainingInfo.estimators[index].iconName,
                        ),
                        animate: visible,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        AnimatedOpacity(
          opacity: animate ? 1 : 0,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 400),
          child: AnimatedSlide(
            offset: animate ? Offset.zero : const Offset(0, .04),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 430),
            curve: Curves.easeOutCubic,
            child: _VotingFlowDiagram(animate: animate),
          ),
        ),
        const SizedBox(height: 10),
        RevealOnScroll(
          controller: _scrollController,
          delay: const Duration(milliseconds: 120),
          child: ModelSurface(
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(
                'Tuned cross-validation comparison',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                'Macro F1 scores; voting and stacking were nearly tied',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: .68),
                  height: 1.35,
                ),
              ),
              children: [
                for (final candidate
                    in ModelTrainingInfo.crossValidationComparisons)
                  MetricBar(
                    label: candidate.name,
                    value: candidate.macroF1,
                    animate: animate,
                    valueLabel: candidate.macroF1.toStringAsFixed(4),
                  ),
                Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: Text(
                    'Source: final training notebook, cell 51 saved output. Voting was selected with a 0.0002 higher macro F1 than stacking; this small difference is not overwhelming superiority.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: .68),
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _performance(
    BuildContext context,
    ModelMetadata model, {
    required bool animate,
  }) => ModelSection(
    title: 'Reported model performance',
    subtitle:
        'Original trained-model evaluation metrics from the supplied metadata.',
    child: ModelSurface(
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 16,
            children: [
              AnimatedMetricRing(
                label: 'Accuracy',
                value: model.accuracy,
                animate: animate,
                decimalPlaces: 2,
              ),
              AnimatedMetricRing(
                label: 'Macro F1',
                value: model.macroF1,
                animate: animate,
                decimalPlaces: 2,
              ),
            ],
          ),
          const SizedBox(height: 14),
          MetricBar(
            label: 'Macro precision',
            value: model.macroPrecision,
            animate: animate,
          ),
          MetricBar(
            label: 'Macro recall',
            value: model.macroRecall,
            animate: animate,
          ),
          MetricBar(
            label: 'Macro ROC-AUC',
            value: model.macroRocAuc,
            animate: animate,
            valueLabel: model.macroRocAuc.toStringAsFixed(4),
          ),
          const SizedBox(height: 10),
          Text(
            'These dataset-level results are not the probability that an individual prediction is correct.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: .78),
              height: 1.45,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _features(
    BuildContext context, {
    required bool animate,
  }) => ModelSection(
    title: 'What the model receives',
    subtitle: 'Ten selected original inputs and four dependent derived values.',
    child: Column(
      children: [
        RevealOnScroll(
          controller: _scrollController,
          builder: (context, visible) => _FeatureGroup(
            title: 'Academic life',
            category: 'ACADEMIC SIGNALS',
            icon: Icons.school_outlined,
            accent: AppColors.primary,
            groupIndex: 1,
            features: const [
              'Course units',
              'Current GWA',
              'Deadlines this week',
            ],
            animate: visible,
          ),
        ),
        const SizedBox(height: 10),
        RevealOnScroll(
          controller: _scrollController,
          delay: const Duration(milliseconds: 70),
          builder: (context, visible) => _FeatureGroup(
            title: 'Daily habits',
            category: 'DAILY RHYTHM',
            icon: Icons.bedtime_outlined,
            accent: const Color(0xFF4D8E91),
            groupIndex: 2,
            features: const [
              'Sleep hours',
              'Resting heart rate',
              'Daily screen time',
              'Weekly exercise minutes',
              'Caffeine cups per day',
            ],
            animate: visible,
          ),
        ),
        const SizedBox(height: 10),
        RevealOnScroll(
          controller: _scrollController,
          delay: const Duration(milliseconds: 140),
          builder: (context, visible) => _FeatureGroup(
            title: 'Personal well-being',
            category: 'WELLNESS CONTEXT',
            icon: Icons.favorite_border_rounded,
            accent: const Color(0xFF568775),
            groupIndex: 3,
            features: const ['Social support rating', 'Financial worry rating'],
            animate: visible,
          ),
        ),
        const SizedBox(height: 10),
        RevealOnScroll(
          controller: _scrollController,
          delay: const Duration(milliseconds: 180),
          child: ModelSurface(
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              leading: Icon(
                Icons.functions_rounded,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: Text(
                'Four engineered features',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              subtitle: Text(
                'How related answers are combined',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              children:
                  [
                        _FeatureDescription(
                          name: 'Sleep deficit',
                          detail:
                              'The amount by which reported sleep is below the implementation’s 7-hour reference in the feature formula.',
                        ),
                        _FeatureDescription(
                          name: 'Deadlines per unit',
                          detail:
                              'This week’s deadlines divided by enrolled units.',
                        ),
                        _FeatureDescription(
                          name: 'Worry-support gap',
                          detail:
                              'Financial worry rating minus social support rating.',
                        ),
                        _FeatureDescription(
                          name: 'Deadline-sleep pressure',
                          detail:
                              'Deadlines this week multiplied by the derived sleep deficit.',
                        ),
                      ]
                      .asMap()
                      .entries
                      .map(
                        (entry) => _AnimatedDetail(
                          index: entry.key,
                          animate: animate,
                          child: entry.value,
                        ),
                      )
                      .toList(),
            ),
          ),
        ),
        const SizedBox(height: 10),
        RevealOnScroll(
          controller: _scrollController,
          delay: const Duration(milliseconds: 220),
          child: ModelSurface(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, color: AppColors.primary),
                SizedBox(width: 11),
                Expanded(
                  child: Text(
                    'Age and sex are kept in assessment review and history, but are excluded from model inputs.',
                    style: TextStyle(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: .64),
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _importance(
    BuildContext context, {
    required bool animate,
  }) => ModelSection(
    title: 'Global feature importance',
    subtitle:
        'Model-wide importance is different from a single assessment explanation.',
    child: ModelSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Permutation importance is the mean decrease in held-out macro F1 when one feature is shuffled. It is a global, model-wide measure, not a percentage of stress and not a causal or individual contribution.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: .78),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          for (final feature in ModelTrainingInfo.permutationImportance)
            PermutationImportanceBar(
              label: _readableFeature(feature.name),
              value: feature.value,
              maxValue: ModelTrainingInfo.permutationImportance.first.value,
              animate: animate,
            ),
          const SizedBox(height: 8),
          Text(
            'Held-out test set · macro F1 scoring · ${ModelTrainingInfo.permutationRepeats} shuffles per feature · random state ${ModelTrainingInfo.randomState}. Age and sex have zero importance because they are excluded from the selected model inputs.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          Text(
            'This global permutation chart is distinct from “What influenced your result?”, which uses single-assessment reference-value occlusion.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: .68),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Values supplied by the project owner after review of ${ModelTrainingInfo.sourceNotebook}, cell 61 saved output.',
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    ),
  );

  IconData _algorithmIcon(String name) => switch (name) {
    'linear_scale' => Icons.linear_scale_rounded,
    'space_dashboard' => Icons.space_dashboard_outlined,
    'forest' => Icons.forest_outlined,
    _ => Icons.model_training_outlined,
  };

  String _readableFeature(String name) => switch (name) {
    'sleep_hours' => 'Sleep hours',
    'deadlines_this_week' => 'Deadlines this week',
    'financial_worry_1to5' => 'Financial worry (1–5)',
    'social_support_1to5' => 'Social support (1–5)',
    'weekly_exercise_min' => 'Weekly exercise (minutes)',
    'resting_heart_rate' => 'Resting heart rate',
    'daily_screen_time_hrs' => 'Daily screen time (hours)',
    'current_gwa' => 'Current GWA',
    'units_enrolled' => 'Course units',
    'caffeine_cups_per_day' => 'Caffeine (cups per day)',
    'age' => 'Age (not selected as an input)',
    'sex' => 'Sex (not selected as an input)',
    _ => name,
  };

  Widget _pipeline(BuildContext context) => ModelSection(
    title: 'From answers to result',
    subtitle: 'The local inference flow used by the current application.',
    child: ModelSurface(
      child: Column(
        children: [
          RevealOnScroll(
            controller: _scrollController,
            child: const _TimelineStep(
              number: '1',
              title: 'Student assessment',
              body: 'The student completes the structured check-in.',
            ),
          ),
          RevealOnScroll(
            controller: _scrollController,
            delay: const Duration(milliseconds: 70),
            child: const _TimelineStep(
              number: '2',
              title: 'Feature selection and engineering',
              body:
                  'Ten original numeric inputs are selected and four derived features are recalculated.',
            ),
          ),
          RevealOnScroll(
            controller: _scrollController,
            delay: const Duration(milliseconds: 140),
            child: const _TimelineStep(
              number: '3',
              title: 'Missing-value handling and scaling',
              body:
                  'The converted ONNX graph contains embedded imputation and scaling operations.',
            ),
          ),
          RevealOnScroll(
            controller: _scrollController,
            delay: const Duration(milliseconds: 210),
            child: const _TimelineStep(
              number: '4',
              title: 'ONNX ensemble inference',
              body: 'The bundled model runs locally through ONNX Runtime.',
            ),
          ),
          RevealOnScroll(
            controller: _scrollController,
            delay: const Duration(milliseconds: 280),
            child: const _TimelineStep(
              number: '5',
              title: 'Stress class and probabilities',
              body:
                  'The app validates and displays the model label and three class probabilities.',
            ),
          ),
          RevealOnScroll(
            controller: _scrollController,
            delay: const Duration(milliseconds: 350),
            child: const _TimelineStep(
              number: '6',
              title: 'Individual explanation',
              body:
                  'Sequential reference-value occlusion compares the original winning class probability.',
            ),
          ),
        ],
      ),
    ),
  );

  Widget _privacy(
    BuildContext context, {
    required bool animate,
  }) => ModelSection(
    title: 'On-device use and privacy',
    child: ModelSurface(
      child: Column(
        children: [
          _AnimatedDetail(
            index: 0,
            animate: animate,
            child: const ModelFact(
              icon: Icons.offline_bolt_outlined,
              title: 'Prediction and explanation',
              body:
                  'The bundled ONNX model and sequential comparisons run on the device; they do not require internet access.',
            ),
          ),
          Divider(),
          _AnimatedDetail(
            index: 1,
            animate: animate,
            child: const ModelFact(
              icon: Icons.storage_outlined,
              title: 'Assessment history',
              body:
                  'Completed records are stored in local SQLite. SQLite data is not encrypted by this implementation.',
            ),
          ),
          Divider(),
          _AnimatedDetail(
            index: 2,
            animate: animate,
            child: const ModelFact(
              icon: Icons.cloud_outlined,
              title: 'Optional cloud sync',
              body:
                  'Firestore synchronization is optional and consent-based. Firebase Authentication and other network-backed account features still require connectivity.',
            ),
          ),
        ],
      ),
    ),
  );

  Widget _limitations(
    BuildContext context, {
    required bool animate,
  }) => ModelSection(
    title: 'Limitations and technical details',
    subtitle: 'Use results for reflection and education only.',
    child: ModelSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'The training data is synthetic, the model can make incorrect classifications, and performance may not generalize to real student populations. Predictions and individual explanations are not clinical findings or diagnosis. Reference-value effects are non-causal sensitivity estimates.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: .78),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(
              'Technical details and unverified items',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            children:
                [
                      _FeatureDescription(
                        name: 'Model identity',
                        detail:
                            'Voting Ensemble · stress_model_final.onnx · version 1.0.8 as used by the application.',
                      ),
                      _FeatureDescription(
                        name: 'Reference comparisons',
                        detail:
                            'Reference values are supplied in model_metadata_final.json. Their training-data derivation is not further described in the artifact.',
                      ),
                      _FeatureDescription(
                        name: 'Conversion comparison',
                        detail:
                            'The ML team reported 99.8% classification agreement and maximum probability difference 0.007225 during conversion; the figures have not been independently reproduced in this workspace.',
                      ),
                      _FeatureDescription(
                        name: 'Android verification',
                        detail:
                            'The project owner reports successful Low, Moderate, and High Android scenarios. This does not verify all numerical outputs, missing-input behavior, or full offline operation.',
                      ),
                      _FeatureDescription(
                        name: 'Research sources',
                        detail:
                            'Recommendation-source review is pending; the app currently shows general supportive suggestions without citations.',
                      ),
                    ]
                    .asMap()
                    .entries
                    .map(
                      (entry) => _AnimatedDetail(
                        index: entry.key,
                        animate: animate,
                        child: entry.value,
                      ),
                    )
                    .toList(),
          ),
        ],
      ),
    ),
  );

  Widget _footer(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(26),
    ),
    child: Column(
      children: [
        Icon(
          Icons.self_improvement_rounded,
          color: Theme.of(context).colorScheme.primary,
          size: 34,
        ),
        const SizedBox(height: 8),
        Text(
          AppConstants.appName,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          AppConstants.tagline,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    ),
  );
}

class _ModelIllustration extends StatelessWidget {
  const _ModelIllustration({required this.animate});
  final bool animate;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 96,
    height: 116,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: animate ? 3 : 0),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 1450),
      curve: Curves.easeInOutCubic,
      builder: (context, progress, _) => Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _HeroFlowPainter(progress: progress)),
          ),
          for (var index = 0; index < 3; index++)
            Positioned(
              left: 0,
              top: 8 + index * 34,
              child: _HeroModelTag(
                label: const ['LR', 'SVM', 'RF'][index],
                progress: (progress - index).clamp(0.0, 1.0).toDouble(),
              ),
            ),
          Positioned(
            right: 0,
            top: 37,
            child: Transform.scale(
              scale: .84 + progress.clamp(0.0, 1.0).toDouble() * .16,
              child: Container(
                width: 45,
                height: 45,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFDBF3E6),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.white.withValues(alpha: .32),
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.hub_rounded,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 23,
                ),
              ),
            ),
          ),
          const Positioned(
            right: -4,
            bottom: 0,
            width: 54,
            child: Text(
              'SOFT VOTE',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFFE7F6EC),
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: .65,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _HeroModelTag extends StatelessWidget {
  const _HeroModelTag({required this.label, required this.progress});

  final String label;
  final double progress;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: progress,
    child: Transform.scale(
      scale: .78 + progress * .22,
      alignment: Alignment.centerLeft,
      child: Container(
        width: 40,
        height: 23,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .2),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withValues(alpha: .35)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.surface,
            fontSize: 9,
            fontFamily: 'monospace',
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ),
  );
}

class _HeroFlowPainter extends CustomPainter {
  const _HeroFlowPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const sourceY = [19.5, 53.5, 87.5];
    final target = Offset(size.width - 22, 59);
    for (var index = 0; index < sourceY.length; index++) {
      final amount = (progress - index).clamp(0.0, 1.0).toDouble();
      if (amount <= 0) continue;
      final start = Offset(39, sourceY[index]);
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(55, start.dy, 59, target.dy, target.dx, target.dy);
      final metric = path.computeMetrics().first;
      final end = metric.length * amount;
      final route = metric.extractPath(0, end);
      final paint = Paint()
        ..color = Colors.white.withValues(alpha: .72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(route, paint);
      final tangent = metric.getTangentForOffset(end);
      if (tangent != null) {
        canvas.drawCircle(
          tangent.position,
          2.7,
          Paint()..color = const Color(0xFFD8F5E4),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HeroFlowPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _FeatureGroup extends StatelessWidget {
  const _FeatureGroup({
    required this.title,
    required this.category,
    required this.icon,
    required this.accent,
    required this.groupIndex,
    required this.features,
    required this.animate,
  });
  final String title;
  final String category;
  final IconData icon;
  final Color accent;
  final int groupIndex;
  final List<String> features;
  final bool animate;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: animate ? 1 : 0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 620),
    curve: Curves.easeOutCubic,
    builder: (context, progress, _) => Transform.translate(
      offset: Offset((1 - progress) * 22, (1 - progress) * 8),
      child: Opacity(
        opacity: .35 + progress * .65,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white,
                Color.lerp(Colors.white, accent.withValues(alpha: .12), .72)!,
              ],
            ),
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
              color: accent.withValues(alpha: .12 + progress * .19),
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: progress * .1),
                blurRadius: 20,
                offset: const Offset(0, 7),
              ),
              BoxShadow(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: .025),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: animate ? .5 : 1, end: 1),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 560),
                    curve: Curves.easeOutBack,
                    builder: (context, scale, child) => Transform.rotate(
                      angle: (1 - scale) * -.5,
                      child: Transform.scale(scale: scale, child: child),
                    ),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [accent, accent.withValues(alpha: .78)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: .22),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        icon,
                        color: Theme.of(context).colorScheme.surface,
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'INPUT GROUP  /  ${groupIndex.toString().padLeft(2, '0')}',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: accent,
                                fontFamily: 'monospace',
                                letterSpacing: .7,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _AnimatedFeatureCount(
                    count: features.length,
                    accent: accent,
                    animate: animate,
                  ),
                ],
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  Container(
                    width: 3,
                    height: 17,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: .62),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    category,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: .57),
                      letterSpacing: .65,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: features.indexed
                    .map(
                      (item) => _InfoPill(
                        text: item.$2,
                        animate: animate,
                        index: item.$1,
                        accent: accent,
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _AnimatedFeatureCount extends StatelessWidget {
  const _AnimatedFeatureCount({
    required this.count,
    required this.accent,
    required this.animate,
  });

  final int count;
  final Color accent;
  final bool animate;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: accent.withValues(alpha: .09),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: accent.withValues(alpha: .16)),
    ),
    child: TweenAnimationBuilder<int>(
      tween: IntTween(begin: 0, end: animate ? count : 0),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => Text(
        '${value.toString().padLeft(2, '0')} INPUTS',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: accent,
          fontFamily: 'monospace',
          letterSpacing: .2,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class _FeatureDescription extends StatelessWidget {
  const _FeatureDescription({required this.name, required this.detail});
  final String name;
  final String detail;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          detail,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: .76),
            height: 1.45,
          ),
        ),
      ],
    ),
  );
}

class _AnimatedDetail extends StatelessWidget {
  const _AnimatedDetail({
    required this.index,
    required this.animate,
    required this.child,
  });

  final int index;
  final bool animate;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: animate ? .92 : 1, end: 1),
      duration: reduceMotion
          ? Duration.zero
          : Duration(milliseconds: 360 + index * 80),
      curve: Curves.easeOutCubic,
      builder: (context, scale, child) => Opacity(
        opacity: animate ? 1 : .7,
        child: Transform.scale(
          scale: scale,
          alignment: Alignment.centerLeft,
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.number,
    required this.title,
    required this.body,
  });
  final String number;
  final String title;
  final String body;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 29,
          height: 29,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.secondary,
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 3),
              Text(body, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    ),
  );
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.text,
    required this.animate,
    required this.index,
    required this.accent,
  });
  final String text;
  final bool animate;
  final int index;
  final Color accent;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: animate ? 1 : 0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: 440 + index * 75),
    curve: Curves.easeOutCubic,
    builder: (context, progress, child) => Opacity(
      opacity: progress,
      child: Transform.translate(
        offset: Offset((1 - progress) * 12, (1 - progress) * 5),
        child: Transform.scale(
          scale: .9 + progress * .1,
          alignment: Alignment.centerLeft,
          child: child,
        ),
      ),
    ),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: .075),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: accent.withValues(alpha: .15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Text(
            text,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    ),
  );
}

class _CountStat extends StatelessWidget {
  const _CountStat({
    required this.value,
    required this.label,
    required this.animate,
  });

  final int value;
  final String label;
  final bool animate;

  @override
  Widget build(BuildContext context) => Container(
    width: 128,
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(17),
    ),
    child: Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: animate ? value.toDouble() : 0),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, count, _) {
            final rounded = count.round();
            final display = rounded >= 1000
                ? '${rounded ~/ 1000},${(rounded % 1000).toString().padLeft(3, '0')}'
                : rounded.toString();
            return Text(
              display,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.primary,
              ),
            );
          },
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ],
    ),
  );
}

class _DatasetFact {
  const _DatasetFact({
    required this.icon,
    required this.category,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String category;
  final String title;
  final String body;
}

class _DatasetFactCard extends StatelessWidget {
  const _DatasetFactCard({
    required this.fact,
    required this.index,
    required this.animate,
  });

  final _DatasetFact fact;
  final int index;
  final bool animate;

  @override
  Widget build(BuildContext context) => AnimatedSlide(
    offset: animate ? Offset.zero : Offset(index.isEven ? -.045 : .045, 0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 520),
    curve: Curves.easeOutCubic,
    child: ModelSurface(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 480),
            curve: Curves.easeOutCubic,
            width: animate ? 4 : 1,
            height: 94,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: animate
                    ? [AppColors.primary, AppColors.secondary]
                    : [
                        Theme.of(context).colorScheme.outlineVariant,
                        Theme.of(context).colorScheme.outlineVariant,
                      ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          AnimatedRotation(
            turns: animate ? 0 : -.035,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 500),
            curve: Curves.easeOutBack,
            child: AnimatedScale(
              scale: animate ? 1 : .78,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 500),
              curve: Curves.easeOutBack,
              child: Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: .24),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  fact.icon,
                  color: Theme.of(context).colorScheme.primary,
                  size: 21,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fact.category,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.05,
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  fact.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  fact.body,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: .82),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _ClassDistributionChart extends StatelessWidget {
  const _ClassDistributionChart({required this.animate});

  final bool animate;

  @override
  Widget build(BuildContext context) => ModelSurface(
    padding: const EdgeInsets.all(18),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final chart = SizedBox(
          width: 128,
          height: 128,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: animate ? 1 : 0),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (context, progress, _) => Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size.square(128),
                  painter: _ClassDistributionPainter(
                    progress,
                    Theme.of(context).colorScheme.surfaceContainerHighest,
                    [
                      Theme.of(
                            context,
                          ).extension<StressLensThemeExtension>()?.lowStress ??
                          AppColors.lowStress,
                      Theme.of(context)
                              .extension<StressLensThemeExtension>()
                              ?.moderateStress ??
                          AppColors.moderateStress,
                      Theme.of(
                            context,
                          ).extension<StressLensThemeExtension>()?.highStress ??
                          AppColors.highStress,
                    ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '2,200',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      'records',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: .7),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
        final legend = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'CLASS MIX',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: .65),
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 8),
            for (final share in ModelTrainingInfo.classDistribution)
              _ClassLegendRow(share: share),
          ],
        );
        if (constraints.maxWidth < 360) {
          return Column(
            children: [
              chart,
              const SizedBox(height: 12),
              SizedBox(width: double.infinity, child: legend),
            ],
          );
        }
        return Row(
          children: [
            chart,
            const SizedBox(width: 18),
            Expanded(child: legend),
          ],
        );
      },
    ),
  );
}

class _ClassLegendRow extends StatelessWidget {
  const _ClassLegendRow({required this.share});

  final ModelClassShare share;

  Color get _color => switch (share.label) {
    'Low' => AppColors.lowStress,
    'Moderate' => AppColors.moderateStress,
    _ => AppColors.highStress,
  };

  @override
  Widget build(BuildContext context) {
    final count = (share.share * ModelTrainingInfo.datasetRows).round();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: _color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              share.label,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            '$count  ·  ${(share.share * 100).round()}%',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClassDistributionPainter extends CustomPainter {
  const _ClassDistributionPainter(
    this.progress,
    this.trackColor,
    this.classColors,
  );

  final double progress;
  final Color trackColor;
  final List<Color> classColors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 10;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 15;
    canvas.drawCircle(center, radius, track);

    var start = -1.57079632679;
    for (
      var index = 0;
      index < ModelTrainingInfo.classDistribution.length;
      index++
    ) {
      final share = ModelTrainingInfo.classDistribution[index].share;
      final sweep = 6.28318530718 * share * progress;
      final paint = Paint()
        ..color = classColors[index]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15
        ..strokeCap = StrokeCap.round;
      final visibleSweep = (sweep - .035).clamp(0.0, 6.28318530718).toDouble();
      canvas.drawArc(rect, start, visibleSweep, false, paint);
      start += 6.28318530718 * share;
    }
  }

  @override
  bool shouldRepaint(covariant _ClassDistributionPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.classColors != classColors;
}

class _VotingFlowDiagram extends StatelessWidget {
  const _VotingFlowDiagram({required this.animate});

  final bool animate;

  @override
  Widget build(BuildContext context) => ModelSurface(
    padding: const EdgeInsets.fromLTRB(16, 15, 16, 17),
    child: Column(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'CLASS PROBABILITY FLOW',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontFamily: 'monospace',
              letterSpacing: 1.2,
              fontWeight: FontWeight.w800,
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: .68),
            ),
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return SizedBox(
              height: 164,
              width: width,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: animate ? 3 : 0),
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 1350),
                      curve: Curves.easeInOutCubic,
                      builder: (context, progress, _) => CustomPaint(
                        painter: _VotingFlowPainter(
                          progress: progress,
                          colors: [
                            Theme.of(context).colorScheme.primary,
                            Theme.of(context).colorScheme.secondary,
                            Theme.of(context).colorScheme.tertiary,
                          ],
                        ),
                      ),
                    ),
                  ),
                  for (var index = 0; index < 3; index++)
                    Positioned(
                      left: width * [.23, .5, .77][index] - 27,
                      top: 2,
                      child: _FlowInputNode(
                        label: const ['LR', 'SVM', 'RF'][index],
                        semanticLabel: ModelTrainingInfo.estimators[index].name,
                        animate: animate,
                        order: index,
                      ),
                    ),
                  Positioned(
                    left: (width - 210) / 2,
                    top: 94,
                    child: AnimatedScale(
                      scale: animate ? 1 : .85,
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 500),
                      curve: Curves.easeOutBack,
                      child: Container(
                        width: 210,
                        height: 64,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primaryText, AppColors.primary],
                          ),
                          borderRadius: BorderRadius.circular(17),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: .2),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.hub_rounded,
                              color: Theme.of(context).colorScheme.surface,
                              size: 22,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'SOFT VOTE',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.surface,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: .65,
                                        ),
                                  ),
                                  Text(
                                    'equal-weight probabilities',
                                    maxLines: 2,
                                    softWrap: true,
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.surface,
                                      fontSize: 11,
                                      height: 1.25,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 2),
        Text(
          'Three model outputs converge into one class prediction.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: .75),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Application model label · version 1.0.8',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: .6),
          ),
        ),
      ],
    ),
  );
}

class _FlowInputNode extends StatelessWidget {
  const _FlowInputNode({
    required this.label,
    required this.semanticLabel,
    required this.animate,
    required this.order,
  });

  final String label;
  final String semanticLabel;
  final bool animate;
  final int order;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    child: Tooltip(
      message: semanticLabel,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: animate ? .72 : .72, end: animate ? 1 : .72),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : Duration(milliseconds: 360 + order * 115),
        curve: Curves.easeOutBack,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: Container(
          width: 54,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
            boxShadow: [
              BoxShadow(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: .08),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w800,
              fontFamily: 'monospace',
            ),
          ),
        ),
      ),
    ),
  );
}

class _VotingFlowPainter extends CustomPainter {
  const _VotingFlowPainter({required this.progress, required this.colors});

  final double progress;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final sources = [size.width * .23, size.width * .5, size.width * .77];
    final target = Offset(size.width / 2, 108);
    for (var index = 0; index < sources.length; index++) {
      final amount = (progress - index).clamp(0.0, 1.0).toDouble();
      if (amount <= 0) continue;
      final start = Offset(sources[index], 38);
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(start.dx, 63, target.dx, 70, target.dx, target.dy);
      final metric = path.computeMetrics().first;
      final endOffset = metric.length * amount;
      final visiblePath = metric.extractPath(0, endOffset);
      final color = colors[index];
      final glow = Paint()
        ..color = color.withValues(alpha: .14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      final edge = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      canvas
        ..drawPath(visiblePath, glow)
        ..drawPath(visiblePath, edge);
      final tangent = metric.getTangentForOffset(endOffset);
      if (tangent != null) {
        canvas.drawCircle(
          tangent.position,
          4.2,
          Paint()..color = color.withValues(alpha: .95),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _VotingFlowPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.colors != colors;
}
