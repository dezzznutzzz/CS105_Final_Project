import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/assessment_constants.dart';
import '../../core/repositories/assessment_repository.dart';
import '../../core/services/prediction/prediction_service.dart';
import '../../core/services/prediction/onnx_prediction_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/validators/assessment_validator.dart';
import '../../models/assessment_input.dart';
import '../../models/assessment_record.dart';
import '../../models/assessment_sync_status.dart';
import '../../models/prediction_result.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/wellness_illustration.dart';
import 'assessment_result_screen.dart';

class AssessmentScreen extends StatefulWidget {
  const AssessmentScreen({
    super.key,
    required this.predictionService,
    required this.assessmentRepository,
    required this.userId,
    required this.onNavigateHome,
    required this.isActive,
  });

  final PredictionService predictionService;
  final AssessmentRepository assessmentRepository;
  final String userId;
  final VoidCallback onNavigateHome;
  final bool isActive;

  @override
  State<AssessmentScreen> createState() => _AssessmentScreenState();
}

class _AssessmentScreenState extends State<AssessmentScreen> {
  static const _fieldOrder = [
    'age',
    'units_enrolled',
    'current_gwa',
    'deadlines_this_week',
    'sleep_hours',
    'resting_heart_rate',
    'daily_screen_time_hrs',
    'weekly_exercise_min',
    'caffeine_cups_per_day',
    'social_support_1to5',
    'financial_worry_1to5',
  ];

  final _scrollController = ScrollController();
  final Map<String, TextEditingController> _controllers = {
    for (final key in _fieldOrder) key: TextEditingController(),
  };
  final Map<String, String> _errors = {};
  int _step = 0;
  double _transitionDirection = 1;
  String? _sex;
  bool _heartRateUnknown = false;
  bool _exerciseUnknown = false;
  bool _isSubmitting = false;
  int _requestGeneration = 0;

  Map<String, String> get _values => {
    for (final entry in _controllers.entries) entry.key: entry.value.text,
  };

  bool get _hasAnswers =>
      _sex != null ||
      _heartRateUnknown ||
      _exerciseUnknown ||
      _controllers.values.any(
        (controller) => controller.text.trim().isNotEmpty,
      );

