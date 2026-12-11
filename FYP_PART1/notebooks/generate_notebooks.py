"""Generate the 6 modular Jupyter notebooks for FYP Part 1."""

from pathlib import Path
import nbformat as nbf

NB_DIR = Path(__file__).resolve().parent

SPECS = [
    (
        "01_EDA.ipynb",
        "01. Exploratory Data Analysis (EDA)",
        [
            'import sys; sys.path.insert(0, "..")\n'
            "import json\n"
            "from src.data.eda import run_eda\n\n"
            "summary = run_eda()\n"
            "print(json.dumps(summary, indent=2))"
        ],
    ),
    (
        "02_Preprocessing.ipynb",
        "02. Data Preprocessing & Participant-Independent Splitting",
        [
            'import sys; sys.path.insert(0, "..")\n'
            "import pandas as pd\n"
            "from src.data.load_data import load_raw_dataset\n"
            "from src.preprocessing.clean_data import save_processed_splits\n\n"
            "paths = save_processed_splits(load_raw_dataset())\n"
            "for name, p in paths.items():\n"
            "    df = pd.read_csv(p)\n"
            '    print(name, df.shape, "unique users:", df["user_id"].nunique())'
        ],
    ),
    (
        "03_Feature_Engineering.ipynb",
        "03. Behavioral Feature Engineering",
        [
            'import sys; sys.path.insert(0, "..")\n'
            "from src.data.load_data import load_raw_dataset\n"
            "from src.preprocessing.feature_engineering import BehavioralFeatureEngineer, ALL_MODEL_FEATURES\n\n"
            "df = load_raw_dataset()\n"
            "fe = BehavioralFeatureEngineer(include_engineered=True)\n"
            "X_feat = fe.fit_transform(df)\n"
            'print("Engineered feature matrix shape:", X_feat.shape)\n'
            "display(X_feat[ALL_MODEL_FEATURES[-6:]].describe().T)"
        ],
    ),
    (
        "04_Stress_Prediction.ipynb",
        "04. Stress Prediction Models (RF, SVM, Neural Network)",
        [
            'import sys; sys.path.insert(0, "..")\n'
            "import pandas as pd\n"
            "from config import PROCESSED_DATA_DIR\n"
            "from src.models.random_forest import train_random_forest\n"
            "from src.models.svm import train_svm\n"
            "from src.models.neural_network import train_neural_network\n\n"
            'train_df = pd.read_csv(PROCESSED_DATA_DIR / "stress_train.csv")\n'
            'test_df = pd.read_csv(PROCESSED_DATA_DIR / "stress_test.csv")\n'
            "for fn in [train_random_forest, train_svm, train_neural_network]:\n"
            '    res = fn(train_df, test_df, "stress_3class")\n'
            '    print(res["model_name"], "->", {k: v for k, v in res["test_metrics"].items() if k != "classification_report"})'
        ],
    ),
    (
        "05_Confidence_Prediction.ipynb",
        "05. Confidence Prediction Models (RF, SVM, Neural Network)",
        [
            'import sys; sys.path.insert(0, "..")\n'
            "import pandas as pd\n"
            "from config import PROCESSED_DATA_DIR\n"
            "from src.models.random_forest import train_random_forest\n"
            "from src.models.svm import train_svm\n"
            "from src.models.neural_network import train_neural_network\n\n"
            'train_df = pd.read_csv(PROCESSED_DATA_DIR / "confidence_train.csv")\n'
            'test_df = pd.read_csv(PROCESSED_DATA_DIR / "confidence_test.csv")\n'
            "for fn in [train_random_forest, train_svm, train_neural_network]:\n"
            '    res = fn(train_df, test_df, "confidence_3class")\n'
            '    print(res["model_name"], "->", {k: v for k, v in res["test_metrics"].items() if k != "classification_report"})'
        ],
    ),
    (
        "06_Model_Comparison.ipynb",
        "06. Model Comparison & Inference Verification",
        [
            'import sys; sys.path.insert(0, "..")\n'
            "import pandas as pd\n"
            "from config import COMPARISON_OUTPUT_DIR, BEHAVIORAL_FEATURES\n"
            "from src.data.load_data import load_raw_dataset\n"
            "from src.inference.predict import BehavioralPredictor\n\n"
            'print("=== Stress Comparison ===")\n'
            'display(pd.read_csv(COMPARISON_OUTPUT_DIR / "stress_comparison.csv"))\n'
            'print("=== Confidence Comparison ===")\n'
            'display(pd.read_csv(COMPARISON_OUTPUT_DIR / "confidence_comparison.csv"))\n'
            "sample = load_raw_dataset()[BEHAVIORAL_FEATURES].iloc[0].to_dict()\n"
            'print("Sample inference:", BehavioralPredictor().predict(sample))'
        ],
    ),
]

for fname, title, cells in SPECS:
    nb = nbf.v4.new_notebook()
    nb.cells = [nbf.v4.new_markdown_cell(f"# {title}")] + [nbf.v4.new_code_cell(c) for c in cells]
    nbf.write(nb, NB_DIR / fname)

print("Created 6 notebooks successfully.")
