import pandas as pd
from config import CONFIDENCE_BIN_MAP, FILES, TARGET_CONFIDENCE
from src.data.validate_data import validate_dataset


def load_raw_dataset(target):
    """Load the raw CSV for a target, bin 1-7 confidence ratings to 3 classes, and validate."""
    data = pd.read_csv(FILES[target])
    if data[["participant_id", "question_id"]].isna().any().any():
        raise ValueError("Missing participant or question ID")
    if target == TARGET_CONFIDENCE:
        # Ensure all raw ratings are valid (1-7) before mapping to {0: Low, 1: Medium, 2: High}
        if not data[target].isin(CONFIDENCE_BIN_MAP).all():
            raise ValueError("Invalid confidence rating")
        data[target] = data[target].map(CONFIDENCE_BIN_MAP).astype(int)
    validate_dataset(data, target)
    return data
