# StressLens Model Card

## Identity and intended use

- **Name:** Voting Ensemble
- **Artifact:** `assets/models/stress_model_final.onnx`
- **Application display version:** 1.0.8 (requested application label; not present in the metadata JSON)
- **Task:** classify the assessment inputs as Low, Moderate, or High stress.
- **Intended use:** educational reflection in the StressLens student-wellness project. It is not a diagnostic or clinical decision tool.

## Data

The project owner supplied the following verified details after the ML team inspected the final notebook and dataset: `S5_student_stress_level.csv` is an instructor-provided synthetic dataset with 2,200 rows and 14 columns (including respondent ID and target). It has 12 original assessment features; 10 are selected model inputs; four more features are engineered, making 14 final inputs. The target distribution is Low 35%, Moderate 40%, High 25%. No synthetic record is described as a real surveyed student. The owner reports a stratified 80/20 split: 1,760 training and 440 held-out test records, random state 42. Training used five-fold stratified cross-validation and GridSearchCV with macro F1 selection.

## Model and preprocessing

The ONNX artifact has 14 named float inputs, a string label output, and a three-value probability output in High/Low/Moderate order. The graph contains imputation and scaling operations. Feature formulas are mirrored from `assets/models/ml_utils_final.py`, which is the correct reference location and is not declared as a Flutter asset. The owner reports that the final model is a soft-voting classifier composed of Logistic Regression (C=1, balanced weights, 2,000 iterations), an SVM (C=0.1, linear kernel, gamma=scale, probability enabled, balanced weights), and Random Forest (200 estimators, no maximum depth, minimum leaf size 5, balanced weights). Soft voting averages their class probabilities with equal estimator weights.

The notebook/dataset details in this section were supplied by the project owner after the ML team inspected the final training artifacts. `stress_level_model_final_main.ipynb` and `S5_student_stress_level.csv` are not present locally; no claim is made that the assistant independently inspected those files. The training split and selection process were stratified 80/20 (1,760/440, random state 42), five-fold stratified cross-validation, and GridSearchCV using macro F1.

## Evaluation

Values reported in `model_metadata_final.json`:

| Metric | Value |
|---|---:|
| Accuracy | 69.77% |
| Macro precision | 69.92% |
| Macro recall | 70.85% |
| Macro F1 | 70.29% |
| Macro ROC-AUC | 0.8700 |

These original held-out test evaluation metrics are not an individual's chance of receiving a correct prediction. The ML team reported conversion agreement of 99.8% and maximum probability difference of 0.007225; the project has not independently reproduced these values. The owner reports Android scenarios successfully returned Low, Moderate, and High, which does not establish numerical equivalence or missing-value correctness.

The owner also supplied the notebook's tuned cross-validation macro F1 comparison: Voting 0.6949, Stacking 0.6947, Logistic Regression 0.6863, SVM 0.6843, Random Forest 0.6579, and Naive Bayes 0.6305. Voting was selected as highest; its 0.0002 lead over stacking is small and is not evidence of overwhelming superiority.

## Global permutation importance

Owner-supplied saved output from notebook cell 61 used held-out test macro F1, 20 repeats, and random state 42. Values are mean decreases in macro F1 when each feature is shuffled, not percentages of stress and not causal contributions.

| Feature | Mean decrease in macro F1 |
|---|---:|
| Sleep hours | 0.1592 |
| Deadlines this week | 0.1199 |
| Financial worry (1–5) | 0.1134 |
| Social support (1–5) | 0.0696 |
| Weekly exercise (minutes) | 0.0351 |
| Resting heart rate | 0.0340 |
| Daily screen time (hours) | 0.0304 |
| Current GWA | 0.0247 |
| Course units | 0.0114 |
| Caffeine (cups per day) | 0.0101 |
| Age | 0.0000 |
| Sex | 0.0000 |

Age and sex have zero importance because they are not selected model inputs. These global values use a separate method from the per-assessment reference-value occlusion explanations.

## Individual explanations

For a new ONNX prediction, the application holds the predicted class fixed and sequentially replaces each available original numeric model input with its supplied metadata reference value. It recomputes dependent engineered inputs and runs the same ONNX session. Contribution is baseline predicted-class probability minus the modified predicted-class probability. Results are signed percentage-point differences, ranked by absolute magnitude. The app skips unavailable inputs, including unknown heart rate or exercise, and names those omissions.

The metadata does not explain how its `reference_values` were derived. They are comparison anchors, not targets or health advice. Occlusion effects are model-sensitivity estimates, not causal effects, clinical findings, or additive SHAP values. Separately, the owner supplied verified global permutation importance from the final notebook's held-out test output: macro F1 scoring, 20 repeats, random state 42. The chart values are mean decreases in macro F1 when a feature is shuffled; they are not stress percentages or causal contributions. Age and sex each have zero importance because they are excluded from the selected model inputs.

## Limitations and privacy

The synthetic training population may not represent real students, predictions can be wrong, and reported performance is imperfect. The app is educational and non-diagnostic. ONNX inference and explanation scenarios run locally without network access. Assessment records are stored in SQLite, which this application does not encrypt. Optional Firestore sync is consent-based; account services and cloud sync may require connectivity.

Wellness suggestions are simple answer-based rules, separate from the model. Source review for those suggestions remains pending; no clinical thresholds, guarantees, or research citations are claimed.

## Sources

- Bundled `assets/models/model_metadata_final.json` and `assets/models/stress_model_final.onnx`.
- Local feature/explanation reference `assets/models/ml_utils_final.py` (not declared in Flutter assets and therefore not bundled by this project configuration).
- Project-owner report for the 2,200 synthetic-record count and Low/Moderate/High Android scenarios.
- Project-owner-supplied details from inspection of `stress_level_model_final_main.ipynb`, saved execution outputs, and `S5_student_stress_level.csv`: cells 33, 44, 47, 49, 51, and 61. The notebook and CSV are not locally present; these details are attributed to the project owner, not represented as independently inspected in this workspace.
- ML-team report for ONNX conversion agreement/discrepancy.
