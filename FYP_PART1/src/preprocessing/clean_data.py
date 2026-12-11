"""Data cleaning, target preparation, and participant-independent splitting."""

from pathlib import Path
import numpy as np
import pandas as pd
from sklearn.model_selection import StratifiedGroupKFold

from config import (
    BEHAVIORAL_FEATURES,
    GROUP_COL,
    ORDINAL_3CLASS_MAP,
    PROCESSED_DATA_DIR,
    RANDOM_STATE,
    REPORTS_OUTPUT_DIR,
    TARGET_CONFIDENCE,
    TARGET_STRESS,
    TEST_SIZE,
)


def clean_dataset(df: pd.DataFrame) -> pd.DataFrame:
    """Clean raw dataset: drop exact duplicates and validate numeric types.

    Note on outliers: Heavy right-skew in pause and IKI features reflects genuine
    human hesitation/cognitive load rather than sensor corruption. Rather than
    dropping valid behavioral sessions, we retain all 307 records and use
    RobustScaler downstream to mitigate extreme-value leverage.
    """
    cleaned = df.drop_duplicates().copy()
    for col in BEHAVIORAL_FEATURES:
        cleaned[col] = pd.to_numeric(cleaned[col], errors="coerce")
    return cleaned


def prepare_target(series: pd.Series, grouping: str = "3class") -> pd.Series:
    """Map 1-5 Likert self-report scores to modeling target classes.

    Args:
        series: Raw 1-5 Likert target series.
        grouping: '3class' (Low=[1,2], Moderate=[3], High=[4,5]) or '5class'.

    Returns:
        Integer-encoded target series.
    """
    if grouping == "3class":
        return series.map(ORDINAL_3CLASS_MAP).astype(int)
    if grouping == "5class":
        return (series - 1).astype(int)
    raise ValueError(f"Unsupported grouping: {grouping}")


def participant_train_test_split(
    df: pd.DataFrame,
    target_col: str,
    n_splits: int = 5,
    random_state: int = RANDOM_STATE,
) -> tuple[pd.DataFrame, pd.DataFrame]:
    """Split dataset into train and test sets with zero participant overlap.

    Uses StratifiedGroupKFold on `user_id` and selects the holdout fold with
    the highest minimum minority-class count in the test set so all target
    classes are represented in final evaluation.
    """
    sgkf = StratifiedGroupKFold(n_splits=n_splits, shuffle=True, random_state=random_state)
    best_split = None
    best_score = (-1, -1)

    for train_idx, test_idx in sgkf.split(df, df[target_col], groups=df[GROUP_COL]):
        counts = df.iloc[test_idx][target_col].value_counts()
        min_count = int(counts.min()) if len(counts) == df[target_col].nunique() else 0
        score = (min_count, len(test_idx))
        if score > best_score:
            best_score = score
            best_split = (train_idx, test_idx)

    train_idx, test_idx = best_split
    train_df = df.iloc[train_idx].reset_index(drop=True)
    test_df = df.iloc[test_idx].reset_index(drop=True)

    train_users = set(train_df[GROUP_COL].unique())
    test_users = set(test_df[GROUP_COL].unique())
    assert train_users.isdisjoint(test_users), "Participant leakage detected between train and test!"
    return train_df, test_df


