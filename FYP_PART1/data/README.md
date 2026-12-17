# Input dataset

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


The processed files retain participant_id for grouping. A single-key response has no measurable speed or interkey timing. Flutter exports null for these fields.
