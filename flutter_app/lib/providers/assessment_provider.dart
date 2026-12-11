import 'package:flutter/widgets.dart';
import '../core/constants/questions_data.dart';
import '../models/behavioral_features.dart';
import '../models/question_model.dart';
import '../models/session_model.dart';
import '../models/test_model.dart';
import '../services/feature_extraction_service.dart';
import '../services/keystroke_capture_service.dart';
import '../services/session_service.dart';
import '../services/storage_service.dart';
import '../services/test_bank_service.dart';

/// Coordinates user test library loading, dynamic assessment navigation,
/// keystroke capture, feature extraction, and storage.
class AssessmentProvider extends ChangeNotifier {
  final SessionService _sessionService;
  final FeatureExtractionService _featureExtractor;
  final BehavioralStorageService _storageService;
  final TestBankService _testBankService;

  List<QuestionModel> _questions = QuestionsData.defaultQuestions;
  List<TestModel> _publishedTests = [];
  TestModel? _selectedTest;
  AssessmentSession? _activeSession;
  bool _isPreviewMode = false;
  int _currentIndex = 0;

  /// Preserves user's in-progress answers in memory during the session only.
  final Map<int, String> _inMemoryAnswers = {};
  final Map<int, KeystrokeCaptureService> _capturesByQuestion = {};
  final List<BehavioralFeatures> _sessionRecords = [];

  List<Map<String, dynamic>> _pastSessions = [];
  List<BehavioralFeatures> _allStoredRecords = [];
  bool _hasConsent = false;
  String? _storageError;

  AssessmentProvider({
    SessionService? sessionService,
    FeatureExtractionService? featureExtractor,
    BehavioralStorageService? storageService,
    TestBankService? testBankService,
  })  : _sessionService = sessionService ?? SessionService(),
        _featureExtractor = featureExtractor ?? const FeatureExtractionService(),
        _storageService = storageService ?? LocalStorageService(),
        _testBankService = testBankService ?? InMemoryTestBankService();

  List<QuestionModel> get questions => _questions;
  List<TestModel> get publishedTests => List.unmodifiable(_publishedTests);
  TestModel? get selectedTest => _selectedTest;
  AssessmentSession? get activeSession => _activeSession;
  bool get isPreviewMode => _isPreviewMode;
  int get currentIndex => _currentIndex;
  QuestionModel get currentQuestion => _questions[_currentIndex];
  bool get isFirstQuestion => _currentIndex == 0;
  bool get isLastQuestion => _currentIndex == _questions.length - 1;
  List<BehavioralFeatures> get sessionRecords => List.unmodifiable(_sessionRecords);
  List<Map<String, dynamic>> get pastSessions => List.unmodifiable(_pastSessions);
  List<BehavioralFeatures> get allStoredRecords => List.unmodifiable(_allStoredRecords);
  bool get hasConsent => _hasConsent;
  String? get storageError => _storageError;

  Future<void> loadDashboardData() async {
    try {
      _storageError = null;
      _hasConsent = await _storageService.hasConsent();
      _pastSessions = await _storageService.loadSessions();
      _allStoredRecords = await _storageService.loadBehavioralRecords();
      _publishedTests = await _testBankService.fetchPublishedTests();
    } catch (e) {
      _storageError = e.toString();
    }
    notifyListeners();
  }

  Future<void> acceptConsent() async {
    await _storageService.setConsent(true);
    _hasConsent = true;
    notifyListeners();
  }

  bool hasCompletedTest(String testId) {
    return _pastSessions.any(
      (s) => s['test_id'] == testId && s['status'] == 'completed',
    );
  }

  /// Starts a dynamic assessment session for a published TestModel.
  Future<void> startTestSession({
    required TestModel test,
    required String anonymousParticipantId,
  }) async {
    final bank = await _testBankService.fetchQuestionsForTest(
      test.testId,
      activeOnly: true,
    );
    final selected = _sessionService.selectQuestionsForTest(
      test: test,
      bankQuestions: bank,
    );
    if (selected.isEmpty) {
      throw StateError('This test has no active questions configured.');
    }

    _selectedTest = test;
    _questions = selected;
    _isPreviewMode = false;
    _activeSession = _sessionService.createSession(
      anonymousParticipantId: anonymousParticipantId,
      test: test,
      questions: selected,
    );
    _currentIndex = 0;
    _inMemoryAnswers.clear();
    _capturesByQuestion.clear();
    _sessionRecords.clear();
    _initCaptureForQuestion(_currentIndex);
    notifyListeners();
  }

