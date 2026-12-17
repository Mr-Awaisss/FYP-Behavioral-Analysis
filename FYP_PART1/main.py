"""End-to-end execution script for FYP Part 1: EDA, Preprocessing, Training, Evaluation, and Saving."""

import hashlib
import json
from datetime import datetime, timezone
import joblib
import sklearn
import pandas as pd

from config import (
    FEATURES, FILES, GROUP_COL,
    COMPARISON_OUTPUT_DIR,
    CONFIDENCE_MODELS_DIR,
    EVAL_OUTPUT_DIR,
    LABELS,
    RANDOM_STATE,
    TARGET_CONFIDENCE,
)
from src.data.eda import run_eda
from src.data.load_data import load_raw_dataset
from src.evaluation.visualization import (
    plot_confusion_matrix,
    plot_feature_importance,
    plot_model_comparison,
)
from src.models.random_forest import train_random_forest
from src.models.svm import train_svm
from src.preprocessing.clean_data import save_processed_splits



def _run_task(
    task_label: str,
    train_df: pd.DataFrame,
    test_df: pd.DataFrame,
    target_col: str,
    model_dir,
) -> tuple[pd.DataFrame, dict]:
    """Train RF and SVM for a single target task, evaluate, plot, and save best."""
    model_dir.mkdir(parents=True, exist_ok=True)
    EVAL_OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    COMPARISON_OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

    trainers = [train_random_forest, train_svm]
    results = []
    best_result = None
    best_score = -1.0

    for trainer in trainers:
        res = trainer(train_df, test_df, target_col)
        m = res["test_metrics"]
        slug = res["model_name"].lower().replace(" ", "_")
        task_slug = task_label.lower()

        plot_confusion_matrix(
            list(LABELS[target_col].values()), m["confusion_matrix"],
            title=f"{task_label} Prediction — {res['model_name']} Confusion Matrix",
            save_path=EVAL_OUTPUT_DIR / f"{task_slug}_{slug}_cm.png",
        )
        plot_feature_importance(
            res["feature_names"],
            res["feature_importances"],
            title=f"{task_label} Prediction — {res['model_name']} Top Features",
            save_path=EVAL_OUTPUT_DIR / f"{task_slug}_{slug}_feature_importance.png",
        )

        # Save individual evaluation report
        report_txt = (
            f"=== {task_label} Prediction: {res['model_name']} ===\n"
            f"Best CV Macro F1: {res['cv_best_macro_f1']}\n"
            f"Best Params: {res['best_params']}\n"
            f"Test Accuracy: {m['accuracy']}\n"
            f"Test Precision (Macro): {m['precision_macro']}\n"
            f"Test Recall (Macro): {m['recall_macro']}\n"
            f"Test Macro F1: {m['macro_f1']}\n"
            f"Test Weighted F1: {m['weighted_f1']}\n"
            f"Test Balanced Accuracy: {m['balanced_accuracy']}\n\n"
            f"Classification Report:\n{m['classification_report']}\n"
        )
        (EVAL_OUTPUT_DIR / f"{task_slug}_{slug}_report.txt").write_text(report_txt, encoding="utf-8")

        results.append({
            "model": res["model_name"],
            "cv_macro_f1": res["cv_best_macro_f1"],
            "accuracy": m["accuracy"],
            "precision_macro": m["precision_macro"],
            "recall_macro": m["recall_macro"],
            "macro_f1": m["macro_f1"],
            "weighted_f1": m["weighted_f1"],
            "balanced_accuracy": m["balanced_accuracy"],
            "best_params": str(res["best_params"]),
        })

        # Select the winning model by cross-validated Macro F1 (not raw accuracy)
        score = res["cv_best_macro_f1"]
        if score > best_score:
            best_score = score
            best_result = res

    # Save comparison table and bar chart across both models
    results_df = pd.DataFrame(results)
    results_df.to_csv(COMPARISON_OUTPUT_DIR / f"{task_label.lower()}_comparison.csv", index=False)
    plot_model_comparison(results_df, task_label)

    # Persist the best sklearn Pipeline (.joblib) and evaluation metadata (.json)
    best_path = model_dir / f"best_{task_label.lower()}_model.joblib"
    if best_result["model_name"] == "SVM":
        best_result["estimator"].set_params(clf__probability=True).fit(
            train_df[FEATURES[target_col]], train_df[target_col]
        )
    joblib.dump(best_result["estimator"], best_path)

    metadata = {
        "task": task_label,
        "dataset": FILES[target_col].name,
        "sha256": hashlib.sha256(FILES[target_col].read_bytes()).hexdigest(),
        "train_rows": len(train_df),
        "sklearn_version": sklearn.__version__,
        "train_participants": train_df[GROUP_COL].nunique(),
        "test_rows": len(test_df),
        "test_participants": test_df[GROUP_COL].nunique(),
        "best_model_name": best_result["model_name"],
        "best_params": {k: str(v) for k, v in best_result["best_params"].items()},
        "cv_best_macro_f1": best_result["cv_best_macro_f1"],
        "test_metrics": {k: v for k, v in best_result["test_metrics"].items() if k != "classification_report"},
        "target": target_col,
        "raw_input_features": FEATURES[target_col],
        "all_model_features": FEATURES[target_col],
        "label_mapping": LABELS[target_col],
        "random_state": RANDOM_STATE,
        "saved_at_utc": datetime.now(timezone.utc).isoformat(),
    }
    (model_dir / "metadata.json").write_text(json.dumps(metadata, indent=2), encoding="utf-8")
    return results_df, metadata


def main() -> None:
    """Run the full pipeline (load, EDA, split, train, evaluate, save) for confidence."""
    name, target, directory = "Confidence", TARGET_CONFIDENCE, CONFIDENCE_MODELS_DIR
    data = load_raw_dataset(target)
    run_eda(data, target)
    train, test = save_processed_splits(data, target)
    results, _ = _run_task(name, train, test, target, directory)
    # Print a clean, fixed-column comparison table to the console
    print(f"\n=== {name.upper()} PREDICTION COMPARISON ===")
    display_cols = [
        "model",
        "accuracy",
        "precision_macro",
        "recall_macro",
        "macro_f1",
        "balanced_accuracy",
    ]
    print(results[display_cols].to_string(index=False, float_format=lambda v: f"{v:.4f}"))


if __name__ == "__main__":
    main()
