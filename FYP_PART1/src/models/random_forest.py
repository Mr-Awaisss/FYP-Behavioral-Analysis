"""Random Forest classifier training and hyperparameter tuning."""

from typing import Any
import numpy as np
import pandas as pd
from sklearn.ensemble import RandomForestClassifier
from sklearn.model_selection import GridSearchCV, StratifiedGroupKFold
from sklearn.pipeline import Pipeline

from config import BEHAVIORAL_FEATURES, GROUP_COL, RANDOM_STATE
from src.evaluation.metrics import evaluate_predictions
from src.preprocessing.feature_engineering import build_preprocessing_pipeline


def train_random_forest(
    train_df: pd.DataFrame,
    test_df: pd.DataFrame,
    target_col: str,
) -> dict[str, Any]:
    """Train and tune a Random Forest classifier with participant-grouped CV."""
    X_train = train_df[BEHAVIORAL_FEATURES]
    y_train = train_df[target_col].to_numpy()
    groups_train = train_df[GROUP_COL].to_numpy()

    X_test = test_df[BEHAVIORAL_FEATURES]
    y_test = test_df[target_col].to_numpy()

    prep = build_preprocessing_pipeline(scale=False, include_engineered=True)
    pipe = Pipeline([
        ("preprocess", prep),
        ("clf", RandomForestClassifier(random_state=RANDOM_STATE, n_jobs=1)),
    ])

    param_grid = {
        "clf__n_estimators": [100, 200],
        "clf__max_depth": [4, 6, 10, None],
        "clf__min_samples_leaf": [1, 3, 5],
        "clf__class_weight": ["balanced", "balanced_subsample", None],
    }

    cv = StratifiedGroupKFold(n_splits=4, shuffle=True, random_state=RANDOM_STATE)
    search = GridSearchCV(
        estimator=pipe,
        param_grid=param_grid,
        scoring="f1_macro",
        cv=cv,
        n_jobs=-1,
        refit=True,
    )
    search.fit(X_train, y_train, groups=groups_train)

    best_model = search.best_estimator_
    y_pred = best_model.predict(X_test)
    metrics = evaluate_predictions(y_test, y_pred)

    feature_names = list(best_model.named_steps["preprocess"].named_steps["engineer"].get_feature_names_out())
    importances = best_model.named_steps["clf"].feature_importances_

    return {
        "model_name": "Random Forest",
        "estimator": best_model,
        "best_params": search.best_params_,
        "cv_best_macro_f1": round(float(search.best_score_), 4),
        "test_metrics": metrics,
        "feature_names": feature_names,
        "feature_importances": importances,
    }
