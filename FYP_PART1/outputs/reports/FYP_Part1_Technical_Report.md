# FYP Part 1 (40%) Technical Report
## Keystroke-Based AI Behavioral Analysis System for Confidence and Stress Detection

**Institution:** Department of Computer Science, COMSATS University Islamabad (CUI), Lahore Campus  
**Authors:** Muhammad Awais (FA23-BCS-103), Moeed Tasneem Butt (FA23-BCS-087)  
**Session:** 2026–2027  

---

## 1. Introduction
Digital assessments, remote interviews, and online learning platforms increasingly require non-invasive ways to understand user engagement, hesitation, stress, and confidence. Traditional affective and behavioral assessment relies on physiological sensors (heart rate, galvanic skin response), cameras, or microphones—approaches that are expensive, privacy-intrusive, and impractical for everyday mobile deployment [1, 5]. Keystroke dynamics offers a passive, software-only alternative by analyzing *how* a user types rather than *what* they type.

## 2. Problem Statement
Existing behavioral monitoring tools rarely translate keystroke-dynamics research into a privacy-preserving, cross-platform mobile pipeline capable of estimating user stress and confidence in real time. Part 1 of this Final Year Project establishes the data science, feature engineering, participant-independent machine learning modeling, and initial system architecture required before full Flutter and FastAPI integration in Part 2.

## 3. Project Objectives (Part 1)
1. Validate and explore the collected keystroke dynamics dataset (`combined_keystroke_data.csv`).
2. Design a leakage-free, participant-independent preprocessing and feature engineering pipeline.
3. Train, tune, and evaluate **Random Forest**, **Support Vector Machine (SVM)**, and **Neural Network** classifiers independently for **Stress** and **Confidence** estimation.
4. Benchmark model performance against the proposal's 75% accuracy objective without fabricating or inflating metrics.
5. Package the best-performing pipelines for Part 2 FastAPI deployment and produce initial system design diagrams and UI wireframes.

## 4. Literature Review Summary
Keystroke dynamics has a well-established foundation in behavioral biometrics for user authentication and profiling [1, 2, 3, 4]. Beyond identity verification, cognitive-load studies demonstrate that mental workload, uncertainty, and stress alter typing tempo, pause duration, response latency, and correction/backspace frequency [5]. Machine learning approaches—particularly ensemble methods (Random Forest), kernel methods (SVM), and neural networks—have shown strong utility in modeling high-dimensional keystroke patterns [6].

## 5. Dataset Description
- **File:** `data/raw/combined_keystroke_data.csv`
- **Dimensions:** 307 records × 30 columns
- **Participants:** 32 unique `user_id` values (2 to 10 responses per participant; median 10)
- **Questions:** 62 unique `question_id` values spanning 6 categories (`baseline`: 64, `personal`: 54, `academic`: 49, `ethics`: 47, `everyday`: 47, `hypothetical`: 46)
- **Data Quality:** 0 missing values, 0 exact duplicate rows, 0 duplicate `(user_id, question_id)` pairs.

## 6. Exploratory Data Analysis (EDA)
All 11 EDA visualizations are saved in `outputs/eda/` and summarized in `outputs/reports/eda_report.md`:
- **Target Imbalance (`01_stress_distribution.png`, `02_confidence_distribution.png`, `03_class_imbalance_3class.png`):**
  - `stress_self_report` (1–5): `{1: 151, 2: 62, 3: 60, 4: 21, 5: 13}` (only 7 users ever reported `5`).
  - `confidence_self_report` (1–5): `{1: 14, 2: 17, 3: 61, 4: 78, 5: 137}` (only 6 users ever reported `1`).
- **Behavioral Distributions (`04`–`08`):** Typing speed ranges from 7.2 to 108.8 WPM (mean 41.69, median 40.20). Timing and pause features (`response_initiation_time_s`, `avg_pause_duration_s`, `mean_iki_ms`, `std_iki_ms`) exhibit strong right-skew due to genuine thinking pauses.
- **Correlations (`09_correlation_heatmap.png`):**
  - `stress_self_report` correlates positively with `avg_pause_duration_s` ($\rho = +0.2097$), `std_iki_ms` ($+0.1744$), and `reading_time_s` ($+0.1718$), and negatively with `typing_speed_wpm` ($-0.1708$).
  - `confidence_self_report` correlates negatively with `avg_pause_duration_s` ($\rho = -0.2605$), `std_iki_ms` ($-0.2498$), `cv_iki` ($-0.2329$), and `max_pause_s` ($-0.2270$).

