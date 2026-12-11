"""Central configuration for FYP Part 1: Keystroke-Based Behavioral Analysis."""

from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parent

DATA_DIR = PROJECT_ROOT / "data"
RAW_DATA_PATH = DATA_DIR / "raw" / "combined_keystroke_data.csv"
PROCESSED_DATA_DIR = DATA_DIR / "processed"

MODELS_DIR = PROJECT_ROOT / "models"
STRESS_MODELS_DIR = MODELS_DIR / "stress"
CONFIDENCE_MODELS_DIR = MODELS_DIR / "confidence"

OUTPUTS_DIR = PROJECT_ROOT / "outputs"
EDA_OUTPUT_DIR = OUTPUTS_DIR / "eda"
EVAL_OUTPUT_DIR = OUTPUTS_DIR / "evaluation"
COMPARISON_OUTPUT_DIR = OUTPUTS_DIR / "comparison"
REPORTS_OUTPUT_DIR = OUTPUTS_DIR / "reports"

DIAGRAMS_DIR = PROJECT_ROOT / "diagrams"
NOTEBOOKS_DIR = PROJECT_ROOT / "notebooks"

RANDOM_STATE = 42
TEST_SIZE = 0.20
CV_FOLDS = 5

GROUP_COL = "user_id"
ID_COLS = ["user_id", "question_id"]

TARGET_STRESS = "stress_self_report"
TARGET_CONFIDENCE = "confidence_self_report"
TARGET_COLS = [TARGET_STRESS, TARGET_CONFIDENCE]

# Contextual / experimental design columns evaluated in preprocessing
CONTEXTUAL_COLS = [
    "question_category",
    "question_word_count",
    "is_baseline",
    "condition",
    "question_difficulty",
    "paste_flag",
]

# Core behavioral keystroke features (from typing dynamics)
BEHAVIORAL_FEATURES = [
    "answer_length_chars",
    "reading_time_s",
    "focus_to_first_char_s",
    "response_initiation_time_s",
    "typing_speed_wpm",
    "mean_iki_ms",
    "median_iki_ms",
    "std_iki_ms",
    "cv_iki",
    "pause_count_1s",
    "pause_count_2s",
    "avg_pause_duration_s",
    "max_pause_s",
    "total_pause_s",
    "backspace_ratio",
    "bulk_delete_count",
    "edit_bursts_per_100chars",
    "cursor_jumps_per_100chars",
    "rewrite_ratio",
    "pre_submit_delay_s",
]

# Engineered behavioral features (mathematically derived, non-redundant)
ENGINEERED_FEATURES = [
    "pause_rate_per_100chars",
    "long_pause_ratio",
    "pause_time_per_char_s",
    "hesitation_ratio",
    "editing_intensity_index",
    "iki_skew_indicator",
]

# Scientifically justified 3-level ordinal mapping for 1-5 Likert self-reports
# (Addresses severe sparsity in extreme classes: stress=5 has 7 users; confidence=1 has 6 users)
ORDINAL_3CLASS_MAP = {
    1: 0,  # Low
    2: 0,  # Low
    3: 1,  # Moderate
    4: 2,  # High
    5: 2,  # High
}

ORDINAL_3CLASS_NAMES = {
    0: "Low",
    1: "Moderate",
    2: "High",
}

PROPOSAL_ACCURACY_OBJECTIVE = 0.75
