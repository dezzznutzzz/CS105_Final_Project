/// Training details supplied by the project owner after the ML team inspected
/// the final training notebook, saved outputs, dataset, and deployment metadata.
/// These are supplementary to, and do not replace, the runtime model metadata.
abstract final class ModelTrainingInfo {
  static const sourceAttribution =
      'Supplied by the project owner following ML-team inspection of stress_level_model_final_main.ipynb and S5_student_stress_level.csv.';
  static const sourceNotebook = 'stress_level_model_final_main.ipynb';
  static const sourceDataset = 'S5_student_stress_level.csv';
  static const sourceCells = <int>[33, 44, 47, 49, 51, 61];
  static const sourceCellAttribution =
      'Notebook cells 33, 44, 47, 49, 51, and 61, with saved outputs and final metadata; details supplied by the project owner.';

  static const datasetRows = 2200;
  static const datasetColumns = 14;
  static const originalAssessmentFeatures = 12;
  static const selectedOriginalFeatures = 10;
  static const engineeredFeatures = 4;
  static const totalModelInputs = 14;
  static const trainRows = 1760;
  static const testRows = 440;
  static const splitDescription = 'Stratified 80/20 split';
  static const randomState = 42;
  static const crossValidation = 'Five-fold stratified cross-validation';
  static const tuning = 'GridSearchCV; macro F1 selection criterion';

  static const classDistribution = <ModelClassShare>[
    ModelClassShare(label: 'Low', share: .35),
    ModelClassShare(label: 'Moderate', share: .40),
    ModelClassShare(label: 'High', share: .25),
  ];

  static const estimators = <ModelEstimatorInfo>[
    ModelEstimatorInfo(
      name: 'Logistic Regression',
      description:
          'A linear classifier that estimates class probabilities from a weighted combination of input features.',
      settings: 'C = 1 · balanced class weights · max iterations = 2,000',
      iconName: 'linear_scale',
    ),
    ModelEstimatorInfo(
      name: 'Support Vector Machine',
      description:
          'A margin-based classifier configured to estimate class probabilities for the soft vote.',
      settings:
          'C = 0.1 · linear kernel · gamma = scale · probability enabled · balanced class weights',
      iconName: 'space_dashboard',
    ),
    ModelEstimatorInfo(
      name: 'Random Forest',
      description:
          'An ensemble of decision trees whose predictions are combined for classification.',
      settings:
          '200 trees · unlimited maximum depth · min samples per leaf = 5 · balanced class weights',
      iconName: 'forest',
    ),
  ];

  static const ensembleName = 'Soft Voting Ensemble';
  static const ensembleDescription =
      'Combines the three classifiers’ predicted class probabilities with equal estimator weights.';

  static const crossValidationComparisons = <ModelCandidateScore>[
    ModelCandidateScore(name: 'Voting Ensemble', macroF1: .6949),
    ModelCandidateScore(name: 'Stacking Ensemble', macroF1: .6947),
    ModelCandidateScore(name: 'Logistic Regression', macroF1: .6863),
    ModelCandidateScore(name: 'SVM', macroF1: .6843),
    ModelCandidateScore(name: 'Random Forest', macroF1: .6579),
    ModelCandidateScore(name: 'Naive Bayes', macroF1: .6305),
  ];

  static const permutationRepeats = 20;
  static const permutationScoring = 'Macro F1';

  static const permutationImportance = <ModelFeatureImportance>[
    ModelFeatureImportance(name: 'sleep_hours', value: .1592),
    ModelFeatureImportance(name: 'deadlines_this_week', value: .1199),
    ModelFeatureImportance(name: 'financial_worry_1to5', value: .1134),
    ModelFeatureImportance(name: 'social_support_1to5', value: .0696),
    ModelFeatureImportance(name: 'weekly_exercise_min', value: .0351),
    ModelFeatureImportance(name: 'resting_heart_rate', value: .0340),
    ModelFeatureImportance(name: 'daily_screen_time_hrs', value: .0304),
    ModelFeatureImportance(name: 'current_gwa', value: .0247),
    ModelFeatureImportance(name: 'units_enrolled', value: .0114),
    ModelFeatureImportance(name: 'caffeine_cups_per_day', value: .0101),
    ModelFeatureImportance(name: 'age', value: 0),
    ModelFeatureImportance(name: 'sex', value: 0),
  ];
}

class ModelClassShare {
  const ModelClassShare({required this.label, required this.share});
  final String label;
  final double share;
}

class ModelEstimatorInfo {
  const ModelEstimatorInfo({
    required this.name,
    required this.description,
    required this.settings,
    required this.iconName,
  });
  final String name;
  final String description;
  final String settings;
  final String iconName;
}

class ModelCandidateScore {
  const ModelCandidateScore({required this.name, required this.macroF1});
  final String name;
  final double macroF1;
}

class ModelFeatureImportance {
  const ModelFeatureImportance({required this.name, required this.value});
  final String name;
  final double value;
}
