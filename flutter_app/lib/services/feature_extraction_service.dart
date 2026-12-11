import 'dart:math';
import '../core/constants/app_constants.dart';
import '../models/behavioral_features.dart';
import '../models/question_model.dart';
import '../models/typing_event.dart';
import 'keystroke_capture_service.dart';

/// Computes ML-compatible behavioral features from recorded TypingEvents.
class FeatureExtractionService {
  const FeatureExtractionService();

  double _round(double value, int decimals) {
    final factor = pow(10, decimals);
    return (value * factor).round() / factor;
  }

  double _median(List<double> sorted) {
    if (sorted.isEmpty) return 0.0;
    final mid = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[mid];
    return (sorted[mid - 1] + sorted[mid]) / 2.0;
  }

  BehavioralFeatures extract({
    required KeystrokeCaptureService capture,
    required QuestionModel question,
    required String anonymousSessionId,
    required String anonymousParticipantId,
    required int finalAnswerLengthChars,
    String? testId,
    int? testVersion,
    String condition = 'mobile_naturalistic',
    int? stressSelfReport,
    int? confidenceSelfReport,
  }) {
    final events = capture.events;
    final editEvents = events.where((e) => e.isEditEvent).toList();
    final unavailable = <String>[];

    final displayMs = capture.questionDisplayMs;
    final focusMs = capture.inputFocusMs;
    final firstMs = capture.firstTypingMs;
    final lastMs = capture.lastEditMs;
    final submitMs = capture.submissionMs ?? DateTime.now().millisecondsSinceEpoch;

    if (focusMs == null) {
      unavailable.add('focus_to_first_char_s');
    }

    final readingTimeS = (displayMs != null && focusMs != null)
        ? (focusMs - displayMs).clamp(0, 1 << 30) / 1000.0
        : 0.0;
    final focusToFirstS = (focusMs != null && firstMs != null)
        ? (firstMs - focusMs).clamp(0, 1 << 30) / 1000.0
        : 0.0;
    final responseInitS = (displayMs != null && firstMs != null)
        ? (firstMs - displayMs).clamp(0, 1 << 30) / 1000.0
        : readingTimeS + focusToFirstS;

    // Inter-edit intervals (IKIs) in milliseconds
    final ikisMs = editEvents
        .map((e) => e.intervalSincePreviousEditMs)
        .whereType<int>()
        .map((v) => v.toDouble())
        .toList();

    double meanIkiMs = 0.0;
    double medianIkiMs = 0.0;
    double stdIkiMs = 0.0;
    double cvIki = 0.0;

    if (ikisMs.isEmpty) {
      unavailable.addAll(['mean_iki_ms', 'median_iki_ms', 'std_iki_ms', 'cv_iki']);
    } else {
      meanIkiMs = ikisMs.reduce((a, b) => a + b) / ikisMs.length;
      final sorted = List<double>.from(ikisMs)..sort();
      medianIkiMs = _median(sorted);
      if (ikisMs.length > 1) {
        final variance = ikisMs
                .map((v) => pow(v - meanIkiMs, 2))
                .reduce((a, b) => a + b) /
            ikisMs.length;
        stdIkiMs = sqrt(variance);
      }
      cvIki = meanIkiMs > 0 ? stdIkiMs / meanIkiMs : 0.0;
    }

    // Typing speed (WPM): (chars / 5) / (active_typing_minutes)
    double typingSpeedWpm = 0.0;
    if (finalAnswerLengthChars > 0 && firstMs != null && lastMs != null) {
      final activeSeconds = ((lastMs - firstMs) / 1000.0).clamp(0.5, 36000.0);
      typingSpeedWpm = (finalAnswerLengthChars / 5.0) / (activeSeconds / 60.0);
    }

    // Pauses >= 1.0s and >= 2.0s
    final pauses1s = ikisMs.where((ms) => ms >= AppConstants.pauseThreshold1sMs).toList();
    final pauses2s = ikisMs.where((ms) => ms >= AppConstants.pauseThreshold2sMs).toList();
    final pauseCount1s = pauses1s.length;
    final pauseCount2s = pauses2s.length;
    final totalPauseS = pauses1s.fold<double>(0.0, (sum, ms) => sum + ms / 1000.0);
    final avgPauseS = pauseCount1s > 0 ? totalPauseS / pauseCount1s : 0.0;
    final maxPauseS = pauses1s.isNotEmpty ? pauses1s.reduce(max) / 1000.0 : 0.0;

    // Editing & deletion metrics aligned with Part 1 dataset definitions
    final totalInserted = editEvents.fold<int>(0, (s, e) => s + e.charsInserted);
    final totalDeleted = editEvents.fold<int>(0, (s, e) => s + e.charsDeleted);

    final backspaceRatio = totalInserted > 0 ? totalDeleted / totalInserted : 0.0;
    final rewriteRatio = finalAnswerLengthChars > 0
        ? (totalInserted / finalAnswerLengthChars).clamp(1.0, 100.0)
        : 1.0;

    final bulkDeleteCount = editEvents
        .where((e) => e.type == TypingEventType.bulkDeletion)
        .length;

    // Edit bursts: transitions from non-deletion into deletion/replacement episodes
    int editBursts = 0;
    bool inEditEpisode = false;
    for (final e in editEvents) {
      final isCorrection = e.charsDeleted > 0;
      if (isCorrection && !inEditEpisode) {
        editBursts++;
        inEditEpisode = true;
      } else if (!isCorrection) {
        inEditEpisode = false;
      }
    }

    final cursorJumps =
        events.where((e) => e.type == TypingEventType.cursorJump).length;
    final scalePer100 = finalAnswerLengthChars > 0 ? 100.0 / finalAnswerLengthChars : 0.0;
    final editBurstsPer100 = editBursts * scalePer100;
    final cursorJumpsPer100 = cursorJumps * scalePer100;

    final preSubmitDelayS = lastMs != null
        ? (submitMs - lastMs).clamp(0, 1 << 30) / 1000.0
        : 0.0;

    final pasteFlag = editEvents.any((e) => e.type == TypingEventType.pasteOrBulkInsert)
        ? 1
        : 0;

    final timingNote = capture.hardwareKeyObserved
        ? 'hardwareKeyEvent+textEditingValue'
        : 'textEditingValue_observed_intervals';

    return BehavioralFeatures(
      anonymousSessionId: anonymousSessionId,
      anonymousParticipantId: anonymousParticipantId,
      testId: testId,
      testVersion: testVersion,
      questionId: question.questionId,
      questionCategory: question.category,
      questionWordCount: question.wordCount,
      isBaseline: question.isBaseline ? 1 : 0,
      condition: condition,
      questionDifficulty: question.difficulty,
      answerLengthChars: finalAnswerLengthChars,
      readingTimeS: _round(readingTimeS, 2),
      focusToFirstCharS: _round(focusToFirstS, 2),
      responseInitiationTimeS: _round(responseInitS, 2),
      typingSpeedWpm: _round(typingSpeedWpm, 1),
      meanIkiMs: _round(meanIkiMs, 1),
      medianIkiMs: _round(medianIkiMs, 1),
      stdIkiMs: _round(stdIkiMs, 1),
      cvIki: _round(cvIki, 3),
      pauseCount1s: pauseCount1s,
      pauseCount2s: pauseCount2s,
      avgPauseDurationS: _round(avgPauseS, 2),
      maxPauseS: _round(maxPauseS, 2),
      totalPauseS: _round(totalPauseS, 2),
      backspaceRatio: _round(backspaceRatio, 3),
      bulkDeleteCount: bulkDeleteCount,
      editBurstsPer100Chars: _round(editBurstsPer100, 2),
      cursorJumpsPer100Chars: _round(cursorJumpsPer100, 2),
      rewriteRatio: _round(rewriteRatio, 3),
      preSubmitDelayS: _round(preSubmitDelayS, 2),
      pasteFlag: pasteFlag,
      stressSelfReport: stressSelfReport,
      confidenceSelfReport: confidenceSelfReport,
      timingSourceNote: timingNote,
      unavailableFeatures: unavailable,
      recordedAtUtc: DateTime.now().toUtc().toIso8601String(),
    );
  }
}
