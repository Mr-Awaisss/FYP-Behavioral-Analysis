"""Reusable feature engineering and preprocessing pipeline."""

import numpy as np
import pandas as pd
from sklearn.base import BaseEstimator, TransformerMixin
from sklearn.impute import SimpleImputer
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import RobustScaler

from config import BEHAVIORAL_FEATURES, ENGINEERED_FEATURES

ALL_MODEL_FEATURES = BEHAVIORAL_FEATURES + ENGINEERED_FEATURES


class BehavioralFeatureEngineer(BaseEstimator, TransformerMixin):
    """Derive mathematically meaningful, non-redundant keystroke features.

    Accepts either a pandas DataFrame or a dict-converted DataFrame with the
    20 raw behavioral columns, and outputs the 26-column feature matrix.
    """

    def __init__(self, include_engineered: bool = True):
        self.include_engineered = include_engineered

    def fit(self, X: pd.DataFrame, y=None):
        self.feature_names_in_ = list(BEHAVIORAL_FEATURES)
        return self

    def transform(self, X: pd.DataFrame) -> pd.DataFrame:
        df = pd.DataFrame(X)[BEHAVIORAL_FEATURES].copy()
        if not self.include_engineered:
            return df

        eps = 1e-6
        df["pause_rate_per_100chars"] = (
            df["pause_count_1s"] / (df["answer_length_chars"] + eps) * 100.0
        )
        df["long_pause_ratio"] = df["pause_count_2s"] / (df["pause_count_1s"] + 1.0)
        df["pause_time_per_char_s"] = df["total_pause_s"] / (df["answer_length_chars"] + eps)
        df["hesitation_ratio"] = df["focus_to_first_char_s"] / (
            df["response_initiation_time_s"] + eps
        )
        df["editing_intensity_index"] = (
            df["backspace_ratio"]
            + (df["edit_bursts_per_100chars"] / 100.0)
            + (df["cursor_jumps_per_100chars"] / 100.0)
        )
        df["iki_skew_indicator"] = (df["mean_iki_ms"] - df["median_iki_ms"]) / (
            df["mean_iki_ms"] + eps
        )
        return df[ALL_MODEL_FEATURES]

    def get_feature_names_out(self, input_features=None) -> np.ndarray:
        cols = ALL_MODEL_FEATURES if self.include_engineered else BEHAVIORAL_FEATURES
        return np.array(cols, dtype=object)


def build_preprocessing_pipeline(scale: bool = True, include_engineered: bool = True) -> Pipeline:
    """Create a scikit-learn preprocessing pipeline (fit only on training data).

    Args:
        scale: Whether to apply RobustScaler (recommended for SVM and Neural Network).
        include_engineered: Whether to append the 6 engineered behavioral features.

    Returns:
        Configured scikit-learn Pipeline.
    """
    steps: list[tuple[str, BaseEstimator]] = [
        ("engineer", BehavioralFeatureEngineer(include_engineered=include_engineered)),
        ("imputer", SimpleImputer(strategy="median")),
    ]
    if scale:
        steps.append(("scaler", RobustScaler()))
    return Pipeline(steps)
