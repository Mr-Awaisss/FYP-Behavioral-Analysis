"""Data loading utilities for the keystroke behavioral dataset."""

from pathlib import Path
import pandas as pd

from config import RAW_DATA_PATH


def load_raw_dataset(path: Path | str | None = None) -> pd.DataFrame:
    """Load the raw combined keystroke CSV dataset.

    Args:
        path: Optional path to the CSV file. Defaults to config.RAW_DATA_PATH.

    Returns:
        Loaded pandas DataFrame.

    Raises:
        FileNotFoundError: If the dataset file does not exist.
        ValueError: If the dataset is empty.
    """
    csv_path = Path(path) if path is not None else RAW_DATA_PATH
    if not csv_path.exists():
        raise FileNotFoundError(f"Dataset not found at: {csv_path}")

    df = pd.read_csv(csv_path)
    if df.empty:
        raise ValueError(f"Loaded dataset is empty: {csv_path}")
    return df
