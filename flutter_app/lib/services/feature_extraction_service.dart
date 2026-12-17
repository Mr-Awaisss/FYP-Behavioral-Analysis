import 'dart:math';
import '../core/constants/app_constants.dart';
import '../models/behavioral_features.dart';
import '../models/question_model.dart';
import 'keystroke_capture_service.dart';

class FeatureExtractionService {
  const FeatureExtractionService();

  double _round(num value, int decimals) =>
      double.parse(value.toStringAsFixed(decimals));

  BehavioralFeatures extract({
    required KeystrokeCaptureService capture,
    required QuestionModel question,
    required String anonymousSessionId,
    required String anonymousParticipantId,
    String? testId,
    int? testVersion,
  }) {
    // Each text-changing update counts once, including IME replacements.
    final edits = capture.events
        .where((e) => e.charsInserted > 0 || e.charsDeleted > 0)
        .toList();
    final count = edits.length;
    final deletes = edits
        .where((e) => e.charsDeleted > 0 && e.charsInserted == 0)
        .length;
    final rate = count == 0 ? 0.0 : _round(deletes / count, 6);
    final display = capture.questionDisplayMs!;
    final first = capture.firstTypingMs ?? display;
    final duration = max(0, (capture.lastEditMs ?? first) - first);
    final gaps = edits
        .map((e) => e.intervalSincePreviousEditMs)
        .whereType<int>()
        .toList();
    final pauses = gaps
        .where((g) => g >= AppConstants.pauseThreshold1sMs)
        .toList();
    final mean = gaps.isEmpty
        ? 0.0
        : gaps.reduce((a, b) => a + b) / gaps.length;
    final variance = gaps.isEmpty
        ? 0.0
        : gaps.fold<double>(0, (sum, g) => sum + pow(g - mean, 2)) /
              gaps.length;

    return BehavioralFeatures.fromJson({
      'anonymous_session_id': anonymousSessionId,
      'participant_id': anonymousParticipantId,
      'test_id': testId,
      'test_version': testVersion,
      'question_id': question.questionId,
      'text_id': question.questionId,
      'response_start_ms': max(0, first - display),
      'trial_completion_ms': max(0, capture.submissionMs! - display),
      'typing_duration_ms': duration,
      'keypress_count': count,
      'keypresses_per_minute': duration == 0
          ? null
          : _round(gaps.length * 60000 / duration, 6),
      'mean_interkey_ms': gaps.isEmpty ? null : _round(mean, 3),
      'std_interkey_ms': gaps.isEmpty ? null : _round(sqrt(variance), 3),
      'backspace_count': deletes,
      'backspace_rate': rate,
      'pause_count': pauses.length,
      'mean_pause_ms': pauses.isEmpty
          ? 0.0
          : _round(pauses.reduce((a, b) => a + b) / pauses.length, 3),
      'recorded_at_utc': DateTime.now().toUtc().toIso8601String(),
    });
  }
}
