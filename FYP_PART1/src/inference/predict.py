"""Predict confidence from a single Flutter behavioral record."""

import joblib
import pandas as pd

from config import (
    CONFIDENCE_MODELS_DIR, FEATURES, LABELS,
    TARGET_CONFIDENCE,
)
from src.data.validate_data import validate_inputs


class BehavioralPredictor:
    """Loads the saved confidence pipeline and scores a single keystroke record."""

    def __init__(self, confidence_model_path=None):
        self.confidence_model = joblib.load(
            confidence_model_path or CONFIDENCE_MODELS_DIR / "best_confidence_model.joblib"
        )

    def predict(self, features):
        """Validate input dict, predict confidence with class probabilities, and return result."""
        result = {}
        target = TARGET_CONFIDENCE
        model = self.confidence_model
        missing = set(FEATURES[target]).difference(features)
        if missing:
            raise ValueError(f"Missing confidence features: {sorted(missing)}")
        # Validate types/ranges and enforce exact column order expected by the pipeline
        x = validate_inputs(pd.DataFrame([features]), target)
        label = int(model.predict(x)[0])
        result[target] = label
        result["confidence_class_id"] = label
        result["confidence_category"] = LABELS[target][label]
        result["confidence_probabilities"] = {}
        if hasattr(model, "predict_proba"):
            result["confidence_probabilities"] = {
                LABELS[target][int(k)]: round(float(p), 4)
                for k, p in zip(model.classes_, model.predict_proba(x)[0])
            }
        result["disclaimer"] = "Research estimates only. Not a clinical diagnosis."
        return result


def predict_from_dict(features):
    """Convenience wrapper to score a single feature dictionary."""
    return BehavioralPredictor().predict(features)
