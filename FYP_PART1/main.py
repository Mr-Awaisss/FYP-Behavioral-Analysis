"""End-to-end execution script for FYP Part 1: EDA, Preprocessing, Training, Evaluation, and Saving."""

import json
from datetime import datetime, timezone
import joblib
import pandas as pd

from config import (
    BEHAVIORAL_FEATURES,
    COMPARISON_OUTPUT_DIR,
    CONFIDENCE_MODELS_DIR,
    EVAL_OUTPUT_DIR,
    ORDINAL_3CLASS_NAMES,
    RANDOM_STATE,
    REPORTS_OUTPUT_DIR,
    STRESS_MODELS_DIR,
)
from src.data.eda import run_eda
from src.data.load_data import load_raw_dataset
from src.evaluation.visualization import (
    plot_confusion_matrix,
    plot_feature_importance,
    plot_model_comparison,
)
from src.models.balanced_random_forest import train_balanced_random_forest
from src.models.neural_network import train_neural_network
from src.models.random_forest import train_random_forest
from src.preprocessing.clean_data import save_processed_splits
from src.preprocessing.feature_engineering import ALL_MODEL_FEATURES


def _run_task(
    task_label: str,
    train_df: pd.DataFrame,
    test_df: pd.DataFrame,
    target_col: str,
    model_dir,
) -> tuple[pd.DataFrame, dict]:
    """Train the top 3 empirical models (RF, Balanced RF, Neural Network) for a target task."""
    model_dir.mkdir(parents=True, exist_ok=True)
    EVAL_OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    COMPARISON_OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

    trainers = [train_random_forest, train_balanced_random_forest, train_neural_network]
    results = []
    best_result = None
    best_score = -1.0

    for trainer in trainers:
        res = trainer(train_df, test_df, target_col)
        m = res["test_metrics"]
        slug = res["model_name"].lower().replace(" ", "_")
        task_slug = task_label.lower()

        plot_confusion_matrix(
            m["confusion_matrix"],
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

        # Select best model by Macro F1 (tie-broken by Balanced Accuracy)
        score = m["macro_f1"] + 0.001 * m["balanced_accuracy"]
        if score > best_score:
            best_score = score
            best_result = res

    results_df = pd.DataFrame(results)
    results_df.to_csv(COMPARISON_OUTPUT_DIR / f"{task_label.lower()}_comparison.csv", index=False)
    plot_model_comparison(results_df, task_label)

    # Save best model + metadata
    best_path = model_dir / f"best_{task_label.lower()}_model.joblib"
    joblib.dump(best_result["estimator"], best_path)

    metadata = {
        "task": task_label,
        "best_model_name": best_result["model_name"],
        "best_params": {k: str(v) for k, v in best_result["best_params"].items()},
        "cv_best_macro_f1": best_result["cv_best_macro_f1"],
        "test_metrics": {k: v for k, v in best_result["test_metrics"].items() if k != "classification_report"},
        "raw_input_features": BEHAVIORAL_FEATURES,
        "all_model_features": ALL_MODEL_FEATURES,
        "label_mapping": ORDINAL_3CLASS_NAMES,
        "random_state": RANDOM_STATE,
        "saved_at_utc": datetime.now(timezone.utc).isoformat(),
    }
    (model_dir / "metadata.json").write_text(json.dumps(metadata, indent=2), encoding="utf-8")
    return results_df, metadata


def main() -> None:
    print("[1/4] Running Exploratory Data Analysis...")
    run_eda()

    print("[2/4] Preprocessing & Participant-Independent Splitting...")
    raw_df = load_raw_dataset()
    splits = save_processed_splits(raw_df)

    stress_train = pd.read_csv(splits["stress_train"])
    stress_test = pd.read_csv(splits["stress_test"])
    conf_train = pd.read_csv(splits["confidence_train"])
    conf_test = pd.read_csv(splits["confidence_test"])

    print("[3/4] Training & Evaluating Stress Prediction Models (RF, SVM, NN)...")
    stress_df, stress_meta = _run_task(
        "Stress", stress_train, stress_test, "stress_3class", STRESS_MODELS_DIR
    )

    print("[4/4] Training & Evaluating Confidence Prediction Models (RF, SVM, NN)...")
    conf_df, conf_meta = _run_task(
        "Confidence", conf_train, conf_test, "confidence_3class", CONFIDENCE_MODELS_DIR
    )

    print("\n=== STRESS PREDICTION COMPARISON ===")
    print(stress_df[["model", "accuracy", "precision_macro", "recall_macro", "macro_f1", "balanced_accuracy"]].to_string(index=False))
    print(f"Best Stress Model: {stress_meta['best_model_name']}")

    print("\n=== CONFIDENCE PREDICTION COMPARISON ===")
    print(conf_df[["model", "accuracy", "precision_macro", "recall_macro", "macro_f1", "balanced_accuracy"]].to_string(index=False))
    print(f"Best Confidence Model: {conf_meta['best_model_name']}")


if __name__ == "__main__":
    main()