## 7. Data Preprocessing Methodology
### 7.1 Target Formulation (3-Class Ordinal Grouping)
Because 5-class Likert classification is infeasible under participant-independent splitting when extreme classes appear in only 6–7 users, targets were mapped to 3 ordinal categories:
- **Low (0):** Likert `1` or `2` (Stress: 213; Confidence: 31)
- **Moderate (1):** Likert `3` (Stress: 60; Confidence: 61)
- **High (2):** Likert `4` or `5` (Stress: 34; Confidence: 215)

### 7.2 Participant-Independent Splitting & Leakage Prevention
- `StratifiedGroupKFold(n_splits=5, shuffle=True, random_state=42)` grouped by `user_id` guarantees zero participant overlap between train (25 users) and test (7 unseen users):
  - **Stress:** 245 train rows (`{0: 169, 1: 51, 2: 25}`), 62 test rows (`{0: 44, 1: 9, 2: 9}`).
  - **Confidence:** 241 train rows (`{0: 18, 1: 47, 2: 176}`), 66 test rows (`{0: 13, 1: 14, 2: 39}`).
- Excluded identifiers (`user_id`, `question_id`), cross-targets, near-constant `paste_flag` (306/307 zeros), and experimental metadata (`condition`, `is_baseline`, `question_category`, `question_difficulty`, `question_word_count`) so inference relies purely on typing behavior (documented in `outputs/reports/feature_selection_report.md`).
- All imputers (`SimpleImputer(strategy="median")`), scalers (`RobustScaler`), and resampling (`SMOTE` for Neural Network) are fit strictly inside training folds.

## 8. Feature Engineering
`BehavioralFeatureEngineer` (`src/preprocessing/feature_engineering.py`) appends 6 non-redundant behavioral ratios to the 20 raw keystroke features (26 features total):
1. `pause_rate_per_100chars` = `pause_count_1s / (answer_length_chars + 1e-6) * 100`
2. `long_pause_ratio` = `pause_count_2s / (pause_count_1s + 1.0)`
3. `pause_time_per_char_s` = `total_pause_s / (answer_length_chars + 1e-6)`
4. `hesitation_ratio` = `focus_to_first_char_s / (response_initiation_time_s + 1e-6)`
5. `editing_intensity_index` = `backspace_ratio + (edit_bursts_per_100chars / 100) + (cursor_jumps_per_100chars / 100)`
6. `iki_skew_indicator` = `(mean_iki_ms - median_iki_ms) / (mean_iki_ms + 1e-6)`

## 9. Machine Learning Methodology & Architectures
Each task (Stress and Confidence) was trained independently using 4-fold `StratifiedGroupKFold` `GridSearchCV` optimizing **Macro F1**:
1. **Random Forest:** `RandomForestClassifier` with tuned `n_estimators`, `max_depth`, `min_samples_leaf`, and `class_weight`.
2. **Support Vector Machine (SVM):** `RobustScaler` + `SVC(probability=True)` with tuned `kernel` (`rbf`, `linear`), `C`, `gamma`, and `class_weight`.
3. **Neural Network (MLP):** `RobustScaler` + in-fold `SMOTE(k_neighbors=3)` + compact `MLPClassifier` (ReLU, Adam, `early_stopping=True`, L2 `alpha`, tuned `hidden_layer_sizes` and `learning_rate_init`).

## 10. Evaluation Metrics & Results
### 10.1 Stress Prediction Comparison (Unseen Test Set, n=62)
| Model | Accuracy | Precision (Macro) | Recall (Macro) | Macro F1 | Weighted F1 | Balanced Accuracy |
|---|---|---|---|---|---|---|
| **Random Forest** | **0.6290** | **0.4486** | **0.3838** | **0.3977** | **0.6102** | **0.3838** |
| SVM | 0.6935 | 0.2350 | 0.3258 | 0.2730 | 0.5813 | 0.3258 |
| Neural Network | 0.3871 | 0.3815 | 0.3291 | 0.3220 | 0.4301 | 0.3291 |

