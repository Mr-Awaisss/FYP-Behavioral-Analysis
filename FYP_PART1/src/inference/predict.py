"""Reusable prediction module for Part 2 FastAPI integration."""

import json
from pathlib import Path
from typing import Any
import joblib
import pandas as pd

from config import (
    BEHAVIORAL_FEATURES,
    CONFIDENCE_MODELS_DIR,
    ORDINAL_3CLASS_NAMES,
    STRESS_MODELS_DIR,
)


class BehavioralPredictor:
    """Loads saved stress & confidence pipelines and predicts from feature dicts."""

    def __init__(
        self,
        stress_model_path: Path | None = None,
        confidence_model_path: Path | None = None,
    ):
        s_path = stress_model_path or (STRESS_MODELS_DIR / "best_stress_model.joblib")
        c_path = confidence_model_path or (CONFIDENCE_MODELS_DIR / "best_confidence_model.joblib")
        if not s_path.exists():
            raise FileNotFoundError(f"Saved stress model not found: {s_path}")
        if not c_path.exists():
            raise FileNotFoundError(f"Saved confidence model not found: {c_path}")

        self.stress_model = joblib.load(s_path)
        self.confidence_model = joblib.load(c_path)

        meta_path = STRESS_MODELS_DIR / "metadata.json"
        self.metadata = json.loads(meta_path.read_text(encoding="utf-8")) if meta_path.exists() else {}

    def _prepare_dataframe(self, features: dict[str, Any]) -> pd.DataFrame:
        missing = [f for f in BEHAVIORAL_FEATURES if f not in features]
        if missing:
            raise ValueError(f"Missing required behavioral features: {missing}")
        row = {f: float(features[f]) for f in BEHAVIORAL_FEATURES}
        return pd.DataFrame([row])

    def predict(self, features: dict[str, Any]) -> dict[str, Any]:
        """Predict stress and confidence categories + class probabilities.

        Args:
            features: Dictionary containing the 20 raw behavioral keystroke features.

        Returns:
            Structured prediction dictionary ready for FastAPI JSON responses.
        """
        X = self._prepare_dataframe(features)

        stress_idx = int(self.stress_model.predict(X)[0])
        conf_idx = int(self.confidence_model.predict(X)[0])

        stress_probs = {}
        if hasattr(self.stress_model, "predict_proba"):
            probs = self.stress_model.predict_proba(X)[0]
            stress_probs = {ORDINAL_3CLASS_NAMES[i]: round(float(p), 4) for i, p in enumerate(probs)}

        conf_probs = {}
        if hasattr(self.confidence_model, "predict_proba"):
            probs = self.confidence_model.predict_proba(X)[0]
            conf_probs = {ORDINAL_3CLASS_NAMES[i]: round(float(p), 4) for i, p in enumerate(probs)}

        return {
            "stress_category": ORDINAL_3CLASS_NAMES[stress_idx],
            "stress_class_id": stress_idx,
            "stress_probabilities": stress_probs,
            "confidence_category": ORDINAL_3CLASS_NAMES[conf_idx],
            "confidence_class_id": conf_idx,
            "confidence_probabilities": conf_probs,
            "disclaimer": "Self-reported behavioral estimation only; not a clinical psychological diagnosis.",
        }


def predict_from_dict(features: dict[str, Any]) -> dict[str, Any]:
    """Convenience function for single-record inference."""
    return BehavioralPredictor().predict(features)
