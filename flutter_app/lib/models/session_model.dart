/// Timing metadata for a single question response within a session.
class QuestionTimingMetadata {
  final String questionId;
  final String questionCategory;
  final int questionDifficulty;
  final int questionWordCount;
  final bool isBaseline;
  final int questionDisplayMs;
  int? inputFocusMs;
  int? firstTypingMs;
  int? submissionMs;

  QuestionTimingMetadata({
    required this.questionId,
    required this.questionCategory,
    required this.questionDifficulty,
    required this.questionWordCount,
    required this.isBaseline,
    required this.questionDisplayMs,
    this.inputFocusMs,
    this.firstTypingMs,
    this.submissionMs,
  });
}

/// Anonymous assessment session metadata with immutable test version snapshot.
class AssessmentSession {
  final String anonymousSessionId;
  final String anonymousParticipantId;
  final String? testId;
  final String? testTitle;
  final int testVersion;
  final List<String> selectedQuestionIds;
  final List<Map<String, dynamic>> questionSnapshots;
  final DateTime sessionStartTime;
  DateTime? sessionEndTime;
  final String condition;
  final int totalQuestions;
  int completedQuestions;
  String status;

  AssessmentSession({
    required this.anonymousSessionId,
    required this.anonymousParticipantId,
    this.testId,
    this.testTitle,
    this.testVersion = 1,
    this.selectedQuestionIds = const [],
    this.questionSnapshots = const [],
    required this.sessionStartTime,
    this.sessionEndTime,
    this.condition = 'mobile_naturalistic',
    required this.totalQuestions,
    this.completedQuestions = 0,
    this.status = 'in_progress',
  });

  Map<String, dynamic> toJson() => {
        'anonymous_session_id': anonymousSessionId,
        'anonymous_participant_id': anonymousParticipantId,
        'test_id': testId,
        'test_title': testTitle,
        'test_version': testVersion,
        'selected_question_ids': selectedQuestionIds,
        'question_snapshots': questionSnapshots,
        'session_start_utc': sessionStartTime.toUtc().toIso8601String(),
        'session_end_utc': sessionEndTime?.toUtc().toIso8601String(),
        'condition': condition,
        'total_questions': totalQuestions,
        'completed_questions': completedQuestions,
        'status': status,
      };
}
