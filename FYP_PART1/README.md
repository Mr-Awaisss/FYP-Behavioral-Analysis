# Keystroke-Based AI Behavioral Analysis System (FYP Part 1 — 40%)

**COMSATS University Islamabad (CUI), Lahore Campus — BS Computer Science (Session 2026–2027)**  
**Group Members:** Muhammad Awais (FA23-BCS-103), Moeed Tasneem Butt (FA23-BCS-087)

---

## 1. Project Introduction
This repository implements **Part 1 (40%)** of the *Keystroke-Based AI Behavioral Analysis System for Confidence and Stress Detection*. The system analyzes non-invasive typing dynamics (typing speed, inter-keystroke intervals, pauses, response initiation time, and editing/backspace patterns) recorded while participants answer structured questions, and trains machine learning models to estimate self-reported **stress** and **confidence** levels without cameras, microphones, or physiological sensors.

> **Note:** Self-reported stress and confidence predictions are behavioral estimations for research and analytics purposes only—never verified clinical or psychological diagnoses.

## 2. Project Objectives (Part 1 Scope)
- Inspect and validate the collected keystroke dynamics dataset (`combined_keystroke_data.csv`).
- Conduct comprehensive Exploratory Data Analysis (EDA) with visualizations and statistical interpretations.
- Implement a participant-independent preprocessing and feature engineering pipeline preventing data leakage (`user_id`-grouped splitting).
- Train, tune, and compare **Random Forest**, **Support Vector Machine (SVM)**, and **Neural Network (MLP)** classifiers independently for **Stress** and **Confidence** prediction (6 model experiments total).
- Save the best models and a reusable inference module ready for **Part 2** FastAPI and Flutter integration.
- Deliver initial system architecture, data flow, ER, use-case, and Flutter UI wireframe designs.

## 3. Dataset Description
- **Source File:** `data/raw/combined_keystroke_data.csv`
- **Size:** 307 records × 30 columns (0 missing values, 0 exact duplicates)
- **Participants:** 32 unique `user_id` values (2 to 10 responses per user, median 10)
- **Questions:** 62 unique `question_id` values across 6 categories (`baseline`, `personal`, `academic`, `ethics`, `everyday`, `hypothetical`)
- **Targets:** `stress_self_report` (1–5) and `confidence_self_report` (1–5), grouped into 3 ordinal classes (**Low [1–2]**, **Moderate [3]**, **High [4–5]**) due to severe sparsity in extreme classes (`stress=5` has only 7 users; `confidence=1` has only 6 users).

## 4. Technologies Used
- **Language:** Python 3.14.0
- **Data Processing:** `pandas`, `numpy`, `scipy`
- **Machine Learning:** `scikit-learn` (`RandomForestClassifier`, `SVC`, `MLPClassifier`), `imbalanced-learn` (`SMOTE`)
- **Visualization:** `matplotlib`, `seaborn`
- **Persistence & Testing:** `joblib`, `pytest`, `nbformat`

> *Environment Note:* TensorFlow does not provide pre-built wheels for Python 3.14.0, so `scikit-learn`'s `MLPClassifier` (ReLU, Adam, early stopping, L2 regularization) is used for the Neural Network experiments and persisted via `joblib`.

## 5. Project Architecture
The planned full system follows a three-tier architecture (see `diagrams/system_architecture.png` and `diagrams/architecture_and_design.md`):
1. **Presentation Layer (Flutter — Part 2):** Structured question UI, real-time keystroke listener, behavioral dashboard.
2. **Application Layer (FastAPI — Part 2):** REST API (`/predict`), preprocessing pipeline, ML inference.
3. **Data & Model Layer:** Saved `.joblib` pipelines, metadata JSON, and anonymized session logs.

