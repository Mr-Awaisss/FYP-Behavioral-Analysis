"""Regenerate the confidence analysis notebooks."""
import json
from pathlib import Path

setup = """from pathlib import Path
import sys
import pandas as pd
root = Path.cwd()
if root.name == 'notebooks':
    root = root.parent
sys.path.insert(0, str(root))
from config import FEATURES, COMPARISON_OUTPUT_DIR, TARGET_CONFIDENCE
from src.data.load_data import load_raw_dataset
from src.preprocessing.clean_data import save_processed_splits
"""
examples = {
    "01_EDA": """for target in FEATURES:
    data = load_raw_dataset(target)
    display(data[target].value_counts().sort_index())
    display(data.groupby(target)[FEATURES[target]].describe())""",
    "02_Preprocessing": """for target in FEATURES:
    data = load_raw_dataset(target)
    train, test = save_processed_splits(data, target)
    assert set(train.participant_id).isdisjoint(test.participant_id)
    assert len(train) + len(test) == len(data)
    print(target, len(train), len(test))""",
    "03_Feature_Engineering": """for target, columns in FEATURES.items():
    display(load_raw_dataset(target)[columns].isna().sum())""",
    "05_Confidence_Prediction": """from main import _run_task, CONFIDENCE_MODELS_DIR
target = TARGET_CONFIDENCE
_run_task("Confidence", *save_processed_splits(load_raw_dataset(target), target), target, CONFIDENCE_MODELS_DIR)[0]""",
    "06_Model_Comparison": """display(pd.read_csv(COMPARISON_OUTPUT_DIR / 'confidence_comparison.csv'))""",
}

for name, code in examples.items():
    cell = dict(cell_type="code", execution_count=None, metadata={}, outputs=[], source=setup + code)
    notebook = dict(nbformat=4, nbformat_minor=4, metadata={}, cells=[cell])
    Path(__file__).with_name(name + ".ipynb").write_text(json.dumps(notebook, indent=2), encoding="utf8")
