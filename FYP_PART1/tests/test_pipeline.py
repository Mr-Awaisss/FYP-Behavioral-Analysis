"""Unit and integration tests for FYP Part 1 pipeline."""

import sys
from pathlib import Path
import pandas as pd
import pytest

PROJECT_ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(PROJECT_ROOT))

from config import BEHAVIORAL_FEATURES, CONFIDENCE_MODELS_DIR, STRESS_MODELS_DIR
from src.data.load_data import load_raw_dataset
from src.data.validate_data import validate_dataset
from src.inference.predict import BehavioralPredictor
from src.preprocessing.clean_data import clean_dataset, participant_train_test_split, prepare_target
from src.preprocessing.feature_engineering import ALL_MODEL_FEATURES, build_preprocessing_pipeline


def test_load_and_validate_raw_data():
    df = load_raw_dataset()
    summary = validate_dataset(df)
    assert summary["n_rows"] == 307
    assert summary["n_cols"] == 30
    assert summary["n_unique_users"] == 32
    assert summary["duplicate_rows"] == 0


def test_participant_independent_split_has_no_leakage():
    df = clean_dataset(load_raw_dataset())
    df["stress_3class"] = prepare_target(df["stress_self_report"], "3class")
    train_df, test_df = participant_train_test_split(df, "stress_3class")

    train_users = set(train_df["user_id"].unique())
    test_users = set(test_df["user_id"].unique())
    assert train_users.isdisjoint(test_users)
    assert len(train_df) + len(test_df) == len(df)


def test_feature_engineering_pipeline_shape():
    df = clean_dataset(load_raw_dataset())
    pipe = build_preprocessing_pipeline(scale=True, include_engineered=True)
    transformed = pipe.fit_transform(df[BEHAVIORAL_FEATURES])
    assert transformed.shape == (len(df), len(ALL_MODEL_FEATURES))


def test_saved_models_and_predictor_inference():
    stress_model_path = STRESS_MODELS_DIR / "best_stress_model.joblib"
    conf_model_path = CONFIDENCE_MODELS_DIR / "best_confidence_model.joblib"
    if not stress_model_path.exists() or not conf_model_path.exists():
        pytest.skip("Trained models not yet generated.")

    df = load_raw_dataset()
    sample = df[BEHAVIORAL_FEATURES].iloc[0].to_dict()
    predictor = BehavioralPredictor()
    result = predictor.predict(sample)

    assert result["stress_category"] in {"Low", "Moderate", "High"}
    assert result["confidence_category"] in {"Low", "Moderate", "High"}
    assert abs(sum(result["stress_probabilities"].values()) - 1.0) < 1e-2
    assert abs(sum(result["confidence_probabilities"].values()) - 1.0) < 1e-2


def test_predictor_raises_on_missing_feature():
    stress_model_path = STRESS_MODELS_DIR / "best_stress_model.joblib"
    if not stress_model_path.exists():
        pytest.skip("Trained models not yet generated.")

    predictor = BehavioralPredictor()
    with pytest.raises(ValueError, match="Missing required behavioral features"):
        predictor.predict({"typing_speed_wpm": 45.0})