**Selected Best Stress Model:** **Random Forest** (`max_depth=4`, `min_samples_leaf=3`, `n_estimators=100`, `class_weight='balanced'`), achieving the highest Macro F1 (**0.3977**) and Balanced Accuracy (**0.3838**).

### 10.2 Confidence Prediction Comparison (Unseen Test Set, n=66)
| Model | Accuracy | Precision (Macro) | Recall (Macro) | Macro F1 | Weighted F1 | Balanced Accuracy |
|---|---|---|---|---|---|---|
| Random Forest | 0.5758 | 0.5282 | 0.4066 | 0.4150 | 0.5334 | 0.4066 |
| SVM | 0.5909 | 0.4244 | 0.3675 | 0.3300 | 0.4865 | 0.3675 |
| **Neural Network** | **0.6667** | **0.6361** | **0.5684** | **0.5846** | **0.6565** | **0.5684** |

**Selected Best Confidence Model:** **Neural Network (MLP)** (`hidden_layer_sizes=(32, 16)`, `alpha=0.001`, `learning_rate_init=0.005`, with in-fold `SMOTE`), outperforming both RF and SVM across every metric (Accuracy **0.6667**, Macro F1 **0.5846**, Balanced Accuracy **0.5684**).

## 11. Discussion
- **Why Accuracy Alone Is Misleading:** On Stress prediction, SVM achieved 69.35% accuracy only by collapsing toward the majority `Low` class (`class_weight=None`, Macro F1 = 0.2730). Random Forest with `class_weight='balanced'` provided better minority-class recall and the highest Macro F1 (0.3977).
- **Confidence vs. Stress:** Behavioral signals (especially pause duration and IKI variability) correlate more strongly with confidence ($\rho \approx -0.26$) than with stress ($\rho \approx +0.21$), enabling the Neural Network + SMOTE pipeline to reach 66.67% accuracy and 0.5846 Macro F1 on unseen participants.
- **Comparison with 75% Proposal Objective:** Neither task reaches the 75% accuracy target under strict participant-independent evaluation. This is expected given the small cohort (32 users), ~70% class imbalance, and large inter-individual baseline typing differences.

## 12. Limitations
1. **Sample Size:** 307 records from 32 participants limits generalization for complex models.
2. **Severe Class Imbalance:** ~70% of responses fall in `Low` Stress / `High` Confidence.
3. **Inter-Individual Baseline Variance:** Without per-user baseline normalization (e.g., z-scoring relative to a user's `is_baseline` typing speed), fast/slow typists are harder to separate across unseen users.
4. **Subjective Ground Truth:** Self-reported Likert ratings are inherently noisy and not clinical diagnoses.

## 13. Conclusion & Part 2 Future Work
Part 1 successfully established a reproducible, leakage-free ML pipeline, evaluated all 6 model experiments, saved the best Stress (Random Forest) and Confidence (Neural Network) pipelines, and produced architecture diagrams and Flutter UI wireframes. **Part 2** will focus on:
- Building the **FastAPI** `/predict` service wrapping `BehavioralPredictor`.
- Implementing the **Flutter** mobile app (question UI, keystroke capture engine, behavioral dashboard).
- Collecting a larger, more balanced dataset and adding **per-user baseline calibration** to progress toward the 75% accuracy objective.

## 14. References
[1] H. Guo, J. Zhang, and C. Zhang, “Behavioral Biometrics Based on Keystroke Dynamics: A Survey,” *ACM Computing Surveys*, 2020.  
[2] K. S. Killourhy and R. A. Maxion, “Comparing Anomaly-Detection Algorithms for Keystroke Dynamics,” *Proc. IEEE/IFIP DSN*, 2009.  
[3] R. Giot, M. El-Abed, and C. Rosenberger, “Keystroke Dynamics Authentication for Collaborative Systems,” *IEEE International Conference on Collaborative Computing*, 2009.  
[4] M. Teh, A. T. Teoh, and S. Yue, “A Survey of Keystroke Dynamics Biometrics,” *The Scientific World Journal*, 2013.  
[5] A. De Carvalho, L. H. R. de Carvalho, and A. C. P. L. F. de Carvalho, “Cognitive Load Detection Using Keystroke Dynamics,” *Expert Systems with Applications*, 2021.  
[6] Y. Gao et al., “Machine Learning Approaches to Behavioral Biometrics: A Comprehensive Survey,” *arXiv*, 2023.
