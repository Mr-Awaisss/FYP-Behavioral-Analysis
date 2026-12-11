"""XGBoost classifier training with participant-grouped CV and balanced sample weights."""

from typing import Any
import pandas as pd
from sklearn.model_selection import GridSearchCV, StratifiedGroupKFold
from sklearn.pipeline import Pipeline
from sklearn.utils.class_weight import compute_sample_weight
from xgboost import XGBClassifier

from config import BEHAVIORAL_FEATURES, GROUP_COL, RANDOM_STATE
from src.evaluation.metrics import evaluate_predictions
from src.preprocessing.feature_engineering import build_preprocessing_pipeline


def train_xgboost(
    train_df: pd.DataFrame,
    test_df: pd.DataFrame,
    target_col: str,
) -> dict[str, Any]:
    """Train and tune an XGBoost classifier with participant-grouped CV."""
    X_train = train_df[BEHAVIORAL_FEATURES]
    y_train = train_df[target_col].to_numpy()
    groups_train = train_df[GROUP_COL].to_numpy()
    sample_weights = compute_sample_weight(class_weight="balanced", y=y_train)

    X_test = test_df[BEHAVIORAL_FEATURES]
    y_test = test_df[target_col].to_numpy()

    prep = build_preprocessing_pipeline(scale=False, include_engineered=True)
    pipe = Pipeline([
        ("preprocess", prep),
        (
            "clf",
            XGBClassifier(
                objective="multi:softprob",
                num_class=3,
                eval_metric="mlogloss",
                random_state=RANDOM_STATE,
                n_jobs=1,
            ),
        ),
    ])

    param_grid = {
        "clf__n_estimators": [80, 150],
        "clf__max_depth": [2, 3, 4],
        "clf__learning_rate": [0.03, 0.08],
        "clf__subsample": [0.8],
        "clf__colsample_bytree": [0.8],
        "clf__reg_lambda": [1.0, 5.0],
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
    search.fit(X_train, y_train, groups=groups_train, clf__sample_weight=sample_weights)

    best_model = search.best_estimator_
    y_pred = best_model.predict(X_test)
    metrics = evaluate_predictions(y_test, y_pred)

    feature_names = list(
        best_model.named_steps["preprocess"].named_steps["engineer"].get_feature_names_out()
    )
    importances = best_model.named_steps["clf"].feature_importances_

    return {
        "model_name": "XGBoost",
        "estimator": best_model,
        "best_params": search.best_params_,
        "cv_best_macro_f1": round(float(search.best_score_), 4),
        "test_metrics": metrics,
        "feature_names": feature_names,
        "feature_importances": importances,
    }
