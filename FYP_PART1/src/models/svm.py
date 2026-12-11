"""Support Vector Machine (SVM) training and hyperparameter tuning."""

from typing import Any
import numpy as np
import pandas as pd
from sklearn.inspection import permutation_importance
from sklearn.model_selection import GridSearchCV, StratifiedGroupKFold
from sklearn.pipeline import Pipeline
from sklearn.svm import SVC

from config import BEHAVIORAL_FEATURES, GROUP_COL, RANDOM_STATE
from src.evaluation.metrics import evaluate_predictions
from src.preprocessing.feature_engineering import build_preprocessing_pipeline


def train_svm(
    train_df: pd.DataFrame,
    test_df: pd.DataFrame,
    target_col: str,
) -> dict[str, Any]:
    """Train and tune an SVM classifier with RobustScaler and participant-grouped CV."""
    X_train = train_df[BEHAVIORAL_FEATURES]
    y_train = train_df[target_col].to_numpy()
    groups_train = train_df[GROUP_COL].to_numpy()

    X_test = test_df[BEHAVIORAL_FEATURES]
    y_test = test_df[target_col].to_numpy()

    prep = build_preprocessing_pipeline(scale=True, include_engineered=True)
    pipe = Pipeline([
        ("preprocess", prep),
        ("clf", SVC(probability=True, random_state=RANDOM_STATE)),
    ])

    param_grid = {
        "clf__kernel": ["rbf", "linear"],
        "clf__C": [0.1, 1.0, 5.0, 10.0],
        "clf__gamma": ["scale", 0.05, 0.1],
        "clf__class_weight": ["balanced", None],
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
    X_test_trans = best_model.named_steps["preprocess"].transform(X_test)
    perm = permutation_importance(
        best_model.named_steps["clf"],
        X_test_trans,
        y_test,
        scoring="f1_macro",
        n_repeats=10,
        random_state=RANDOM_STATE,
    )

    return {
        "model_name": "SVM",
        "estimator": best_model,
        "best_params": search.best_params_,
        "cv_best_macro_f1": round(float(search.best_score_), 4),
        "test_metrics": metrics,
        "feature_names": feature_names,
        "feature_importances": perm.importances_mean,
    }
