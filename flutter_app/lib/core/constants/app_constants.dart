/// Application-wide constants and ML feature schema definitions.
class AppConstants {
  AppConstants._();

  static const String appName = 'Keystroke Behavioral AI';
  static const String appSubtitle =
      'Keystroke-Based Behavioral Analysis for Confidence Research';
  static const String appVersion = '1.0.0-part2a';

  static const List<String> confidenceFeatures = [
    "response_start_ms",
    "trial_completion_ms",
    "typing_duration_ms",
    "keypress_count",
    "keypresses_per_minute",
    "mean_interkey_ms",
    "std_interkey_ms",
    "backspace_count",
    "backspace_rate",
    "pause_count",
    "mean_pause_ms",
  ];
  static const List<String> mlRawInputFeatures = confidenceFeatures;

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
