"""Dataset schema, integrity, and quality validation."""

from typing import Any
import pandas as pd

from config import (
    BEHAVIORAL_FEATURES,
    CONTEXTUAL_COLS,
    ID_COLS,
    TARGET_COLS,
)


def validate_dataset(df: pd.DataFrame) -> dict[str, Any]:
    """Validate schema, missing values, duplicates, and target ranges.

    Args:
        df: Input DataFrame.

    Returns:
        Dictionary summarizing validation checks and dataset statistics.

    Raises:
        ValueError: If required columns are missing or targets are invalid.
    """
    expected_cols = set(ID_COLS + CONTEXTUAL_COLS + BEHAVIORAL_FEATURES + TARGET_COLS)
    actual_cols = set(df.columns)
    missing_cols = sorted(expected_cols - actual_cols)
    if missing_cols:
        raise ValueError(f"Missing expected columns: {missing_cols}")

    missing_values = df.isnull().sum()
    missing_summary = missing_values[missing_values > 0].to_dict()

    duplicate_rows = int(df.duplicated().sum())
    duplicate_user_question = int(df.duplicated(subset=["user_id", "question_id"]).sum())

    for target in TARGET_COLS:
        valid_values = {1, 2, 3, 4, 5}
        observed = set(df[target].dropna().unique().tolist())
        if not observed.issubset(valid_values):
            raise ValueError(f"Unexpected values in {target}: {observed - valid_values}")

    return {
        "n_rows": int(df.shape[0]),
        "n_cols": int(df.shape[1]),
        "n_unique_users": int(df["user_id"].nunique()),
        "n_unique_questions": int(df["question_id"].nunique()),
        "missing_values": missing_summary,
        "duplicate_rows": duplicate_rows,
        "duplicate_user_question_pairs": duplicate_user_question,
        "dtypes": {col: str(dtype) for col, dtype in df.dtypes.items()},
    }
