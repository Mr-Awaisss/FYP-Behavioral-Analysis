# Feature Selection & Leakage Prevention Report

## 1. Excluded Columns
| Column | Decision | Justification |
|---|---|---|
| `user_id` | Excluded from X (kept as group key) | Participant identifier; prevents identity memorization. Used strictly for `GroupShuffleSplit` and `StratifiedGroupKFold`. |
| `question_id` | Excluded | Item identifier; prevents memorizing specific question IDs that may not generalize to new prompts. |
| `stress_self_report` | Target A (excluded from X) | Prediction target for Task A; excluded from Task B inputs to prevent cross-target leakage. |
| `confidence_self_report` | Target B (excluded from X) | Prediction target for Task B; excluded from Task A inputs to prevent cross-target leakage. |
| `paste_flag` | Excluded | Near-constant (306/307 rows are `0`, only 1 positive instance). |
| `condition` | Excluded | Experimental manipulation label (`relaxed` vs `pressured`); unavailable in real-world deployment. |
| `is_baseline` | Excluded | Experimental block indicator; not a typing behavior signal. |
| `question_category` | Excluded | Prompt topic metadata; excluded so models learn pure keystroke dynamics. |
| `question_difficulty` | Excluded | Prompt difficulty metadata; excluded to keep inference purely behavioral. |
| `question_word_count` | Excluded | Prompt length metadata; excluded in favor of `answer_length_chars` and normalized behavioral rates. |

## 2. Included Raw Behavioral Features (20 features)
- **Typing Speed & Rhythm**: `typing_speed_wpm`, `mean_iki_ms`, `median_iki_ms`, `std_iki_ms`, `cv_iki`
- **Response Timing**: `reading_time_s`, `focus_to_first_char_s`, `response_initiation_time_s`, `pre_submit_delay_s`, `answer_length_chars`
- **Pause Behavior**: `pause_count_1s`, `pause_count_2s`, `avg_pause_duration_s`, `max_pause_s`, `total_pause_s`
- **Editing & Correction**: `backspace_ratio`, `bulk_delete_count`, `edit_bursts_per_100chars`, `cursor_jumps_per_100chars`, `rewrite_ratio`

## 3. Engineered Behavioral Features (6 features)
- `pause_rate_per_100chars` = `pause_count_1s / (answer_length_chars + 1e-6) * 100`
- `long_pause_ratio` = `pause_count_2s / (pause_count_1s + 1.0)`
- `pause_time_per_char_s` = `total_pause_s / (answer_length_chars + 1e-6)`
- `hesitation_ratio` = `focus_to_first_char_s / (response_initiation_time_s + 1e-6)`
- `editing_intensity_index` = `backspace_ratio + (edit_bursts_per_100chars / 100) + (cursor_jumps_per_100chars / 100)`
- `iki_skew_indicator` = `(mean_iki_ms - median_iki_ms) / (mean_iki_ms + 1e-6)`
