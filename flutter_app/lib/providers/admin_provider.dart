import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../models/question_model.dart';
import '../models/test_model.dart';
import '../services/authentication_service.dart';
import '../services/question_import_service.dart';
import '../services/test_bank_service.dart';

/// State management for Admin Test & Question Bank operations.
/// Enforces role-based authorization before executing any admin mutation.
class AdminProvider extends ChangeNotifier {
  final TestBankService _testBankService;
  final QuestionImportService _importService;
  final _uuid = const Uuid();

  AuthUser? _currentUser;
  List<TestModel> _tests = [];
  List<QuestionModel> _allQuestions = [];
  AdminStatistics? _statistics;
  ImportPreviewResult? _importPreview;
  bool _isLoading = false;
  String? _errorMessage;

  AdminProvider({
    TestBankService? testBankService,
    QuestionImportService? importService,
  })  : _testBankService = testBankService ?? FirestoreTestBankService(),
        _importService = importService ?? QuestionImportService();

  void syncUser(AuthUser? user) {
    _currentUser = user;
  }

  void _requireAdmin() {
    if (_currentUser == null || !_currentUser!.isAdmin) {
      throw StateError('Unauthorized: Administrator role is required.');
    }
  }

  List<TestModel> get tests => List.unmodifiable(_tests);
  List<QuestionModel> get allQuestions => List.unmodifiable(_allQuestions);
  AdminStatistics? get statistics => _statistics;
  ImportPreviewResult? get importPreview => _importPreview;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadDashboard() async {
    _requireAdmin();
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _tests = await _testBankService.fetchAllTests();
      _allQuestions = await _testBankService.fetchAllQuestions();
      _statistics = await _testBankService.fetchAdminStatistics();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<TestModel> createTest({
    required String title,
    required String description,
    required String category,
    required String instructions,
    required int estimatedDurationMinutes,
    required int questionCount,
    required QuestionSelectionMode selectionMode,
    required String difficulty,
    required bool allowRetakes,
  }) async {
    _requireAdmin();
    final now = DateTime.now().toUtc().toIso8601String();
    final test = TestModel(
      testId: 'T_${_uuid.v4().substring(0, 8)}',
      title: title.trim(),
      description: description.trim(),
      category: category.trim(),
      instructions: instructions.trim(),
      estimatedDurationMinutes: estimatedDurationMinutes,
      questionCount: questionCount,
      selectionMode: selectionMode,
      difficulty: difficulty,
      status: TestStatus.draft,
      allowRetakes: allowRetakes,
      version: 1,
      createdBy: _currentUser!.uid,
      createdAtUtc: now,
      updatedAtUtc: now,
    );
    await _testBankService.createTest(test);
    await loadDashboard();
    return test;
  }

  Future<void> updateTest(TestModel test) async {
    _requireAdmin();
    await _testBankService.updateTest(test, bumpVersion: test.isPublished);
    await loadDashboard();
  }

  Future<void> publishTest(String testId) async {
    _requireAdmin();
    final qs = await _testBankService.fetchQuestionsForTest(testId);
    final activeCount = qs.where((q) => q.isActive).length;
    if (activeCount == 0) {
      throw StateError('Cannot publish a test with 0 active questions.');
    }
    await _testBankService.setTestStatus(testId, TestStatus.published);
    await loadDashboard();
  }

  Future<void> unpublishTest(String testId) async {
    _requireAdmin();
    await _testBankService.setTestStatus(testId, TestStatus.draft);
    await loadDashboard();
  }

  Future<void> archiveTest(String testId) async {
    _requireAdmin();
    await _testBankService.setTestStatus(testId, TestStatus.archived);
    await loadDashboard();
  }

  Future<void> deleteTest(String testId) async {
    _requireAdmin();
    await _testBankService.deleteTest(testId);
    await loadDashboard();
  }

  Future<List<QuestionModel>> fetchQuestionsForTest(String testId) async {
    _requireAdmin();
    return _testBankService.fetchQuestionsForTest(testId);
  }

  Future<void> addQuestion(QuestionModel question) async {
    _requireAdmin();
    await _testBankService.addQuestion(question);
    await loadDashboard();
  }

  Future<void> updateQuestion(QuestionModel question) async {
    _requireAdmin();
    await _testBankService.updateQuestion(question);
    await loadDashboard();
  }

  Future<void> deleteOrDeactivateQuestion(
    String docId,
    String testId, {
    bool hardDelete = false,
  }) async {
    _requireAdmin();
    await _testBankService.deleteOrDeactivateQuestion(
      docId,
      testId,
      hardDelete: hardDelete,
    );
    await loadDashboard();
  }

  Future<void> moveQuestionToTest(
    QuestionModel question,
    String targetTestId,
  ) async {
    _requireAdmin();
    await _testBankService.moveQuestionToTest(question, targetTestId);
    await loadDashboard();
  }

  Future<ImportPreviewResult> previewImport({
    required Uint8List bytes,
    required String extension,
    required String targetTestId,
  }) async {
    _requireAdmin();
    final existing = await _testBankService.fetchQuestionsForTest(targetTestId);
    final existingIds = existing.map((q) => q.questionId).toSet();
    final result = _importService.parseAndValidate(
      bytes: bytes,
      extension: extension,
      targetTestId: targetTestId,
      existingQuestionIds: existingIds,
    );
    _importPreview = result;
    notifyListeners();
    return result;
  }

  Future<int> confirmImport(String targetTestId) async {
    _requireAdmin();
    final preview = _importPreview;
    if (preview == null || !preview.canImport) {
      throw StateError('No valid import preview available to confirm.');
    }
    await _testBankService.bulkImportQuestions(
      targetTestId,
      preview.validQuestions,
    );
    final count = preview.validQuestions.length;
    _importPreview = null;
    await loadDashboard();
    return count;
  }

  void clearImportPreview() {
    _importPreview = null;
    notifyListeners();
  }

  String getCsvTemplate() => _importService.generateCsvTemplate();

  Future<File> downloadCsvTemplate({Directory? targetDirectory}) async {
    _requireAdmin();
    final dir = targetDirectory ?? await getApplicationDocumentsDirectory();
    final file = File('${dir.path}${Platform.pathSeparator}question_bank_template.csv');
    return file.writeAsString(_importService.generateCsvTemplate());
  }
}
