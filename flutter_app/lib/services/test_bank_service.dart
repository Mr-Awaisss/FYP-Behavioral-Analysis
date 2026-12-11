import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/question_model.dart';
import '../models/test_model.dart';

class AdminStatistics {
  final int totalTests;
  final int publishedTests;
  final int draftTests;
  final int archivedTests;
  final int totalQuestions;
  final int totalAssessmentAttempts;

  const AdminStatistics({
    required this.totalTests,
    required this.publishedTests,
    required this.draftTests,
    required this.archivedTests,
    required this.totalQuestions,
    required this.totalAssessmentAttempts,
  });
}

/// Repository abstraction for dynamic tests and question banks.
abstract class TestBankService {
  Future<List<TestModel>> fetchAllTests();
  Future<List<TestModel>> fetchPublishedTests();
  Future<void> createTest(TestModel test);
  Future<TestModel> updateTest(TestModel test, {bool bumpVersion = false});
  Future<void> setTestStatus(String testId, TestStatus status);
  Future<void> deleteTest(String testId);

  Future<List<QuestionModel>> fetchQuestionsForTest(
    String testId, {
    bool activeOnly = false,
  });
  Future<List<QuestionModel>> fetchAllQuestions();
  Future<void> addQuestion(QuestionModel question);
  Future<void> bulkImportQuestions(String testId, List<QuestionModel> questions);
  Future<void> updateQuestion(QuestionModel question);
  Future<void> deleteOrDeactivateQuestion(
    String docId,
    String testId, {
    bool hardDelete = false,
  });
  Future<void> moveQuestionToTest(QuestionModel question, String targetTestId);
  Future<AdminStatistics> fetchAdminStatistics();
}

/// Cloud Firestore implementation for Admin & User dynamic test management.
class FirestoreTestBankService implements TestBankService {
  final FirebaseFirestore _firestore;

  FirestoreTestBankService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _testsCol =>
      _firestore.collection('tests');
  CollectionReference<Map<String, dynamic>> get _questionsCol =>
      _firestore.collection('questions');

  @override
  Future<List<TestModel>> fetchAllTests() async {
    final snap = await _testsCol.get();
    final tests = snap.docs.map((d) => TestModel.fromJson(d.data())).toList();
    tests.sort((a, b) => b.updatedAtUtc.compareTo(a.updatedAtUtc));
    return tests;
  }

  @override
  Future<List<TestModel>> fetchPublishedTests() async {
    final snap = await _testsCol
        .where('status', isEqualTo: TestStatus.published.name)
        .get();
    final tests = snap.docs.map((d) => TestModel.fromJson(d.data())).toList();
    tests.sort((a, b) => b.updatedAtUtc.compareTo(a.updatedAtUtc));
    return tests;
  }

  @override
  Future<void> createTest(TestModel test) async {
    await _testsCol.doc(test.testId).set(test.toJson());
  }

