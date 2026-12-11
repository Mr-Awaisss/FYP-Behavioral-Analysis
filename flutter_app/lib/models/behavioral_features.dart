/// Behavioral feature record aligned with the Part 1 ML dataset schema.
/// Never stores typed answer text or personally identifiable information.
class BehavioralFeatures {
  final String anonymousSessionId;
  final String anonymousParticipantId;
  final String? testId;
  final int? testVersion;
  final String questionId;
  final String questionCategory;
  final int questionWordCount;
  final int isBaseline;
  final String condition;
  final int questionDifficulty;

  // 20 raw behavioral features expected by Part 1 ML models
  final int answerLengthChars;
  final double readingTimeS;
  final double focusToFirstCharS;
  final double responseInitiationTimeS;
  final double typingSpeedWpm;
  final double meanIkiMs;
  final double medianIkiMs;
  final double stdIkiMs;
  final double cvIki;
  final int pauseCount1s;
  final int pauseCount2s;
  final double avgPauseDurationS;
  final double maxPauseS;
  final double totalPauseS;
  final double backspaceRatio;
  final int bulkDeleteCount;
  final double editBurstsPer100Chars;
  final double cursorJumpsPer100Chars;
  final double rewriteRatio;
  final double preSubmitDelayS;
  final int pasteFlag;

  // Optional ground-truth self-reports (from separate participant rating UI)
  final int? stressSelfReport;
  final int? confidenceSelfReport;

  // Platform transparency & validation metadata
  final String timingSourceNote;
  final List<String> unavailableFeatures;
  final String recordedAtUtc;

  const BehavioralFeatures({
    required this.anonymousSessionId,
    required this.anonymousParticipantId,
    this.testId,
    this.testVersion,
    required this.questionId,
    required this.questionCategory,
    required this.questionWordCount,
    required this.isBaseline,
    required this.condition,
    required this.questionDifficulty,
    required this.answerLengthChars,
    required this.readingTimeS,
    required this.focusToFirstCharS,
    required this.responseInitiationTimeS,
    required this.typingSpeedWpm,
    required this.meanIkiMs,
    required this.medianIkiMs,
    required this.stdIkiMs,
    required this.cvIki,
    required this.pauseCount1s,
    required this.pauseCount2s,
    required this.avgPauseDurationS,
    required this.maxPauseS,
    required this.totalPauseS,
    required this.backspaceRatio,
    required this.bulkDeleteCount,
    required this.editBurstsPer100Chars,
    required this.cursorJumpsPer100Chars,
    required this.rewriteRatio,
    required this.preSubmitDelayS,
    required this.pasteFlag,
    this.stressSelfReport,
    this.confidenceSelfReport,
    required this.timingSourceNote,
    this.unavailableFeatures = const [],
    required this.recordedAtUtc,
  });

  /// Exact 20-feature dictionary expected by Part 1 `BehavioralPredictor.predict()`.
  Map<String, dynamic> toMlInputJson() => {
        'answer_length_chars': answerLengthChars,
        'reading_time_s': readingTimeS,
        'focus_to_first_char_s': focusToFirstCharS,
        'response_initiation_time_s': responseInitiationTimeS,
        'typing_speed_wpm': typingSpeedWpm,
        'mean_iki_ms': meanIkiMs,
        'median_iki_ms': medianIkiMs,
        'std_iki_ms': stdIkiMs,
        'cv_iki': cvIki,
        'pause_count_1s': pauseCount1s,
        'pause_count_2s': pauseCount2s,
        'avg_pause_duration_s': avgPauseDurationS,
        'max_pause_s': maxPauseS,
        'total_pause_s': totalPauseS,
        'backspace_ratio': backspaceRatio,
        'bulk_delete_count': bulkDeleteCount,
        'edit_bursts_per_100chars': editBurstsPer100Chars,
        'cursor_jumps_per_100chars': cursorJumpsPer100Chars,
        'rewrite_ratio': rewriteRatio,
        'pre_submit_delay_s': preSubmitDelayS,
      };

  Map<String, dynamic> toJson() => {
        'anonymous_session_id': anonymousSessionId,
        'user_id': anonymousParticipantId,
        if (testId != null) 'test_id': testId,
        if (testVersion != null) 'test_version': testVersion,
        'question_id': questionId,
        'question_category': questionCategory,
        'question_word_count': questionWordCount,
        'is_baseline': isBaseline,
        'condition': condition,
        'question_difficulty': questionDifficulty,
        ...toMlInputJson(),
        'paste_flag': pasteFlag,
        'stress_self_report': stressSelfReport,
        'confidence_self_report': confidenceSelfReport,
        'timing_source_note': timingSourceNote,
        'unavailable_features': unavailableFeatures,
        'recorded_at_utc': recordedAtUtc,
      };

