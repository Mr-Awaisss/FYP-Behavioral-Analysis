import 'dart:math';
import 'package:uuid/uuid.dart';
import '../core/constants/questions_data.dart';
import '../models/question_model.dart';
import '../models/session_model.dart';
import '../models/test_model.dart';

/// Manages anonymous assessment sessions, dynamic question selection,
/// and immutable question snapshots for test versioning consistency.
class SessionService {
  final _uuid = const Uuid();

  /// Selects questions according to the test's configuration (fixed vs random).
  List<QuestionModel> selectQuestionsForTest({
    required TestModel test,
    required List<QuestionModel> bankQuestions,
    Random? random,
  }) {
    final active = bankQuestions.where((q) => q.isActive).toList();
    if (active.isEmpty) return [];

    final count = test.questionCount > 0 && test.questionCount < active.length
        ? test.questionCount
        : active.length;

    if (test.selectionMode == QuestionSelectionMode.random) {
      final pool = List<QuestionModel>.from(active)..shuffle(random ?? Random());
      return pool.take(count).toList();
    }

    active.sort((a, b) {
      final cmp = a.displayOrder.compareTo(b.displayOrder);
      return cmp != 0 ? cmp : a.questionId.compareTo(b.questionId);
    });
    return active.take(count).toList();
  }

  AssessmentSession createSession({
    required String anonymousParticipantId,
    TestModel? test,
    List<QuestionModel>? questions,
    String condition = 'mobile_naturalistic',
  }) {
    final qList = questions ?? QuestionsData.defaultQuestions;
    return AssessmentSession(
      anonymousSessionId: 'S_${_uuid.v4().substring(0, 8)}',
      anonymousParticipantId: anonymousParticipantId,
      testId: test?.testId,
      testTitle: test?.title,
      testVersion: test?.version ?? 1,
      selectedQuestionIds: qList.map((q) => q.questionId).toList(),
      questionSnapshots: qList.map((q) => q.toSnapshotMap()).toList(),
      sessionStartTime: DateTime.now(),
      condition: condition,
      totalQuestions: qList.length,
    );
  }
}