  @override
  Future<TestModel> updateTest(TestModel test, {bool bumpVersion = false}) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final updated = test.copyWith(
      version: bumpVersion ? test.version + 1 : test.version,
      updatedAtUtc: now,
    );
    await _testsCol.doc(updated.testId).set(updated.toJson(), SetOptions(merge: true));
    return updated;
  }

  @override
  Future<void> setTestStatus(String testId, TestStatus status) async {
    await _testsCol.doc(testId).update({
      'status': status.name,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  @override
  Future<void> deleteTest(String testId) async {
    final qSnap = await _questionsCol.where('testId', isEqualTo: testId).get();
    final batch = _firestore.batch();
    for (final doc in qSnap.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_testsCol.doc(testId));
    await batch.commit();
  }

  @override
  Future<List<QuestionModel>> fetchQuestionsForTest(
    String testId, {
    bool activeOnly = false,
  }) async {
    Query<Map<String, dynamic>> query =
        _questionsCol.where('testId', isEqualTo: testId);
    if (activeOnly) {
      query = query.where('isActive', isEqualTo: true);
    }
    final snap = await query.get();
    final list = snap.docs.map((d) => QuestionModel.fromJson(d.data())).toList();
    list.sort((a, b) {
      final cmp = a.displayOrder.compareTo(b.displayOrder);
      return cmp != 0 ? cmp : a.questionId.compareTo(b.questionId);
    });
    return list;
  }

  @override
  Future<List<QuestionModel>> fetchAllQuestions() async {
    final snap = await _questionsCol.get();
    final list = snap.docs.map((d) => QuestionModel.fromJson(d.data())).toList();
    list.sort((a, b) => a.questionId.compareTo(b.questionId));
    return list;
  }

  Future<void> _syncTestQuestionCountAndVersion(String testId) async {
    final testSnap = await _testsCol.doc(testId).get();
    if (!testSnap.exists || testSnap.data() == null) return;
    final test = TestModel.fromJson(testSnap.data()!);
    final qs = await fetchQuestionsForTest(testId);
    final activeCount = qs.where((q) => q.isActive).length;
    await _testsCol.doc(testId).update({
      'questionCount': activeCount,
      'version': test.isPublished ? test.version + 1 : test.version,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  @override
  Future<void> addQuestion(QuestionModel question) async {
    final docId = question.docId ?? '${question.testId}_q${QuestionModel.sanitizeId(question.questionId)}';
    final now = DateTime.now().toUtc().toIso8601String();
    final payload = question.copyWith(
      docId: docId,
      createdAtUtc: question.createdAtUtc ?? now,
      updatedAtUtc: now,
    );
    await _questionsCol.doc(docId).set(payload.toJson());
    await _syncTestQuestionCountAndVersion(question.testId);
  }

  @override
  Future<void> bulkImportQuestions(
    String testId,
    List<QuestionModel> questions,
  ) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final batch = _firestore.batch();
    for (final q in questions) {
      final docId = q.docId ?? '${testId}_q${QuestionModel.sanitizeId(q.questionId)}';
      final payload = q.copyWith(
        docId: docId,
        testId: testId,
        createdAtUtc: q.createdAtUtc ?? now,
        updatedAtUtc: now,
      );
      batch.set(_questionsCol.doc(docId), payload.toJson());
    }
    await batch.commit();
    await _syncTestQuestionCountAndVersion(testId);
  }

  @override
  Future<void> updateQuestion(QuestionModel question) async {
    final docId = question.docId ?? '${question.testId}_q${QuestionModel.sanitizeId(question.questionId)}';
    final now = DateTime.now().toUtc().toIso8601String();
    final payload = question.copyWith(docId: docId, updatedAtUtc: now);
    await _questionsCol.doc(docId).set(payload.toJson(), SetOptions(merge: true));
    await _syncTestQuestionCountAndVersion(question.testId);
  }

  @override
  Future<void> deleteOrDeactivateQuestion(
    String docId,
    String testId, {
    bool hardDelete = false,
  }) async {
    if (hardDelete) {
      await _questionsCol.doc(docId).delete();
    } else {
      await _questionsCol.doc(docId).update({
        'isActive': false,
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      });
    }
    await _syncTestQuestionCountAndVersion(testId);
  }

  @override
  Future<void> moveQuestionToTest(
    QuestionModel question,
    String targetTestId,
  ) async {
    final oldDocId = question.docId ?? '${question.testId}_q${QuestionModel.sanitizeId(question.questionId)}';
    final newDocId = '${targetTestId}_q${QuestionModel.sanitizeId(question.questionId)}';
    final now = DateTime.now().toUtc().toIso8601String();
    final moved = question.copyWith(
      docId: newDocId,
      testId: targetTestId,
      updatedAtUtc: now,
    );
    final batch = _firestore.batch();
    batch.set(_questionsCol.doc(newDocId), moved.toJson());
    batch.delete(_questionsCol.doc(oldDocId));
    await batch.commit();
    await _syncTestQuestionCountAndVersion(question.testId);
    await _syncTestQuestionCountAndVersion(targetTestId);
  }

  @override
  Future<AdminStatistics> fetchAdminStatistics() async {
    final tests = await fetchAllTests();
    final qAgg = await _questionsCol.count().get();
    final sessAgg = await _firestore.collection('assessment_sessions').count().get();

    return AdminStatistics(
      totalTests: tests.length,
      publishedTests: tests.where((t) => t.isPublished).length,
      draftTests: tests.where((t) => t.isDraft).length,
      archivedTests: tests.where((t) => t.isArchived).length,
      totalQuestions: qAgg.count ?? 0,
      totalAssessmentAttempts: sessAgg.count ?? 0,
    );
  }
}

/// In-memory implementation for deterministic unit & widget testing.
class InMemoryTestBankService implements TestBankService {
  final Map<String, TestModel> _tests = {};
  final Map<String, QuestionModel> _questions = {};
  int attemptCount = 0;

  @override
  Future<List<TestModel>> fetchAllTests() async => _tests.values.toList();

  @override
  Future<List<TestModel>> fetchPublishedTests() async =>
      _tests.values.where((t) => t.isPublished).toList();

  @override
  Future<void> createTest(TestModel test) async {
    _tests[test.testId] = test;
  }

  @override
  Future<TestModel> updateTest(TestModel test, {bool bumpVersion = false}) async {
    final updated = test.copyWith(
      version: bumpVersion ? test.version + 1 : test.version,
      updatedAtUtc: DateTime.now().toUtc().toIso8601String(),
    );
    _tests[updated.testId] = updated;
    return updated;
  }

  @override
  Future<void> setTestStatus(String testId, TestStatus status) async {
    final t = _tests[testId];
    if (t != null) {
      _tests[testId] = t.copyWith(status: status);
    }
  }

  @override
  Future<void> deleteTest(String testId) async {
    _tests.remove(testId);
    _questions.removeWhere((_, q) => q.testId == testId);
  }

  @override
  Future<List<QuestionModel>> fetchQuestionsForTest(
    String testId, {
    bool activeOnly = false,
  }) async {
    final list = _questions.values
        .where((q) => q.testId == testId && (!activeOnly || q.isActive))
        .toList();
    list.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    return list;
  }

  @override
  Future<List<QuestionModel>> fetchAllQuestions() async => _questions.values.toList();

  void _syncTest(String testId) {
    final t = _tests[testId];
    if (t == null) return;
    final activeCount =
        _questions.values.where((q) => q.testId == testId && q.isActive).length;
    _tests[testId] = t.copyWith(
      questionCount: activeCount,
      version: t.isPublished ? t.version + 1 : t.version,
    );
  }

  @override
  Future<void> addQuestion(QuestionModel question) async {
    final docId = question.docId ?? '${question.testId}_q${QuestionModel.sanitizeId(question.questionId)}';
    _questions[docId] = question.copyWith(docId: docId);
    _syncTest(question.testId);
  }

  @override
  Future<void> bulkImportQuestions(
    String testId,
    List<QuestionModel> questions,
  ) async {
    for (final q in questions) {
      final docId = q.docId ?? '${testId}_q${QuestionModel.sanitizeId(q.questionId)}';
      _questions[docId] = q.copyWith(docId: docId, testId: testId);
    }
    _syncTest(testId);
  }

  @override
  Future<void> updateQuestion(QuestionModel question) async {
    final docId = question.docId ?? '${question.testId}_q${QuestionModel.sanitizeId(question.questionId)}';
    _questions[docId] = question.copyWith(docId: docId);
    _syncTest(question.testId);
  }

  @override
  Future<void> deleteOrDeactivateQuestion(
    String docId,
    String testId, {
    bool hardDelete = false,
  }) async {
    if (hardDelete) {
      _questions.remove(docId);
    } else if (_questions.containsKey(docId)) {
      _questions[docId] = _questions[docId]!.copyWith(isActive: false);
    }
    _syncTest(testId);
  }

  @override
  Future<void> moveQuestionToTest(
    QuestionModel question,
    String targetTestId,
  ) async {
    final oldDocId = question.docId ?? '${question.testId}_q${QuestionModel.sanitizeId(question.questionId)}';
    final newDocId = '${targetTestId}_q${QuestionModel.sanitizeId(question.questionId)}';
    _questions.remove(oldDocId);
    _questions[newDocId] =
        question.copyWith(docId: newDocId, testId: targetTestId);
    _syncTest(question.testId);
    _syncTest(targetTestId);
  }

  @override
  Future<AdminStatistics> fetchAdminStatistics() async {
    final tests = _tests.values.toList();
    return AdminStatistics(
      totalTests: tests.length,
      publishedTests: tests.where((t) => t.isPublished).length,
      draftTests: tests.where((t) => t.isDraft).length,
      archivedTests: tests.where((t) => t.isArchived).length,
      totalQuestions: _questions.length,
      totalAssessmentAttempts: attemptCount,
    );
  }
}
