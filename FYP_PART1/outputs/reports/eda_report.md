# Exploratory Data Analysis (EDA) Report

## 1. Dataset Overview
- **Rows**: 307 | **Columns**: 30
- **Unique Participants (`user_id`)**: 32 (2 to 10 responses per user, median 10)
- **Unique Questions (`question_id`)**: 62
- **Missing Values**: 0 columns with missing data
- **Exact Duplicate Rows**: 0

## 2. Target Variable Distributions & Class Imbalance
- **Stress (`stress_self_report`, 1–5)**: {1: 151, 2: 62, 3: 60, 4: 21, 5: 13}
  - Heavily right-skewed: 49.2% of responses are rated `1`, while `4` (21 rows, 11 users) and `5` (13 rows, 7 users) are severely underrepresented.
- **Confidence (`confidence_self_report`, 1–5)**: {1: 14, 2: 17, 3: 61, 4: 78, 5: 137}
  - Heavily left-skewed: 44.6% of responses are rated `5`, while `1` (14 rows, 6 users) and `2` (17 rows, 10 users) are severely underrepresented.
- **3-Class Ordinal Grouping Justification**: With only 6–7 unique participants in the extreme minority classes (`stress=5` and `confidence=1`), 5-class participant-independent splitting leaves too few (or zero) test participants in those classes. Grouping into **Low (1–2)**, **Moderate (3)**, and **High (4–5)** yields:
  - Stress 3-class: {'Low': 213, 'Moderate': 60, 'High': 34}
  - Confidence 3-class: {'Low': 31, 'Moderate': 61, 'High': 215}

## 3. Key Behavioral Feature Distributions & Outliers
- Typing speed (`typing_speed_wpm`) spans 7.2 to 108.8 WPM (mean 41.69, median 40.20).
- Timing features (`response_initiation_time_s`, `reading_time_s`, `mean_iki_ms`, `std_iki_ms`, `total_pause_s`) are strongly right-skewed due to occasional long thinking pauses.
- `paste_flag` is `1` in only 1 out of 307 rows (near-constant feature).
- Top features by IQR outlier count:
  - `bulk_delete_count`: 69 outliers (22.48%)
  - `cursor_jumps_per_100chars`: 49 outliers (15.96%)
  - `avg_pause_duration_s`: 32 outliers (10.42%)
  - `std_iki_ms`: 31 outliers (10.1%)
  - `response_initiation_time_s`: 29 outliers (9.45%)

## 4. Correlations with Targets (Spearman)
- **Top correlations with `stress_self_report`**:
  - `avg_pause_duration_s`: +0.2097
  - `std_iki_ms`: +0.1744
  - `reading_time_s`: +0.1718
  - `typing_speed_wpm`: -0.1708
  - `cv_iki`: +0.1586
  - `max_pause_s`: +0.1492
- **Top correlations with `confidence_self_report`**:
  - `avg_pause_duration_s`: -0.2605
  - `std_iki_ms`: -0.2498
  - `cv_iki`: -0.2329
  - `max_pause_s`: -0.2270
  - `pause_count_2s`: -0.1953
  - `mean_iki_ms`: -0.1851

## 5. Interpretation of Visualizations
- `01_stress_distribution.png` & `02_confidence_distribution.png`: Show strong skew toward low stress (1) and high confidence (5).
- `03_class_imbalance_3class.png`: Shows that even after 3-class ordinal grouping, ~70% of samples fall in the majority class (Low Stress / High Confidence), requiring class weighting (`class_weight='balanced'`) or training-fold resampling.
- `04`–`08` feature distributions: Confirm right-skewness in timing and pause metrics, supporting `RobustScaler` or `StandardScaler` with tree/kernel models.
- `09_correlation_heatmap.png`: Reveals expected multicollinearity among pause counts/durations (`pause_count_1s`, `total_pause_s`, `max_pause_s`) and IKI statistics (`mean_iki_ms`, `std_iki_ms`, `cv_iki`).
- `10_feature_target_relationships.png` & `11_categorical_relationships.png`: Illustrate subtle behavioral shifts across stress/confidence levels and experimental conditions (`relaxed` vs `pressured`).