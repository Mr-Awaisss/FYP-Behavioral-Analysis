from sklearn.inspection import permutation_importance
from sklearn.model_selection import GridSearchCV, StratifiedGroupKFold
from sklearn.pipeline import Pipeline

from config import CV_FOLDS, FEATURES, GROUP_COL, LABELS, RANDOM_STATE
from src.evaluation.metrics import evaluate_predictions
from src.preprocessing.feature_engineering import build_preprocessing_pipeline


def grouped_folds(train, target):
    """Validate every training response once, keeping each participant in one fold."""
    cv = StratifiedGroupKFold(CV_FOLDS, shuffle=True, random_state=RANDOM_STATE)
    return cv.split(train, train[target], groups=train[GROUP_COL])


def train_classifier(train, test, target, name, classifier, grid):
    """Fit a preprocessing+classifier pipeline with StratifiedGroupKFold GridSearchCV."""
    columns = FEATURES[target]
    # Wrap preprocessing inside Pipeline so imputer/scaler fit only on each training fold
    pipeline = Pipeline([
        ("preprocess", build_preprocessing_pipeline()),
        ("clf", classifier),
    ])
    # Preserve class proportions while keeping each participant's rows in a single fold
    cv = list(grouped_folds(train, target))
    search = GridSearchCV(pipeline, grid, scoring="f1_macro", cv=cv, n_jobs=2)
    search.fit(train[columns], train[target])
    model = search.best_estimator_

    # Evaluate the best CV pipeline on the held-out unseen participants
    x, y = test[columns], test[target]
    importance = permutation_importance(
        model, x, y, scoring="f1_macro", n_repeats=3, random_state=RANDOM_STATE
    )
    return {
        "model_name": name,
        "estimator": model,
        "best_params": search.best_params_,
        "cv_best_macro_f1": round(float(search.best_score_), 4),
        "test_metrics": evaluate_predictions(y, model.predict(x), LABELS[target]),
        "feature_names": columns,
        "feature_importances": importance.importances_mean,
    }
