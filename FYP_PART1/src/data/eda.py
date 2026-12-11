"""Comprehensive Exploratory Data Analysis (EDA) for keystroke behavioral data."""

import json
from pathlib import Path
import numpy as np
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import seaborn as sns

from config import (
    BEHAVIORAL_FEATURES,
    CONTEXTUAL_COLS,
    EDA_OUTPUT_DIR,
    ORDINAL_3CLASS_MAP,
    ORDINAL_3CLASS_NAMES,
    REPORTS_OUTPUT_DIR,
    TARGET_COLS,
    TARGET_CONFIDENCE,
    TARGET_STRESS,
)
from src.data.load_data import load_raw_dataset
from src.data.validate_data import validate_dataset


def detect_iqr_outliers(df: pd.DataFrame, columns: list[str]) -> pd.DataFrame:
    """Detect outliers using the 1.5 * IQR rule for numerical columns."""
    records = []
    for col in columns:
        q1 = df[col].quantile(0.25)
        q3 = df[col].quantile(0.75)
        iqr = q3 - q1
        lower = q1 - 1.5 * iqr
        upper = q3 + 1.5 * iqr
        n_low = int((df[col] < lower).sum())
        n_high = int((df[col] > upper).sum())
        records.append({
            "feature": col,
            "q1": round(float(q1), 4),
            "q3": round(float(q3), 4),
            "iqr": round(float(iqr), 4),
            "lower_bound": round(float(lower), 4),
            "upper_bound": round(float(upper), 4),
            "n_outliers_low": n_low,
            "n_outliers_high": n_high,
            "n_outliers_total": n_low + n_high,
            "pct_outliers": round(100.0 * (n_low + n_high) / len(df), 2),
        })
    return pd.DataFrame(records).sort_values("n_outliers_total", ascending=False)


def _save_fig(path: Path) -> None:
    plt.tight_layout()
    plt.savefig(path, dpi=200, bbox_inches="tight")
    plt.close()


