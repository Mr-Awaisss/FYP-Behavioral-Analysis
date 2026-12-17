from sklearn.model_selection import GroupShuffleSplit
from config import FEATURES, GROUP_COL, PROCESSED_DATA_DIR, RANDOM_STATE, TEST_SIZE


def save_processed_splits(data, target):
    """Split data 80/20 by participant_id (no leakage) and save train/test CSVs."""
    # GroupShuffleSplit ensures all rows from a participant stay in either train or test
    split = GroupShuffleSplit(n_splits=1, test_size=TEST_SIZE, random_state=RANDOM_STATE)
    indices = next(split.split(data, groups=data[GROUP_COL]))
    # Keep only participant_id, model input features, and the target column
    frame = data[[GROUP_COL, *FEATURES[target], target]]
    PROCESSED_DATA_DIR.mkdir(parents=True, exist_ok=True)
    parts = []
    for name, idx in zip(["train", "test"], indices):
        part = frame.iloc[idx].copy()
        part.to_csv(PROCESSED_DATA_DIR / f"{target.split('_')[0]}_{name}.csv", index=False)
        parts.append(part)
    return tuple(parts)