  /// Starts an Admin preview session (no database writes).
  Future<void> startPreviewSession({
    required TestModel test,
    required List<QuestionModel> bankQuestions,
  }) async {
    final selected = _sessionService.selectQuestionsForTest(
      test: test,
      bankQuestions: bankQuestions,
    );
    if (selected.isEmpty) {
      throw StateError('No active questions to preview.');
    }
    _selectedTest = test;
    _questions = selected;
    _isPreviewMode = true;
    _activeSession = _sessionService.createSession(
      anonymousParticipantId: 'ADMIN_PREVIEW',
      test: test,
      questions: selected,
    );
    _currentIndex = 0;
    _inMemoryAnswers.clear();
    _capturesByQuestion.clear();
    _sessionRecords.clear();
    _initCaptureForQuestion(_currentIndex);
    notifyListeners();
  }

  /// Legacy/default session starter preserved for backwards compatibility.
  void startNewSession(String anonymousParticipantId) {
    _selectedTest = null;
    _questions = QuestionsData.defaultQuestions;
    _isPreviewMode = false;
    _activeSession = _sessionService.createSession(
      anonymousParticipantId: anonymousParticipantId,
      questions: _questions,
    );
    _currentIndex = 0;
    _inMemoryAnswers.clear();
    _capturesByQuestion.clear();
    _sessionRecords.clear();
    _initCaptureForQuestion(_currentIndex);
    notifyListeners();
  }

  KeystrokeCaptureService get currentCapture {
    return _capturesByQuestion.putIfAbsent(_currentIndex, () {
      final c = KeystrokeCaptureService();
      c.startQuestion();
      return c;
    });
  }

  String getAnswerForCurrentQuestion() => _inMemoryAnswers[_currentIndex] ?? '';

  void saveDraftAnswer(int index, String text) {
    _inMemoryAnswers[index] = text;
  }

  void _initCaptureForQuestion(int index) {
    if (!_capturesByQuestion.containsKey(index)) {
      final cap = KeystrokeCaptureService();
      final existingText = _inMemoryAnswers[index] ?? '';
      cap.startQuestion(initialValue: TextEditingValue(text: existingText));
      _capturesByQuestion[index] = cap;
    }
  }

  void goToNextQuestion(String currentText) {
    _inMemoryAnswers[_currentIndex] = currentText;
    if (!isLastQuestion) {
      _currentIndex++;
      _initCaptureForQuestion(_currentIndex);
      notifyListeners();
    }
  }

  void goToPreviousQuestion(String currentText) {
    _inMemoryAnswers[_currentIndex] = currentText;
    if (!isFirstQuestion) {
      _currentIndex--;
      _initCaptureForQuestion(_currentIndex);
      notifyListeners();
    }
  }

  Future<BehavioralFeatures> submitCurrentQuestion({
    required String finalAnswerText,
    int? stressSelfReport,
    int? confidenceSelfReport,
  }) async {
    final trimmed = finalAnswerText.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Answer cannot be empty.');
    }
    final session = _activeSession;
    if (session == null) {
      throw StateError('No active assessment session.');
    }

    _inMemoryAnswers[_currentIndex] = finalAnswerText;
    final capture = currentCapture;
    capture.recordSubmission(finalAnswerText.length);

    final features = _featureExtractor.extract(
      capture: capture,
      question: currentQuestion,
      anonymousSessionId: session.anonymousSessionId,
      anonymousParticipantId: session.anonymousParticipantId,
      finalAnswerLengthChars: finalAnswerText.length,
      testId: session.testId,
      testVersion: session.testVersion,
      condition: session.condition,
      stressSelfReport: stressSelfReport,
      confidenceSelfReport: confidenceSelfReport,
    );

    _sessionRecords.add(features);
    session.completedQuestions = _sessionRecords.length;

    if (!_isPreviewMode) {
      await _storageService.saveBehavioralRecord(features);
      await _storageService.saveAnswerResponse(
        anonymousSessionId: session.anonymousSessionId,
        anonymousParticipantId: session.anonymousParticipantId,
        questionId: currentQuestion.questionId,
        questionCategory: currentQuestion.category,
        questionPrompt: currentQuestion.promptText,
        answerText: finalAnswerText,
        recordedAtUtc: features.recordedAtUtc,
      );

      if (isLastQuestion) {
        session.sessionEndTime = DateTime.now();
        session.status = 'completed';
      }
      await _storageService.saveSession(session);
      if (isLastQuestion) {
        await loadDashboardData();
      }
    }
    return features;
  }

  Future<String> exportCsv() async {
    final file = await _storageService.exportRecordsToCsv();
    return file.path;
  }

  Future<String> exportJson() async {
    final file = await _storageService.exportRecordsToJson();
    return file.path;
  }
}