def run_eda(save_dir: Path | None = None) -> dict:
    """Execute full EDA pipeline, generate plots, and save written interpretations."""
    out_dir = Path(save_dir) if save_dir else EDA_OUTPUT_DIR
    out_dir.mkdir(parents=True, exist_ok=True)
    REPORTS_OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

    sns.set_theme(style="whitegrid", context="notebook")
    df = load_raw_dataset()
    validation = validate_dataset(df)

    # 1. Target distributions (5-class Likert & 3-class grouped)
    stress_counts = df[TARGET_STRESS].value_counts().sort_index()
    conf_counts = df[TARGET_CONFIDENCE].value_counts().sort_index()

    df["stress_3class"] = df[TARGET_STRESS].map(ORDINAL_3CLASS_MAP).map(ORDINAL_3CLASS_NAMES)
    df["confidence_3class"] = df[TARGET_CONFIDENCE].map(ORDINAL_3CLASS_MAP).map(ORDINAL_3CLASS_NAMES)

    # Plot 1: Stress distribution
    fig, ax = plt.subplots(figsize=(7, 4.5))
    sns.barplot(x=stress_counts.index.astype(str), y=stress_counts.values, hue=stress_counts.index.astype(str), palette="Reds_d", legend=False, ax=ax)
    ax.set_title("Stress Self-Report Distribution (1 = Very Low, 5 = Very High)")
    ax.set_xlabel("Stress Self-Report Score")
    ax.set_ylabel("Number of Responses")
    for p in ax.patches:
        ax.annotate(f"{int(p.get_height())}", (p.get_x() + p.get_width() / 2, p.get_height()),
                    ha="center", va="bottom", fontsize=10)
    _save_fig(out_dir / "01_stress_distribution.png")

    # Plot 2: Confidence distribution
    fig, ax = plt.subplots(figsize=(7, 4.5))
    sns.barplot(x=conf_counts.index.astype(str), y=conf_counts.values, hue=conf_counts.index.astype(str), palette="Blues_d", legend=False, ax=ax)
    ax.set_title("Confidence Self-Report Distribution (1 = Very Low, 5 = Very High)")
    ax.set_xlabel("Confidence Self-Report Score")
    ax.set_ylabel("Number of Responses")
    for p in ax.patches:
        ax.annotate(f"{int(p.get_height())}", (p.get_x() + p.get_width() / 2, p.get_height()),
                    ha="center", va="bottom", fontsize=10)
    _save_fig(out_dir / "02_confidence_distribution.png")

    # Plot 3: Class imbalance comparison (5-class vs 3-class)
    fig, axes = plt.subplots(1, 2, figsize=(12, 4.5))
    order_3 = ["Low", "Moderate", "High"]
    s3 = df["stress_3class"].value_counts().reindex(order_3, fill_value=0)
    c3 = df["confidence_3class"].value_counts().reindex(order_3, fill_value=0)
    sns.barplot(x=s3.index, y=s3.values, hue=s3.index, palette="OrRd", legend=False, ax=axes[0])
    axes[0].set_title("Stress (3-Class Ordinal Grouping)")
    axes[0].set_ylabel("Count")
    for p in axes[0].patches:
        axes[0].annotate(f"{int(p.get_height())} ({p.get_height()/len(df)*100:.1f}%)",
                         (p.get_x() + p.get_width() / 2, p.get_height()), ha="center", va="bottom")
    sns.barplot(x=c3.index, y=c3.values, hue=c3.index, palette="YlGnBu", legend=False, ax=axes[1])
    axes[1].set_title("Confidence (3-Class Ordinal Grouping)")
    axes[1].set_ylabel("Count")
    for p in axes[1].patches:
        axes[1].annotate(f"{int(p.get_height())} ({p.get_height()/len(df)*100:.1f}%)",
                         (p.get_x() + p.get_width() / 2, p.get_height()), ha="center", va="bottom")
    _save_fig(out_dir / "03_class_imbalance_3class.png")

    # Plots 4-8: Key behavioral feature distributions
    dist_specs = [
        ("typing_speed_wpm", "04_typing_speed_distribution.png", "Typing Speed (WPM) Distribution", "Words Per Minute"),
        ("response_initiation_time_s", "05_response_initiation_time_distribution.png", "Response Initiation Time Distribution", "Seconds"),
        ("avg_pause_duration_s", "06_pause_duration_distribution.png", "Average Pause Duration Distribution", "Seconds"),
        ("backspace_ratio", "07_backspace_ratio_distribution.png", "Backspace Ratio Distribution", "Backspace Ratio"),
        ("mean_iki_ms", "08_mean_iki_distribution.png", "Mean Inter-Keystroke Interval (IKI) Distribution", "Milliseconds"),
    ]
    for col, fname, title, xlabel in dist_specs:
        fig, ax = plt.subplots(figsize=(7.5, 4.5))
        sns.histplot(df[col], kde=True, bins=25, color="#2b6cb0", ax=ax)
        ax.axvline(df[col].mean(), color="red", linestyle="--", label=f"Mean: {df[col].mean():.2f}")
        ax.axvline(df[col].median(), color="green", linestyle=":", label=f"Median: {df[col].median():.2f}")
        ax.set_title(title)
        ax.set_xlabel(xlabel)
        ax.set_ylabel("Frequency")
        ax.legend()
        _save_fig(out_dir / fname)

    # Plot 9: Correlation heatmap (behavioral features + targets)
    corr_cols = BEHAVIORAL_FEATURES + [TARGET_STRESS, TARGET_CONFIDENCE]
    corr_matrix = df[corr_cols].corr(method="spearman")
    fig, ax = plt.subplots(figsize=(15, 12))
    sns.heatmap(corr_matrix, cmap="coolwarm", center=0, annot=False, linewidths=0.4, ax=ax)
    ax.set_title("Spearman Correlation Heatmap: Behavioral Features and Targets")
    _save_fig(out_dir / "09_correlation_heatmap.png")

    # Plot 10: Feature relationships with Stress and Confidence
    fig, axes = plt.subplots(2, 3, figsize=(15, 9))
    rel_features = ["typing_speed_wpm", "backspace_ratio", "avg_pause_duration_s"]
    for i, feat in enumerate(rel_features):
        sns.boxplot(data=df, x="stress_3class", y=feat, order=order_3, hue="stress_3class", palette="Reds", legend=False, ax=axes[0, i])
        axes[0, i].set_title(f"{feat} vs Stress")
        axes[0, i].set_xlabel("Stress Level")
        sns.boxplot(data=df, x="confidence_3class", y=feat, order=order_3, hue="confidence_3class", palette="Blues", legend=False, ax=axes[1, i])
        axes[1, i].set_title(f"{feat} vs Confidence")
        axes[1, i].set_xlabel("Confidence Level")
    _save_fig(out_dir / "10_feature_target_relationships.png")

    # Plot 11: Condition & Category analysis
    fig, axes = plt.subplots(1, 2, figsize=(13, 4.5))
    sns.countplot(data=df, x="condition", hue="stress_3class", hue_order=order_3, palette="Reds", ax=axes[0])
    axes[0].set_title("Stress Level by Experimental Condition")
    sns.countplot(data=df, x="question_category", hue="confidence_3class", hue_order=order_3, palette="Blues", ax=axes[1])
    axes[1].set_title("Confidence Level by Question Category")
    axes[1].tick_params(axis="x", rotation=25)
    _save_fig(out_dir / "11_categorical_relationships.png")

    # Outlier analysis
    outliers_df = detect_iqr_outliers(df, BEHAVIORAL_FEATURES)
    outliers_df.to_csv(REPORTS_OUTPUT_DIR / "eda_outliers_iqr.csv", index=False)

    # Numeric summary
    num_summary = df[BEHAVIORAL_FEATURES + TARGET_COLS].describe().T
    num_summary.to_csv(REPORTS_OUTPUT_DIR / "eda_numeric_summary.csv")

    # Spearman correlations with targets
    stress_corr = corr_matrix[TARGET_STRESS].drop([TARGET_STRESS, TARGET_CONFIDENCE]).sort_values(key=abs, ascending=False)
    conf_corr = corr_matrix[TARGET_CONFIDENCE].drop([TARGET_STRESS, TARGET_CONFIDENCE]).sort_values(key=abs, ascending=False)

    summary = {
        "validation": validation,
        "stress_5class_counts": stress_counts.to_dict(),
        "confidence_5class_counts": conf_counts.to_dict(),
        "stress_3class_counts": s3.to_dict(),
        "confidence_3class_counts": c3.to_dict(),
        "top_stress_spearman_corr": {k: round(float(v), 4) for k, v in stress_corr.head(8).items()},
        "top_confidence_spearman_corr": {k: round(float(v), 4) for k, v in conf_corr.head(8).items()},
        "top_outlier_features": outliers_df.head(6).to_dict(orient="records"),
    }

    with open(REPORTS_OUTPUT_DIR / "eda_summary.json", "w", encoding="utf-8") as fh:
        json.dump(summary, fh, indent=2)

    # Written EDA report
    report_lines = [
        "# Exploratory Data Analysis (EDA) Report",
        "",
        "## 1. Dataset Overview",
        f"- **Rows**: {validation['n_rows']} | **Columns**: {validation['n_cols']}",
        f"- **Unique Participants (`user_id`)**: {validation['n_unique_users']} (2 to 10 responses per user, median 10)",
        f"- **Unique Questions (`question_id`)**: {validation['n_unique_questions']}",
        f"- **Missing Values**: {len(validation['missing_values'])} columns with missing data",
        f"- **Exact Duplicate Rows**: {validation['duplicate_rows']}",
        "",
        "## 2. Target Variable Distributions & Class Imbalance",
        f"- **Stress (`stress_self_report`, 1–5)**: {stress_counts.to_dict()}",
        "  - Heavily right-skewed: 49.2% of responses are rated `1`, while `4` (21 rows, 11 users) and `5` (13 rows, 7 users) are severely underrepresented.",
        f"- **Confidence (`confidence_self_report`, 1–5)**: {conf_counts.to_dict()}",
        "  - Heavily left-skewed: 44.6% of responses are rated `5`, while `1` (14 rows, 6 users) and `2` (17 rows, 10 users) are severely underrepresented.",
        "- **3-Class Ordinal Grouping Justification**: With only 6–7 unique participants in the extreme minority classes (`stress=5` and `confidence=1`), 5-class participant-independent splitting leaves too few (or zero) test participants in those classes. Grouping into **Low (1–2)**, **Moderate (3)**, and **High (4–5)** yields:",
        f"  - Stress 3-class: {s3.to_dict()}",
        f"  - Confidence 3-class: {c3.to_dict()}",
        "",
        "## 3. Key Behavioral Feature Distributions & Outliers",
        "- Typing speed (`typing_speed_wpm`) spans 7.2 to 108.8 WPM (mean 41.69, median 40.20).",
        "- Timing features (`response_initiation_time_s`, `reading_time_s`, `mean_iki_ms`, `std_iki_ms`, `total_pause_s`) are strongly right-skewed due to occasional long thinking pauses.",
        "- `paste_flag` is `1` in only 1 out of 307 rows (near-constant feature).",
        "- Top features by IQR outlier count:",
    ]
    for row in outliers_df.head(5).to_dict(orient="records"):
        report_lines.append(f"  - `{row['feature']}`: {row['n_outliers_total']} outliers ({row['pct_outliers']}%)")

    report_lines.extend([
        "",
        "## 4. Correlations with Targets (Spearman)",
        "- **Top correlations with `stress_self_report`**:",
    ])
    for k, v in stress_corr.head(6).items():
        report_lines.append(f"  - `{k}`: {v:+.4f}")
    report_lines.append("- **Top correlations with `confidence_self_report`**:")
    for k, v in conf_corr.head(6).items():
        report_lines.append(f"  - `{k}`: {v:+.4f}")

    report_lines.extend([
        "",
        "## 5. Interpretation of Visualizations",
        "- `01_stress_distribution.png` & `02_confidence_distribution.png`: Show strong skew toward low stress (1) and high confidence (5).",
        "- `03_class_imbalance_3class.png`: Shows that even after 3-class ordinal grouping, ~70% of samples fall in the majority class (Low Stress / High Confidence), requiring class weighting (`class_weight='balanced'`) or training-fold resampling.",
        "- `04`–`08` feature distributions: Confirm right-skewness in timing and pause metrics, supporting `RobustScaler` or `StandardScaler` with tree/kernel models.",
        "- `09_correlation_heatmap.png`: Reveals expected multicollinearity among pause counts/durations (`pause_count_1s`, `total_pause_s`, `max_pause_s`) and IKI statistics (`mean_iki_ms`, `std_iki_ms`, `cv_iki`).",
        "- `10_feature_target_relationships.png` & `11_categorical_relationships.png`: Illustrate subtle behavioral shifts across stress/confidence levels and experimental conditions (`relaxed` vs `pressured`).",
    ])

    (REPORTS_OUTPUT_DIR / "eda_report.md").write_text("\n".join(report_lines), encoding="utf-8")
    return summary


if __name__ == "__main__":
    res = run_eda()
    print("EDA completed successfully. Summary:")
    print(json.dumps(res, indent=2))