  /// CSV header matching `combined_keystroke_data.csv` + transparency columns.
  static List<String> get csvColumns => const [
        'user_id',
        'question_id',
        'question_category',
        'question_word_count',
        'is_baseline',
        'condition',
        'question_difficulty',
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
        'paste_flag',
        'stress_self_report',
        'confidence_self_report',
        'anonymous_session_id',
        'timing_source_note',
        'unavailable_features',
        'recorded_at_utc',
      ];

  List<String> toCsvRow() => [
        anonymousParticipantId,
        questionId,
        questionCategory,
        questionWordCount.toString(),
        isBaseline.toString(),
        condition,
        questionDifficulty.toString(),
        answerLengthChars.toString(),
        readingTimeS.toString(),
        focusToFirstCharS.toString(),
        responseInitiationTimeS.toString(),
        typingSpeedWpm.toString(),
        meanIkiMs.toString(),
        medianIkiMs.toString(),
        stdIkiMs.toString(),
        cvIki.toString(),
        pauseCount1s.toString(),
        pauseCount2s.toString(),
        avgPauseDurationS.toString(),
        maxPauseS.toString(),
        totalPauseS.toString(),
        backspaceRatio.toString(),
        bulkDeleteCount.toString(),
        editBurstsPer100Chars.toString(),
        cursorJumpsPer100Chars.toString(),
        rewriteRatio.toString(),
        preSubmitDelayS.toString(),
        pasteFlag.toString(),
        stressSelfReport?.toString() ?? '',
        confidenceSelfReport?.toString() ?? '',
        anonymousSessionId,
        timingSourceNote,
        unavailableFeatures.join('|'),
        recordedAtUtc,
      ];

  factory BehavioralFeatures.fromJson(Map<String, dynamic> json) {
    return BehavioralFeatures(
      anonymousSessionId: json['anonymous_session_id'] as String? ?? '',
      anonymousParticipantId: json['user_id'] as String? ?? '',
      testId: json['test_id'] as String?,
      testVersion: (json['test_version'] as num?)?.toInt(),
      questionId: (json['question_id'] ?? '').toString(),
      questionCategory: json['question_category'] as String,
      questionWordCount: (json['question_word_count'] as num).toInt(),
      isBaseline: (json['is_baseline'] as num).toInt(),
      condition: json['condition'] as String? ?? 'mobile_naturalistic',
      questionDifficulty: (json['question_difficulty'] as num).toInt(),
      answerLengthChars: (json['answer_length_chars'] as num).toInt(),
      readingTimeS: (json['reading_time_s'] as num).toDouble(),
      focusToFirstCharS: (json['focus_to_first_char_s'] as num).toDouble(),
      responseInitiationTimeS: (json['response_initiation_time_s'] as num).toDouble(),
      typingSpeedWpm: (json['typing_speed_wpm'] as num).toDouble(),
      meanIkiMs: (json['mean_iki_ms'] as num).toDouble(),
      medianIkiMs: (json['median_iki_ms'] as num).toDouble(),
      stdIkiMs: (json['std_iki_ms'] as num).toDouble(),
      cvIki: (json['cv_iki'] as num).toDouble(),
      pauseCount1s: (json['pause_count_1s'] as num).toInt(),
      pauseCount2s: (json['pause_count_2s'] as num).toInt(),
      avgPauseDurationS: (json['avg_pause_duration_s'] as num).toDouble(),
      maxPauseS: (json['max_pause_s'] as num).toDouble(),
      totalPauseS: (json['total_pause_s'] as num).toDouble(),
      backspaceRatio: (json['backspace_ratio'] as num).toDouble(),
      bulkDeleteCount: (json['bulk_delete_count'] as num).toInt(),
      editBurstsPer100Chars: (json['edit_bursts_per_100chars'] as num).toDouble(),
      cursorJumpsPer100Chars: (json['cursor_jumps_per_100chars'] as num).toDouble(),
      rewriteRatio: (json['rewrite_ratio'] as num).toDouble(),
      preSubmitDelayS: (json['pre_submit_delay_s'] as num).toDouble(),
      pasteFlag: (json['paste_flag'] as num).toInt(),
      stressSelfReport: (json['stress_self_report'] as num?)?.toInt(),
      confidenceSelfReport: (json['confidence_self_report'] as num?)?.toInt(),
      timingSourceNote: json['timing_source_note'] as String? ?? '',
      unavailableFeatures: (json['unavailable_features'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      recordedAtUtc: json['recorded_at_utc'] as String? ?? '',
    );
  }
}
