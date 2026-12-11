"""Evaluation and comparison visualizations."""

from pathlib import Path
import numpy as np
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import seaborn as sns

from config import (
    COMPARISON_OUTPUT_DIR,
    EVAL_OUTPUT_DIR,
    ORDINAL_3CLASS_NAMES,
)


def plot_confusion_matrix(
    cm: list[list[int]] | np.ndarray,
    title: str,
    save_path: Path,
) -> None:
    """Save a labeled confusion matrix heatmap."""
    save_path.parent.mkdir(parents=True, exist_ok=True)
    labels = [ORDINAL_3CLASS_NAMES[i] for i in sorted(ORDINAL_3CLASS_NAMES.keys())]
    fig, ax = plt.subplots(figsize=(6, 5))
    sns.heatmap(
        np.array(cm),
        annot=True,
        fmt="d",
        cmap="Blues",
        xticklabels=labels,
        yticklabels=labels,
        ax=ax,
    )
    ax.set_title(title)
    ax.set_xlabel("Predicted Label")
    ax.set_ylabel("True Label")
    plt.tight_layout()
    plt.savefig(save_path, dpi=200, bbox_inches="tight")
    plt.close()


def plot_feature_importance(
    feature_names: list[str],
    importances: np.ndarray,
    title: str,
    save_path: Path,
    top_n: int = 15,
) -> None:
    """Save a horizontal bar chart of top feature importances."""
    save_path.parent.mkdir(parents=True, exist_ok=True)
    df_imp = (
        pd.DataFrame({"feature": feature_names, "importance": importances})
        .sort_values("importance", ascending=False)
        .head(top_n)
    )
    fig, ax = plt.subplots(figsize=(8, 5.5))
    sns.barplot(data=df_imp, y="feature", x="importance", hue="feature", palette="viridis", legend=False, ax=ax)
    ax.set_title(title)
    ax.set_xlabel("Importance Score")
    ax.set_ylabel("Behavioral Feature")
    plt.tight_layout()
    plt.savefig(save_path, dpi=200, bbox_inches="tight")
    plt.close()


def plot_model_comparison(
    results_df: pd.DataFrame,
    task_name: str,
    save_path: Path | None = None,
) -> Path:
    """Plot Accuracy, Precision, Recall, Macro F1, and Balanced Accuracy across models."""
    out_path = save_path or (COMPARISON_OUTPUT_DIR / f"{task_name.lower()}_model_comparison.png")
    out_path.parent.mkdir(parents=True, exist_ok=True)

    metric_cols = ["accuracy", "precision_macro", "recall_macro", "macro_f1", "balanced_accuracy"]
    melted = results_df.melt(
        id_vars=["model"],
        value_vars=metric_cols,
        var_name="Metric",
        value_name="Score",
    )
    fig, ax = plt.subplots(figsize=(9.5, 5))
    sns.barplot(data=melted, x="Metric", y="Score", hue="model", palette="Set2", ax=ax)
    ax.set_ylim(0, 1.05)
    ax.axhline(0.75, color="red", linestyle="--", linewidth=1, label="Proposal Target (0.75)")
    ax.set_title(f"{task_name} Prediction: Model Performance Comparison")
    ax.legend(loc="upper right")
    plt.tight_layout()
    plt.savefig(out_path, dpi=200, bbox_inches="tight")
    plt.close()
    return out_path