  @override
  void didUpdateWidget(covariant AssessmentScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive && !widget.isActive) {
      _requestGeneration++;
      _isSubmitting = false;
    }
  }

  @override
  void dispose() {
    _requestGeneration++;
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _scrollController.dispose();
    super.dispose();
  }

  void _updateValue(String key, String value) {
    setState(() {
      _errors.remove(key);
      _controllers[key]!.value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
    });
  }

  bool _validateCurrentStep() {
    final errors = AssessmentValidator.validateStep(
      step: _step,
      values: _values,
      sex: _sex,
      heartRateUnknown: _heartRateUnknown,
      exerciseUnknown: _exerciseUnknown,
    );
    setState(() {
      _errors
        ..removeWhere((key, _) => _keysForStep(_step).contains(key))
        ..addAll(errors);
    });
    if (errors.isNotEmpty) {
      _scrollController.animateTo(
        0,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
      return false;
    }
    return true;
  }

  List<String> _keysForStep(int step) => switch (step) {
    0 => const ['age', 'sex'],
    1 => const ['units_enrolled', 'current_gwa', 'deadlines_this_week'],
    2 => const [
      'sleep_hours',
      'resting_heart_rate',
      'daily_screen_time_hrs',
      'weekly_exercise_min',
      'caffeine_cups_per_day',
    ],
    3 => const ['social_support_1to5', 'financial_worry_1to5'],
    _ => const [],
  };

  void _continue() {
    FocusScope.of(context).unfocus();
    if (!_validateCurrentStep()) return;
    setState(() {
      _transitionDirection = 1;
      _step = (_step + 1).clamp(0, 4);
    });
    _scrollController.jumpTo(0);
  }

  void _back() {
    FocusScope.of(context).unfocus();
    setState(() {
      _transitionDirection = -1;
      _step = (_step - 1).clamp(0, 4);
    });
    _scrollController.jumpTo(0);
  }

  Future<void> _startOver() async {
    if (_hasAnswers) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              boxShadow: [
                BoxShadow(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: .12),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.outlineVariant.withValues(alpha: .65),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.restart_alt_rounded,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Start over?',
                  style: Theme.of(dialogContext).textTheme.headlineSmall,
                ),
                const SizedBox(height: 9),
                Text(
                  'Your unfinished answers will be cleared. You can keep them and continue later.',
                  style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: .78),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Theme.of(
                            context,
                          ).colorScheme.onSurface,
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                          minimumSize: const Size.fromHeight(50),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: const Text(
                          'Keep answers',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        style: FilledButton.styleFrom(
                          backgroundColor: Theme.of(
                            dialogContext,
                          ).colorScheme.error,
                          foregroundColor: Theme.of(
                            context,
                          ).colorScheme.onPrimary,
                          minimumSize: const Size.fromHeight(50),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: const Text(
                          'Discard',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      if (discard != true || !mounted) return;
    }
    _resetDraft();
  }

  void _resetDraft() {
    _requestGeneration++;
    setState(() {
      for (final controller in _controllers.values) {
        controller.clear();
      }
      _errors.clear();
      _sex = null;
      _heartRateUnknown = false;
      _exerciseUnknown = false;
      _isSubmitting = false;
      _transitionDirection = -1;
      _step = 0;
    });
    _scrollController.jumpTo(0);
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final errors = AssessmentValidator.validateAll(
      values: _values,
      sex: _sex,
      heartRateUnknown: _heartRateUnknown,
      exerciseUnknown: _exerciseUnknown,
    );
    setState(
      () => _errors
        ..clear()
        ..addAll(errors),
    );
    if (errors.isNotEmpty) {
      final firstInvalidStep = List.generate(
        4,
        (index) => index,
      ).firstWhere((index) => _keysForStep(index).any(errors.containsKey));
      setState(() {
        _transitionDirection = -1;
        _step = firstInvalidStep;
      });
      _scrollController.jumpTo(0);
      return;
    }

    final rawAssessment = _buildAssessment();
    assert(rawAssessment.toRawFeatureMap().length == 12);
    final request = ++_requestGeneration;
    setState(() => _isSubmitting = true);

    late final PredictionResult result;
    try {
      result = await widget.predictionService.predict(rawAssessment);
    } catch (error) {
      if (!mounted || request != _requestGeneration || !widget.isActive) return;
      setState(() => _isSubmitting = false);
      final message = error is PredictionServiceException
          ? error.message
          : 'We could not prepare an on-device result. Your answers are preserved; please retry.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(label: 'Retry', onPressed: () => _submit()),
          ),
        );
      return;
    }

    if (!mounted || request != _requestGeneration || !widget.isActive) return;
    AssessmentRecord? record;
    var saveFailed = false;
    try {
      record = await widget.assessmentRepository.createCompletedRecord(
        widget.userId,
        result,
      );
      record = await widget.assessmentRepository.saveCompletedRecord(record);
    } catch (_) {
      saveFailed = true;
      record ??= AssessmentRecord.create(
        userId: widget.userId,
        prediction: result,
        syncStatus: AssessmentSyncStatus.localOnly,
      );
    }
    if (!mounted || request != _requestGeneration || !widget.isActive) return;
    setState(() => _isSubmitting = false);
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => AssessmentResultScreen(
          result: result,
          record: record,
          repository: widget.assessmentRepository,
          initialSaveFailed: saveFailed,
          onRetryExplanation: widget.predictionService is OnnxPredictionService
              ? () => (widget.predictionService as OnnxPredictionService)
                    .explainExisting(result)
              : null,
          onBackHome: () {
            widget.onNavigateHome();
            Navigator.of(context).pop();
          },
          onTakeAnother: () {
            Navigator.of(context).pop();
            _resetDraft();
          },
        ),
      ),
    );
  }

  AssessmentInput _buildAssessment() => AssessmentInput(
    age: int.parse(_controllers['age']!.text),
    sex: _sex!,
    unitsEnrolled: int.parse(_controllers['units_enrolled']!.text),
    currentGwa: double.parse(_controllers['current_gwa']!.text),
    sleepHours: double.parse(_controllers['sleep_hours']!.text),
    restingHeartRate: _heartRateUnknown
        ? null
        : int.parse(_controllers['resting_heart_rate']!.text),
    dailyScreenTimeHours: double.parse(
      _controllers['daily_screen_time_hrs']!.text,
    ),
    weeklyExerciseMinutes: _exerciseUnknown
        ? null
        : double.parse(_controllers['weekly_exercise_min']!.text),
    deadlinesThisWeek: int.parse(_controllers['deadlines_this_week']!.text),
    caffeineCupsPerDay: int.parse(_controllers['caffeine_cups_per_day']!.text),
    socialSupportRating: int.parse(_controllers['social_support_1to5']!.text),
    financialWorryRating: int.parse(_controllers['financial_worry_1to5']!.text),
  );

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final stepNames = AssessmentConstants.steps;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stress assessment'),
        actions: [
          IconButton(
            tooltip: 'Start over',
            onPressed: _startOver,
            icon: const Icon(Icons.restart_alt_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
                  child: _ProgressHeader(step: _step, steps: stepNames),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _wellnessBanner(),
                        const SizedBox(height: 20),
                        AnimatedSwitcher(
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 300),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) =>
                              FadeTransition(
                                opacity: animation,
                                child: SlideTransition(
                                  position: Tween<Offset>(
                                    begin: Offset(
                                      .035 * _transitionDirection,
                                      0,
                                    ),
                                    end: Offset.zero,
                                  ).animate(animation),
                                  child: child,
                                ),
                              ),
                          child: KeyedSubtree(
                            key: ValueKey(_step),
                            child: _buildCurrentStep(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _NavigationActions(
                  isFirst: _step == 0,
                  isReview: _step == 4,
                  isSubmitting: _isSubmitting,
                  onBack: _back,
                  onContinue: _continue,
                  onSubmit: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _wellnessBanner() {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 8, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: dark
              ? [AppColors.darkHeroStart, AppColors.darkHeroEnd]
              : [AppColors.primary, const Color(0xFF216A66)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'A gentle check-in',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 5),
                Text(
                  'Take your time. Your answers stay on this device during this session.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: .92),
                  ),
                ),
              ],
            ),
          ),
          const WellnessIllustration(compact: true),
        ],
      ),
    );
  }

  Widget _buildCurrentStep() => switch (_step) {
    0 => _aboutYouStep(),
    1 => _academicStep(),
    2 => _dailyHabitsStep(),
    3 => _wellbeingStep(),
    _ => _reviewStep(),
  };

  Widget _stepHeading(String eyebrow, String title, String description) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow.toUpperCase(),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 7),
          Text(description, style: Theme.of(context).textTheme.bodyMedium),
        ],
      );

  Widget _aboutYouStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _stepHeading(
        'Step 1 · About you',
        'A little about you',
        'Age and sex stay in your assessment record, but are not used by the prediction model.',
      ),
      const SizedBox(height: 20),
      _StepCard(
        icon: Icons.cake_outlined,
        title: 'Age',
        subtitle: 'Enter your age in years.',
        child: Row(
          children: [
            _StepperButton(
              icon: Icons.remove_rounded,
              label: 'Decrease age',
              onPressed: () => _adjustInteger('age', -1, minimum: 1),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _numberField(
                keyName: 'age',
                label: 'Age in years',
                hint: '17–25',
                integer: true,
                centered: true,
              ),
            ),
            const SizedBox(width: 12),
            _StepperButton(
              icon: Icons.add_rounded,
              label: 'Increase age',
              onPressed: () => _adjustInteger('age', 1, maximum: 120),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _StepCard(
        icon: Icons.wc_outlined,
        title: 'Sex category',
        child: Column(
          children: [
            for (final category in AssessmentConstants.sexCategories)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ChoiceTile(
                  label: category,
                  icon: category == 'Male'
                      ? Icons.male_rounded
                      : Icons.female_rounded,
                  selected: _sex == category,
                  onTap: () => setState(() {
                    _sex = category;
                    _errors.remove('sex');
                  }),
                ),
              ),
            _fieldError('sex'),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _notice(
        'Educational use only',
        'StressLens supports reflection on student wellness. It is not a medical assessment or diagnosis.',
        Icons.favorite_outline_rounded,
      ),
    ],
  );

  Widget _academicStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _stepHeading(
        'Step 2 · Academic life',
        'Your study load',
        'Share a snapshot of your current academic week.',
      ),
      const SizedBox(height: 20),
      _StepCard(
        icon: Icons.menu_book_outlined,
        title: 'Units enrolled',
        subtitle: 'Total units you are taking this term.',
        child: _numberField(
          keyName: 'units_enrolled',
          label: 'Units',
          hint: '15–26 units',
          integer: true,
          suffix: 'units',
        ),
      ),
      const SizedBox(height: 14),
      _StepCard(
        icon: Icons.grade_outlined,
        title: 'Current GWA',
        subtitle:
            'General Weighted Average, using your school’s grading scale. Enter the numeric value as shown in your records.',
        child: _numberField(
          keyName: 'current_gwa',
          label: 'GWA',
          hint: '1.00–3.00',
          integer: false,
        ),
      ),
      const SizedBox(height: 14),
      _StepCard(
        icon: Icons.event_note_outlined,
        title: 'Deadlines this week',
        subtitle: 'Count deadlines due from today through the next 7 days.',
        child: _numberField(
          keyName: 'deadlines_this_week',
          label: 'Number of deadlines',
          hint: '0–12',
          integer: true,
          suffix: 'deadlines',
        ),
      ),
    ],
  );

  Widget _dailyHabitsStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _stepHeading(
        'Step 3 · Daily habits',
        'Everyday rhythms',
        'Use your best estimate. These are self-reported patterns, not health targets.',
      ),
      const SizedBox(height: 20),
      _StepCard(
        icon: Icons.bedtime_outlined,
        title: 'Average sleep',
        subtitle: 'Average hours of sleep per night.',
        child: _sliderField(
          keyName: 'sleep_hours',
          label: 'Sleep hours',
          min: 0,
          max: 24,
          divisions: 48,
          unit: 'hours/night',
          hint: '2.5–10 hours',
        ),
      ),
      const SizedBox(height: 14),
      _StepCard(
        icon: Icons.monitor_heart_outlined,
        title: 'Resting heart rate',
        subtitle: 'Beats per minute while resting, if known.',
        child: Column(
          children: [
            _numberField(
              keyName: 'resting_heart_rate',
              label: 'Heart rate',
              hint: '52–113',
              integer: true,
              suffix: 'bpm',
              enabled: !_heartRateUnknown,
            ),
            _unknownToggle(
              label: 'I don’t know this value',
              value: _heartRateUnknown,
              onChanged: (value) => setState(() {
                _heartRateUnknown = value;
                if (value) {
                  _controllers['resting_heart_rate']!.clear();
                  _errors.remove('resting_heart_rate');
                }
              }),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _StepCard(
        icon: Icons.phone_android_rounded,
        title: 'Daily screen time',
        subtitle: 'Average total hours per day across your devices.',
        child: _sliderField(
          keyName: 'daily_screen_time_hrs',
          label: 'Screen time',
          min: 0,
          max: 24,
          divisions: 48,
          unit: 'hours/day',
          hint: '0.5–18 hours',
        ),
      ),
      const SizedBox(height: 14),
      _StepCard(
        icon: Icons.directions_run_rounded,
        title: 'Weekly exercise',
        subtitle: 'Total minutes of exercise in a typical week, if known.',
        child: Column(
          children: [
            _numberField(
              keyName: 'weekly_exercise_min',
              label: 'Exercise time',
              hint: '0–600',
              integer: false,
              suffix: 'min/week',
              enabled: !_exerciseUnknown,
            ),
            _unknownToggle(
              label: 'I don’t know this value',
              value: _exerciseUnknown,
              onChanged: (value) => setState(() {
                _exerciseUnknown = value;
                if (value) {
                  _controllers['weekly_exercise_min']!.clear();
                  _errors.remove('weekly_exercise_min');
                }
              }),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _StepCard(
        icon: Icons.coffee_outlined,
        title: 'Caffeine',
        subtitle: 'Cups per day on an average day.',
        child: _numberField(
          keyName: 'caffeine_cups_per_day',
          label: 'Cups per day',
          hint: '0–7 cups',
          integer: true,
          suffix: 'cups/day',
        ),
      ),
      const SizedBox(height: 14),
      _notice(
        'Unknown values stay unknown',
        'Unknown heart rate or exercise values are passed as missing to the model’s embedded imputer. The app does not substitute zero or another value.',
        Icons.info_outline_rounded,
      ),
    ],
  );

  Widget _wellbeingStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _stepHeading(
        'Step 4 · Personal well-being',
        'How supported do you feel?',
        'Choose the number that best reflects your experience right now.',
      ),
      const SizedBox(height: 20),
      _ratingCard(
        keyName: 'social_support_1to5',
        title: 'Social support',
        subtitle: '1 means very low support; 5 means very high support.',
        lowLabel: 'Very low',
        highLabel: 'Very high',
      ),
      const SizedBox(height: 14),
      _ratingCard(
        keyName: 'financial_worry_1to5',
        title: 'Financial worry',
        subtitle: '1 means very low worry; 5 means very high worry.',
        lowLabel: 'Very low',
        highLabel: 'Very high',
      ),
      const SizedBox(height: 14),
      _notice(
        'Rating descriptions',
        'The rating direction and descriptions follow provisional implementation assumptions and must be confirmed against dataset documentation or by the model training team.',
        Icons.lightbulb_outline_rounded,
      ),
    ],
  );

  Widget _reviewStep() {
    final allErrors = AssessmentValidator.validateAll(
      values: _values,
      sex: _sex,
      heartRateUnknown: _heartRateUnknown,
      exerciseUnknown: _exerciseUnknown,
    );
    if (allErrors.isNotEmpty && _errors.isEmpty) _errors.addAll(allErrors);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeading(
          'Step 5 · Review',
          'Check your answers',
          'You can return to any section and make changes before preparing your assessment.',
        ),
        const SizedBox(height: 20),
        _reviewSection('About you', 0, [
          _reviewRow('Age', _text('age', 'years'), 'age'),
          _reviewRow('Sex category', _sex ?? 'Not selected', 'sex'),
        ]),
        _reviewSection('Academic life', 1, [
          _reviewRow(
            'Units enrolled',
            _text('units_enrolled', 'units'),
            'units_enrolled',
          ),
          _reviewRow('Current GWA', _text('current_gwa', ''), 'current_gwa'),
          _reviewRow(
            'Deadlines this week',
            _text('deadlines_this_week', ''),
            'deadlines_this_week',
          ),
        ]),
        _reviewSection('Daily habits', 2, [
          _reviewRow(
            'Average sleep',
            _text('sleep_hours', 'hours/night'),
            'sleep_hours',
          ),
          _reviewRow(
            'Resting heart rate',
            _heartRateUnknown ? 'Unknown' : _text('resting_heart_rate', 'bpm'),
            'resting_heart_rate',
          ),
          _reviewRow(
            'Daily screen time',
            _text('daily_screen_time_hrs', 'hours/day'),
            'daily_screen_time_hrs',
          ),
          _reviewRow(
            'Weekly exercise',
            _exerciseUnknown
                ? 'Unknown'
                : _text('weekly_exercise_min', 'min/week'),
            'weekly_exercise_min',
          ),
          _reviewRow(
            'Caffeine',
            _text('caffeine_cups_per_day', 'cups/day'),
            'caffeine_cups_per_day',
          ),
        ]),
        _reviewSection('Personal well-being', 3, [
          _reviewRow(
            'Social support',
            _text('social_support_1to5', 'of 5'),
            'social_support_1to5',
          ),
          _reviewRow(
            'Financial worry',
            _text('financial_worry_1to5', 'of 5'),
            'financial_worry_1to5',
          ),
        ]),
        _notice(
          'No prediction is generated yet',
          'This step prepares your raw assessment answers only. Prediction functionality will be introduced in a subsequent phase.',
          Icons.auto_awesome_outlined,
        ),
      ],
    );
  }

  String _text(String key, String unit) {
    final value = _controllers[key]!.text.trim();
    return unit.isEmpty || value.isEmpty ? value : '$value $unit';
  }

  Widget _reviewSection(String title, int step, List<Widget> rows) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 12, 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() {
                  _transitionDirection = -1;
                  _step = step;
                }),
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: const Text('Edit'),
              ),
            ],
          ),
          ...rows,
        ],
      ),
    ),
  );

  Widget _reviewRow(String label, String value, String keyName) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value.isEmpty ? 'Not entered' : value,
                textAlign: TextAlign.end,
              ),
              if (_errors.containsKey(keyName))
                Text(
                  _errors[keyName]!,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _numberField({
    required String keyName,
    required String label,
    required String hint,
    required bool integer,
    String? suffix,
    bool enabled = true,
    bool centered = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TextField(
        controller: _controllers[keyName],
        enabled: enabled,
        textAlign: centered ? TextAlign.center : TextAlign.start,
        style: _assessmentInputTextStyle(),
        keyboardType: TextInputType.numberWithOptions(decimal: !integer),
        inputFormatters: [
          FilteringTextInputFormatter.allow(
            integer ? RegExp(r'^\d*$') : RegExp(r'^\d*\.?\d*'),
          ),
        ],
        decoration: _assessmentInputDecoration(
          labelText: label,
          hintText: hint,
          suffixText: suffix,
          errorText: _errors[keyName],
        ),
        onChanged: (value) => setState(() => _errors.remove(keyName)),
      ),
    ],
  );

  Widget _sliderField({
    required String keyName,
    required String label,
    required double min,
    required double max,
    required int divisions,
    required String unit,
    required String hint,
  }) {
    final raw = _controllers[keyName]!.text;
    final selected = double.tryParse(raw);
    final value = selected ?? (min + max) / 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.labelLarge),
            ),
            Text(
              selected == null
                  ? 'Not selected'
                  : '${_formatNumber(value)} $unit',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
        Slider(
          min: min,
          max: max,
          divisions: divisions,
          value: value.clamp(min, max),
          semanticFormatterCallback: (value) => '${_formatNumber(value)} $unit',
          onChanged: (value) => _updateValue(keyName, _formatNumber(value)),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('0 $unit', style: Theme.of(context).textTheme.bodySmall),
            Text(hint, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _controllers[keyName],
          style: _assessmentInputTextStyle(),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
          ],
          decoration: _assessmentInputDecoration(
            labelText: '$label · exact value',
            hintText: hint,
            suffixText: unit,
            errorText: _errors[keyName],
          ),
          onChanged: (_) => setState(() => _errors.remove(keyName)),
        ),
      ],
    );
  }

  TextStyle? _assessmentInputTextStyle() =>
      Theme.of(context).textTheme.bodyLarge?.copyWith(
        color: Theme.of(context).colorScheme.onSurface,
        fontSize: 16,
        fontWeight: FontWeight.w500,
      );

  InputDecoration _assessmentInputDecoration({
    required String labelText,
    required String hintText,
    String? suffixText,
    String? errorText,
  }) {
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(
        color: Theme.of(
          context,
        ).colorScheme.outlineVariant.withValues(alpha: .82),
      ),
    );
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      suffixText: suffixText,
      errorText: errorText,
      filled: true,
      fillColor: Theme.of(context).colorScheme.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      labelStyle: TextStyle(
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .72),
        fontWeight: FontWeight.w500,
      ),
      hintStyle: TextStyle(
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .42),
        fontSize: 14,
      ),
      suffixStyle: TextStyle(
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .62),
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      border: outline,
      enabledBorder: outline,
      disabledBorder: outline,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.primary,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Theme.of(context).colorScheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.error,
          width: 1.5,
        ),
      ),
    );
  }

  String _formatNumber(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toStringAsFixed(1);

  Widget _unknownToggle({
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => CheckboxListTile(
    contentPadding: EdgeInsets.zero,
    controlAffinity: ListTileControlAffinity.leading,
    title: Text(label, style: Theme.of(context).textTheme.bodyMedium),
    value: value,
    onChanged: (value) => onChanged(value ?? false),
  );

  Widget _ratingCard({
    required String keyName,
    required String title,
    required String subtitle,
    required String lowLabel,
    required String highLabel,
  }) {
    final selected = int.tryParse(_controllers[keyName]!.text);
    return _StepCard(
      icon: Icons.tune_rounded,
      title: title,
      subtitle: subtitle,
      child: Column(
        children: [
          Row(
            children: [
              for (var rating = 1; rating <= 5; rating++) ...[
                if (rating > 1) const SizedBox(width: 8),
                Expanded(
                  child: _RatingChoice(
                    value: rating,
                    selected: selected == rating,
                    onTap: () => _updateValue(keyName, '$rating'),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Text(lowLabel), Text(highLabel)],
          ),
          _fieldError(keyName),
        ],
      ),
    );
  }

  Widget _fieldError(String keyName) {
    final error = _errors[keyName];
    return AnimatedSize(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      child: error == null
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 16,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      error,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _notice(String title, String message, IconData icon) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Theme.of(
        context,
      ).colorScheme.outlineVariant.withValues(alpha: .48),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                message,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(height: 1.4),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  void _adjustInteger(String keyName, int delta, {int? minimum, int? maximum}) {
    final current = int.tryParse(_controllers[keyName]!.text);
    final next = ((current ?? (delta < 0 ? 18 : 16)) + delta).clamp(
      minimum ?? 1,
      maximum ?? 120,
    );
    _updateValue(keyName, '$next');
  }
}

class _ProgressHeader extends StatelessWidget {
  const _ProgressHeader({required this.step, required this.steps});

  final int step;
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Step ${step + 1} of ${steps.length}',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            Text(steps[step], style: theme.textTheme.labelLarge),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: TweenAnimationBuilder<double>(
            key: ValueKey(step),
            tween: Tween(
              begin: step == 0 ? 0 : step / steps.length,
              end: (step + 1) / steps.length,
            ),
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 380),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 8,
              backgroundColor: Theme.of(context).colorScheme.outlineVariant,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.icon,
    required this.title,
    required this.child,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 9),
            Text(
              subtitle!,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(height: 1.4),
            ),
          ],
          const SizedBox(height: 15),
          child,
        ],
      ),
    ),
  );
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180),
    decoration: BoxDecoration(
      color: selected
          ? Theme.of(context).colorScheme.outlineVariant.withValues(alpha: .72)
          : Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(
        color: selected
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.outlineVariant,
        width: selected ? 1.6 : 1,
      ),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 160),
              child: Icon(
                selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                key: ValueKey(selected),
                color: selected
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _RatingChoice extends StatelessWidget {
  const _RatingChoice({
    required this.value,
    required this.selected,
    required this.onTap,
  });

  final int value;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: 'Rating $value of 5${selected ? ', selected' : ''}',
    child: AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 160),
      height: 48,
      decoration: BoxDecoration(
        color: selected
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Center(
          child: Text(
            '$value',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: selected
                  ? Theme.of(context).colorScheme.onPrimary
                  : Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
      ),
    ),
  );
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
    tooltip: label,
    onPressed: onPressed,
    icon: Icon(icon),
  );
}

class _NavigationActions extends StatelessWidget {
  const _NavigationActions({
    required this.isFirst,
    required this.isReview,
    required this.isSubmitting,
    required this.onBack,
    required this.onContinue,
    required this.onSubmit,
  });

  final bool isFirst;
  final bool isReview;
  final bool isSubmitting;
  final VoidCallback onBack;
  final VoidCallback onContinue;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 14),
      child: Row(
        children: [
          if (!isFirst) ...[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Back'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            flex: isFirst ? 1 : 2,
            child: PrimaryButton(
              label: isReview ? 'Prepare assessment' : 'Continue',
              icon: isReview
                  ? Icons.check_rounded
                  : Icons.arrow_forward_rounded,
              onPressed: isReview ? onSubmit : onContinue,
              isLoading: isSubmitting,
            ),
          ),
        ],
      ),
    ),
  );
}
