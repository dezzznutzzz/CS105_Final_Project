# Dataset input contract

## Dataset details and verification source

The project owner reports that `S5_student_stress_level.csv` was independently verified through the ChatGPT project environment. The reported findings are 2,200 records, 14 columns, 12 candidate input features, three target classifications, and the observed ranges and missing values below. The CSV itself is not present in this workspace, so Codex did not independently inspect the source file; these are **externally verified observations as reported by the project owner**.

| Raw feature | Type | Reported observed range |
|---|---|---:|
| `age` | Integer | 17–25 |
| `sex` | Category | Male, Female |
| `units_enrolled` | Integer | 15–26 |
| `current_gwa` | Decimal | 1.00–3.00 |
| `sleep_hours` | Decimal | 2.5–10 |
| `resting_heart_rate` | Integer | 52–113 |
| `daily_screen_time_hrs` | Decimal | 0.5–18 |
| `weekly_exercise_min` | Decimal | 0–600 |
| `deadlines_this_week` | Integer | 0–12 |
| `caffeine_cups_per_day` | Integer | 0–7 |
| `social_support_1to5` | Integer | 1–5 |
| `financial_worry_1to5` | Integer | 1–5 |

`respondent_id` is an identifier and `stress_level` is the target (Low, Moderate, High); neither is included in raw assessment inputs. The owner-reported verification found 88 missing values each for resting heart rate and weekly exercise, and no missing values in the other columns. The owner also reports that the supplied feature ranges match the source CSV.

## Provisional implementation assumptions

- Observed ranges are provisional model-coverage bounds, not medical or healthy-value thresholds. Physically plausible values outside the observed range receive a separate unsupported-coverage error.
- Available sex choices match the reported categories Male and Female. The assessment requires one supported selection; no additional category is inferred.
- Social support is interpreted from 1 (very low) to 5 (very high); financial worry from 1 (very low) to 5 (very high). These directions await confirmation from source documentation or the model training team.
- Unknown heart rate and exercise are represented as `null`. No imputation or model handling is provided. Prediction must remain unavailable for unknown values until the training team defines missing-value support.
- ONNX feature order, categorical encoding, scaling, imputation, and training-time preprocessing are not defined here.
