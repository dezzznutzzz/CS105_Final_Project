
import numpy as np
import pandas as pd

def add_features(X):
    """Add engineered features. Works on a DataFrame with the original columns."""
    X = X.copy()
    X["sleep_deficit"] = (7 - X["sleep_hours"]).clip(lower=0)
    X["deadlines_per_unit"] = X["deadlines_this_week"] / X["units_enrolled"].replace(0, np.nan)
    X["worry_support_gap"] = X["financial_worry_1to5"] - X["social_support_1to5"]
    X["deadline_sleep_pressure"] = X["deadlines_this_week"] * X["sleep_deficit"]
    return X

def explain_prediction(model, row, reference, top_k=5):
    """Local, model-agnostic explanation (occlusion): replace one input at a time with a
    typical reference value and measure how much the predicted-class probability drops.
    Positive contribution = the feature pushed the prediction toward the predicted class."""
    proba = model.predict_proba(row)[0]
    classes = list(model.classes_)
    k = int(np.argmax(proba))
    rows = []
    for col in row.columns:
        alt = row.copy()
        alt[col] = reference[col]
        rows.append((col, row[col].iloc[0], proba[k] - model.predict_proba(alt)[0][k]))
    out = pd.DataFrame(rows, columns=["feature", "value", "contribution"])
    out = out.reindex(out["contribution"].abs().sort_values(ascending=False).index)
    return classes[k], dict(zip(classes, proba)), out.head(top_k).reset_index(drop=True)