## 6. Folder Structure
```text
FYP_PART1/
├── config.py                  # Central paths, seeds, feature lists, target mappings
├── main.py                    # End-to-end execution script (EDA -> Train -> Eval -> Save)
├── requirements.txt
├── data/
│   ├── raw/combined_keystroke_data.csv
│   ├── processed/             # Participant-independent train/test splits
│   └── README.md
├── notebooks/                 # 01_EDA.ipynb ... 06_Model_Comparison.ipynb
├── src/
│   ├── data/                  # load_data.py, validate_data.py, eda.py
│   ├── preprocessing/         # clean_data.py, feature_engineering.py
│   ├── models/                # random_forest.py, svm.py, neural_network.py
│   ├── evaluation/            # metrics.py, visualization.py
│   └── inference/             # predict.py (BehavioralPredictor)
├── models/
│   ├── stress/                # best_stress_model.joblib + metadata.json
│   └── confidence/            # best_confidence_model.joblib + metadata.json
├── outputs/
│   ├── eda/                   # 11 EDA plots
│   ├── evaluation/            # Confusion matrices, feature importance plots, reports
│   ├── comparison/            # Comparison CSVs and charts
│   └── reports/               # Technical report, EDA report, feature selection report
├── diagrams/                  # Architecture, ML pipeline, ER, DFD, Flutter wireframes
└── tests/                     # pytest unit & integration tests
```

## 7. Installation Instructions
```bash
cd FYP_PART1
pip install -r requirements.txt
```

## 8–11. How to Run EDA, Preprocessing, Training, and Evaluation
Run the complete reproducible pipeline from `FYP_PART1/`:
```bash
python main.py
```
Or run individual stages:
- **EDA only:** `python -m src.data.eda`
- **Tests:** `pytest -v`
- **Notebooks:** Open `notebooks/01_EDA.ipynb` through `notebooks/06_Model_Comparison.ipynb` in Jupyter/VS Code.

## 12. How to Use Saved Models (FastAPI-Ready Inference)
```python
from src.inference.predict import BehavioralPredictor

predictor = BehavioralPredictor()
result = predictor.predict({
    "answer_length_chars": 90,
    "reading_time_s": 7.26,
    "focus_to_first_char_s": 0.91,
    "response_initiation_time_s": 8.17,
    "typing_speed_wpm": 47.2,
    "mean_iki_ms": 242.2,
    "median_iki_ms": 190.0,
    "std_iki_ms": 239.3,
    "cv_iki": 0.988,
    "pause_count_1s": 3,
    "pause_count_2s": 0,
    "avg_pause_duration_s": 1.35,
    "max_pause_s": 1.58,
    "total_pause_s": 4.04,
    "backspace_ratio": 0.1,
    "bulk_delete_count": 0,
    "edit_bursts_per_100chars": 2.22,
    "cursor_jumps_per_100chars": 0.0,
    "rewrite_ratio": 1.111,
    "pre_submit_delay_s": 0.68,
})
print(result)
```

## 13. Actual Results & Limitations
### Stress Prediction (Unseen 7 Participants, n=62)
| Model | Accuracy | Precision (Macro) | Recall (Macro) | Macro F1 | Balanced Accuracy |
|---|---|---|---|---|---|
| **Random Forest (Best)** | **0.6290** | **0.4486** | **0.3838** | **0.3977** | **0.3838** |
| Balanced Random Forest | 0.4355 | 0.3734 | 0.3224 | 0.3405 | 0.3224 |
| Neural Network (MLP) | 0.3871 | 0.3815 | 0.3291 | 0.3220 | 0.3291 |

### Confidence Prediction (Unseen 7 Participants, n=66)
| Model | Accuracy | Precision (Macro) | Recall (Macro) | Macro F1 | Balanced Accuracy |
|---|---|---|---|---|---|
| Random Forest | 0.5758 | 0.5282 | 0.4066 | 0.4150 | 0.4066 |
| Balanced Random Forest | 0.5303 | 0.4979 | 0.4438 | 0.4537 | 0.4438 |
| **Neural Network (MLP, Best)** | **0.6667** | **0.6361** | **0.5684** | **0.5846** | **0.5684** |

- **Proposal 75% Objective:** Under strict participant-independent evaluation (unseen users in test), the models achieve **62.90%–69.35%** accuracy on Stress and **66.67%** accuracy (0.5846 Macro F1) on Confidence. This is an honest reflection of inter-individual typing variance across 32 participants and strong class imbalance (~70% majority class). Part 2 will address this via larger multi-session data collection and per-user baseline normalization.
