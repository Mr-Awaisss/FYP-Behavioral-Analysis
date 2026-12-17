# Keystroke-Based AI Behavioral Analysis System (FYP Part 1 — 40%)

**COMSATS University Islamabad (CUI), Lahore Campus — BS Computer Science (Session 2026–2027)**  
**Group Members:** Muhammad Awais (FA23-BCS-103), Moeed Tasneem Butt (FA23-BCS-087)

---


## Training and prediction

Run these commands from FYP_PART1 in a Python virtual environment. The saved model was trained with scikit-learn 1.10.0.

```sh
python -m pip install -r requirements.txt
python main.py
python -m pytest -q
```

Keep confidence_typing_features_8256.csv in the parent directory of FYP_PART1. See config.py for the input order.

| Source | Rows | Participants | Inputs | Target |
|---|---:|---:|---:|---|
| confidence_typing_features_8256.csv | 8,256 | 103 | 11 | confidence_rating binned into 3 classes: 0 Low (1–2), 1 Medium (3–5), 2 High (6–7) |

The dataset contains 8,256 original observations from 103 participants. Each row contributes once to the split, including repeated responses to the same question. The split keeps every participant in one group so their responses cannot appear in both training and evaluation.

| Split | Participants | Low | Medium | High | Total responses |
|---|---:|---:|---:|---:|---:|
| Training | 82 | 1,572 | 2,113 | 2,907 | 6,592 |
| Holdout | 21 | 536 | 531 | 597 | 1,664 |
| Total | 103 | 2,108 | 2,644 | 3,504 | 8,256 |

Four-fold grouped cross-validation selects a random forest or SVM by macro F1 on training participants. The separate 20% participant holdout is used for evaluation. Each pipeline learns median imputation and robust scaling on the training fold. IDs and confidence ratings are excluded from inputs.

To score an exported JSON record from Flutter, run the following from FYP_PART1.

```python
import json
from src.inference.predict import BehavioralPredictor
with open("export.json", encoding="utf-8") as file:
    records = json.load(file)
predictor = BehavioralPredictor()
print(predictor.predict(records[0]))
```

## Results and limitations

| Model | CV macro F1 | Holdout accuracy | Holdout macro F1 |
|---|---:|---:|---:|
| Random Forest | 0.3499 | 36.54% | 0.3517 |
| SVM | 0.2770 | 34.98% | 0.2680 |

The random forest had the highest validation macro F1. Always predicting High would score 35.88% accuracy on this holdout.

The confidence model remains weak for individual predictions. The model has not been validated on new free-form mobile responses. Use these results for research only.

Current results are in outputs/comparison, the random_forest and svm files in outputs/evaluation, and the confidence_rating_summary.csv file in outputs/reports.
