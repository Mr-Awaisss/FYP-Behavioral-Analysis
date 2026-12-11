/// Application-wide constants and ML feature schema definitions.
class AppConstants {
  AppConstants._();

  static const String appName = 'Keystroke Behavioral AI';
  static const String appSubtitle =
      'Keystroke-Based Behavioral Analysis for Confidence & Stress Research';
  static const String appVersion = '1.0.0-part2a';

  /// Exact 20 raw behavioral features expected by the Part 1 ML pipelines.
  static const List<String> mlRawInputFeatures = [
    'answer_length_chars',
    'reading_time_s',
    'focus_to_first_char_s',
    'response_initiation_time_s',
    'typing_speed_wpm',
    'mean_iki_ms',
    'median_iki_ms',
    'std_iki_ms',
    'cv_iki',
    'pause_count_1s',
    'pause_count_2s',
    'avg_pause_duration_s',
    'max_pause_s',
    'total_pause_s',
    'backspace_ratio',
    'bulk_delete_count',
    'edit_bursts_per_100chars',
    'cursor_jumps_per_100chars',
    'rewrite_ratio',
    'pre_submit_delay_s',
  ];

  static const int pauseThreshold1sMs = 1000;
  static const int pauseThreshold2sMs = 2000;
  static const int bulkDeleteMinChars = 3;
  static const int pasteMinChars = 4;

  static const String privacyNotice =
      'This research application records typing timing and editing metrics '
      '(typing speed, pauses, backspaces, and response latency) along with your '
      'submitted responses in your authenticated Firebase account. CSV/JSON ML '
      'feature exports keep behavioral vectors separated from account identity.';
}