def write_feature_selection_report(save_path: Path | None = None) -> Path:
    """Generate a documented feature inclusion/exclusion report."""
    out_path = save_path or (REPORTS_OUTPUT_DIR / "feature_selection_report.md")
    out_path.parent.mkdir(parents=True, exist_ok=True)
    content = """# Feature Selection & Leakage Prevention Report

## 1. Excluded Columns
| Column | Decision | Justification |
|---|---|---|
| `user_id` | Excluded from X (kept as group key) | Participant identifier; prevents identity memorization. Used strictly for `GroupShuffleSplit` and `StratifiedGroupKFold`. |
| `question_id` | Excluded | Item identifier; prevents memorizing specific question IDs that may not generalize to new prompts. |
| `stress_self_report` | Target A (excluded from X) | Prediction target for Task A; excluded from Task B inputs to prevent cross-target leakage. |
| `confidence_self_report` | Target B (excluded from X) | Prediction target for Task B; excluded from Task A inputs to prevent cross-target leakage. |
| `paste_flag` | Excluded | Near-constant (306/307 rows are `0`, only 1 positive instance). |
| `condition` | Excluded | Experimental manipulation label (`relaxed` vs `pressured`); unavailable in real-world deployment. |
| `is_baseline` | Excluded | Experimental block indicator; not a typing behavior signal. |
| `question_category` | Excluded | Prompt topic metadata; excluded so models learn pure keystroke dynamics. |
| `question_difficulty` | Excluded | Prompt difficulty metadata; excluded to keep inference purely behavioral. |
| `question_word_count` | Excluded | Prompt length metadata; excluded in favor of `answer_length_chars` and normalized behavioral rates. |

## 2. Included Raw Behavioral Features (20 features)
- **Typing Speed & Rhythm**: `typing_speed_wpm`, `mean_iki_ms`, `median_iki_ms`, `std_iki_ms`, `cv_iki`
- **Response Timing**: `reading_time_s`, `focus_to_first_char_s`, `response_initiation_time_s`, `pre_submit_delay_s`, `answer_length_chars`
- **Pause Behavior**: `pause_count_1s`, `pause_count_2s`, `avg_pause_duration_s`, `max_pause_s`, `total_pause_s`
- **Editing & Correction**: `backspace_ratio`, `bulk_delete_count`, `edit_bursts_per_100chars`, `cursor_jumps_per_100chars`, `rewrite_ratio`

## 3. Engineered Behavioral Features (6 features)
- `pause_rate_per_100chars` = `pause_count_1s / (answer_length_chars + 1e-6) * 100`
- `long_pause_ratio` = `pause_count_2s / (pause_count_1s + 1.0)`
- `pause_time_per_char_s` = `total_pause_s / (answer_length_chars + 1e-6)`
- `hesitation_ratio` = `focus_to_first_char_s / (response_initiation_time_s + 1e-6)`
- `editing_intensity_index` = `backspace_ratio + (edit_bursts_per_100chars / 100) + (cursor_jumps_per_100chars / 100)`
- `iki_skew_indicator` = `(mean_iki_ms - median_iki_ms) / (mean_iki_ms + 1e-6)`
"""
    out_path.write_text(content, encoding="utf-8")
    return out_path


def save_processed_splits(df: pd.DataFrame) -> dict[str, Path]:
    """Create and save participant-independent train/test splits for both tasks."""
    PROCESSED_DATA_DIR.mkdir(parents=True, exist_ok=True)
    cleaned = clean_dataset(df)
    cleaned["stress_3class"] = prepare_target(cleaned[TARGET_STRESS], "3class")
    cleaned["confidence_3class"] = prepare_target(cleaned[TARGET_CONFIDENCE], "3class")

    stress_train, stress_test = participant_train_test_split(cleaned, "stress_3class")
    conf_train, conf_test = participant_train_test_split(cleaned, "confidence_3class")

    paths = {
        "stress_train": PROCESSED_DATA_DIR / "stress_train.csv",
        "stress_test": PROCESSED_DATA_DIR / "stress_test.csv",
        "confidence_train": PROCESSED_DATA_DIR / "confidence_train.csv",
        "confidence_test": PROCESSED_DATA_DIR / "confidence_test.csv",
    }
    stress_train.to_csv(paths["stress_train"], index=False)
    stress_test.to_csv(paths["stress_test"], index=False)
    conf_train.to_csv(paths["confidence_train"], index=False)
    conf_test.to_csv(paths["confidence_test"], index=False)
    write_feature_selection_report()
    return paths
