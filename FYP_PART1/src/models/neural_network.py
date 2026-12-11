"""Neural Network (MLP) training with SMOTE in training folds and early stopping."""

from typing import Any
import numpy as np
import pandas as pd
from imblearn.over_sampling import SMOTE
from imblearn.pipeline import Pipeline as ImbPipeline
from sklearn.inspection import permutation_importance
from sklearn.model_selection import GridSearchCV, StratifiedGroupKFold
from sklearn.neural_network import MLPClassifier

from config import BEHAVIORAL_FEATURES, GROUP_COL, RANDOM_STATE
from src.evaluation.metrics import evaluate_predictions
from src.preprocessing.feature_engineering import build_preprocessing_pipeline


def train_neural_network(
    train_df: pd.DataFrame,
    test_df: pd.DataFrame,
    target_col: str,
) -> dict[str, Any]:
    """Train and tune a compact feedforward Neural Network (MLPClassifier).

    Uses SMOTE inside an imblearn Pipeline so oversampling occurs strictly
    within each training fold, preventing data leakage into validation or test sets.
    """
    X_train = train_df[BEHAVIORAL_FEATURES]
    y_train = train_df[target_col].to_numpy()
    groups_train = train_df[GROUP_COL].to_numpy()

    X_test = test_df[BEHAVIORAL_FEATURES]
    y_test = test_df[target_col].to_numpy()

    prep = build_preprocessing_pipeline(scale=True, include_engineered=True)
    pipe = ImbPipeline([
        *prep.steps,
        ("smote", SMOTE(random_state=RANDOM_STATE, k_neighbors=3)),
        (
            "clf",
            MLPClassifier(
                activation="relu",
                solver="adam",
                early_stopping=True,
                validation_fraction=0.15,
                n_iter_no_change=15,
                max_iter=500,
                random_state=RANDOM_STATE,
            ),
        ),
    ])

    param_grid = {
        "clf__hidden_layer_sizes": [(32,), (64, 32), (32, 16)],
        "clf__alpha": [0.001, 0.01, 0.1],
        "clf__learning_rate_init": [0.001, 0.005],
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

    feature_names = list(best_model.named_steps["engineer"].get_feature_names_out())
    X_test_trans = best_model[:-2].transform(X_test)
    perm = permutation_importance(
        best_model.named_steps["clf"],
        X_test_trans,
        y_test,
        scoring="f1_macro",
        n_repeats=10,
        random_state=RANDOM_STATE,
    )

    return {
        "model_name": "Neural Network",
        "estimator": best_model,
        "best_params": search.best_params_,
        "cv_best_macro_f1": round(float(search.best_score_), 4),
        "test_metrics": metrics,
        "feature_names": feature_names,
        "feature_importances": perm.importances_mean,
    }
