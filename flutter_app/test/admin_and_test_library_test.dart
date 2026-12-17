import 'dart:convert';
import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:keystroke_behavioral_app/core/constants/app_constants.dart';
import 'package:keystroke_behavioral_app/models/question_model.dart';
import 'package:keystroke_behavioral_app/models/test_model.dart';
import 'package:keystroke_behavioral_app/providers/admin_provider.dart';
import 'package:keystroke_behavioral_app/providers/assessment_provider.dart';
import 'package:keystroke_behavioral_app/providers/auth_provider.dart';
import 'package:keystroke_behavioral_app/screens/admin/admin_dashboard_screen.dart';
import 'package:keystroke_behavioral_app/screens/dashboard/dashboard_screen.dart';
import 'package:keystroke_behavioral_app/services/authentication_service.dart';
import 'package:keystroke_behavioral_app/services/question_import_service.dart';
import 'package:keystroke_behavioral_app/services/storage_service.dart';
import 'package:keystroke_behavioral_app/services/test_bank_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const adminUser = AuthUser(
    uid: 'admin_1',
    email: 'admin@cuilahore.edu.pk',
    displayName: 'Admin',
    anonymousParticipantId: 'P_admin',
    role: UserRole.admin,
  );

  const normalUser = AuthUser(
    uid: 'user_1',
    email: 'student@cuilahore.edu.pk',
    displayName: 'Student',
    anonymousParticipantId: 'P_student',
    role: UserRole.user,
  );

  group('QuestionImportService (CSV, XLSX, JSON)', () {
    final importer = QuestionImportService();

    test('validates valid CSV with alphanumeric IDs like IQ001 and detects duplicates', () {
      const validCsv = 'question_id,question_text,test_category,difficulty,order,estimated_time,is_active\n'
          'IQ001,"What number comes next in 2, 4, 8, 16, __?",iq,Easy,1,60,true\n'
          'IQ002,"Which number is the odd one out: 3, 5, 7, 9, 11?",iq,Medium,2,45,true';
      final validRes = importer.parseAndValidate(
        bytes: Uint8List.fromList(utf8.encode(validCsv)),
        extension: 'csv',
        targetTestId: 'T_1',
      );
      expect(validRes.canImport, isTrue);
      expect(validRes.validQuestions.length, 2);
      expect(validRes.validQuestions.first.questionId, 'IQ001');
      expect(validRes.invalidRows, isEmpty);

      // Duplicate ID + empty text + bad difficulty
      const badCsv = 'question_id,question_text,test_category,difficulty\n'
          'IQ001,"",confidence,InvalidLevel\n'
          'IQ001,"Duplicate ID",confidence,Easy';
      final badRes = importer.parseAndValidate(
        bytes: Uint8List.fromList(utf8.encode(badCsv)),
        extension: 'csv',
        targetTestId: 'T_1',
      );
      expect(badRes.canImport, isFalse);
      expect(badRes.invalidRows.length, 2);
      expect(badRes.duplicateCount, 1);
    });

    test('validates XLSX workbook bytes', () {
      final excel = Excel.createExcel();
      final sheet = excel[excel.getDefaultSheet()!];
      sheet.appendRow([
        TextCellValue('question_id'),
        TextCellValue('question_text'),
        TextCellValue('test_category'),
        TextCellValue('difficulty'),
      ]);
      sheet.appendRow([
        IntCellValue(301),
        TextCellValue('Explain your decision-making process.'),
        TextCellValue('decision'),
        TextCellValue('Hard'),
      ]);
      final bytes = Uint8List.fromList(excel.encode()!);

      final res = importer.parseAndValidate(
        bytes: bytes,
        extension: 'xlsx',
        targetTestId: 'T_xlsx',
      );
      expect(res.canImport, isTrue);
      expect(res.validQuestions.length, 1);
      expect(res.validQuestions.first.difficulty, 3);
    });

    test('validates JSON array and rejects existing duplicate IDs', () {
      final jsonStr = jsonEncode([
        {
          'question_id': 401,
          'question_text': 'What motivates you?',
          'test_category': 'personal',
          'difficulty': 'Easy',
        },
      ]);
      final res = importer.parseAndValidate(
        bytes: Uint8List.fromList(utf8.encode(jsonStr)),
        extension: 'json',
        targetTestId: 'T_json',
        existingQuestionIds: {'401'},
      );
      expect(res.canImport, isFalse);
      expect(res.duplicateCount, 1);
    });
  });

  group('AdminProvider Role Security, Versioning & Lifecycle', () {
    test('normal user is blocked from admin operations', () async {
      final bank = InMemoryTestBankService();
      final admin = AdminProvider(testBankService: bank);
      admin.syncUser(normalUser);

      expect(
        () => admin.createTest(
          title: 'Unauthorized',
          description: 'Desc',
          category: 'Confidence',
          instructions: 'Inst',
          estimatedDurationMinutes: 5,
          questionCount: 1,
          selectionMode: QuestionSelectionMode.fixed,
          difficulty: 'Easy',
          allowRetakes: true,
        ),
        throwsStateError,
      );
      expect(() => admin.publishTest('T_any'), throwsStateError);
    });

    test('admin creates, imports, publishes, bumps version on edit, and archives test', () async {
      final bank = InMemoryTestBankService();
      final admin = AdminProvider(testBankService: bank);
      admin.syncUser(adminUser);

      final test = await admin.createTest(
        title: 'Confidence Probe',
        description: 'Measures typing under cognitive load',
        category: 'Confidence Assessment',
        instructions: 'Answer honestly.',
        estimatedDurationMinutes: 5,
        questionCount: 2,
        selectionMode: QuestionSelectionMode.fixed,
        difficulty: 'Medium',
        allowRetakes: true,
      );
      expect(test.status, TestStatus.draft);
      expect(test.version, 1);

      // Cannot publish with 0 questions
      await expectLater(admin.publishTest(test.testId), throwsStateError);

      // Import CSV questions & publish
      const csv = 'question_id,question_text,test_category,difficulty\n'
          '10,"First prompt",confidence,Easy\n'
          '11,"Second prompt",confidence,Hard';
      await admin.previewImport(
        bytes: Uint8List.fromList(utf8.encode(csv)),
        extension: 'csv',
        targetTestId: test.testId,
      );
      final imported = await admin.confirmImport(test.testId);
      expect(imported, 2);

      await admin.publishTest(test.testId);
      var current = admin.tests.firstWhere((t) => t.testId == test.testId);
      expect(current.isPublished, isTrue);
      expect(current.version, 1);

      // Editing a published test increments version
      await admin.updateTest(current.copyWith(title: 'Confidence Probe v2'));
      current = admin.tests.firstWhere((t) => t.testId == test.testId);
      expect(current.version, 2);

      // Archiving hides from published list
      await admin.archiveTest(test.testId);
      final published = await bank.fetchPublishedTests();
      expect(published, isEmpty);
    });
  });

  group('User Test Library & End-to-End Integration', () {
    test('user completes dynamic test and historical session preserves testVersion', () async {
      final bank = InMemoryTestBankService();
      final storage = LocalStorageService();
      final admin = AdminProvider(testBankService: bank);
      admin.syncUser(adminUser);

      final created = await admin.createTest(
        title: 'Confidence Check',
        description: 'Dynamic test',
        category: 'Confidence',
        instructions: 'Write naturally.',
        estimatedDurationMinutes: 5,
        questionCount: 1,
        selectionMode: QuestionSelectionMode.fixed,
        difficulty: 'Easy',
        allowRetakes: true,
      );
      await admin.addQuestion(const QuestionModel(
        testId: 'placeholder', // overwritten below
        questionId: '55',
        category: 'confidence',
        difficulty: 1,
        isBaseline: false,
        promptText: 'Describe a skill you are confident in.',
      ).copyWith(testId: created.testId));
      await admin.publishTest(created.testId);

      final assessment = AssessmentProvider(
        storageService: storage,
        testBankService: bank,
      );
      await assessment.loadDashboardData();
      expect(assessment.publishedTests.length, 1);

      await assessment.startTestSession(
        test: assessment.publishedTests.first,
        anonymousParticipantId: normalUser.anonymousParticipantId,
      );
      expect(assessment.activeSession?.testId, created.testId);
      expect(assessment.activeSession?.testVersion, 1);
      expect(assessment.activeSession?.selectedQuestionIds, ['55']);

      assessment.currentCapture.handleTextEditingValueChanged(
        const TextEditingValue(text: 'I am confident in Flutter.'),
      );
      final features = await assessment.submitCurrentQuestion(
        finalAnswerText: 'I am confident in Flutter.',
      );

      expect(features.testId, created.testId);
      expect(features.testVersion, 1);
      expect(features.questionId, '55');
      expect(features.toMlInputJson().keys.toList(), equals(AppConstants.mlRawInputFeatures));

      // Admin later edits test (version -> 2); historical session stays at v1
      final updatedTest = admin.tests.first.copyWith(title: 'Confidence Check Revised');
      await admin.updateTest(updatedTest);
      final sessions = await storage.loadSessions();
      expect(sessions.first['test_version'], 1);
    });

    testWidgets('Dashboard shows only published tests and AdminDashboard blocks normal user', (tester) async {
      final bank = InMemoryTestBankService();
      await bank.createTest(const TestModel(
        testId: 'T_pub',
        title: 'Published Confidence Test',
        description: 'Visible to users',
        category: 'Confidence',
        instructions: 'Go',
        estimatedDurationMinutes: 5,
        questionCount: 3,
        status: TestStatus.published,
        createdBy: 'admin_1',
        createdAtUtc: '2026-12-10T00:00:00Z',
        updatedAtUtc: '2026-12-10T00:00:00Z',
      ));
      await bank.createTest(const TestModel(
        testId: 'T_draft',
        title: 'Secret Draft Test',
        description: 'Hidden from users',
        category: 'Confidence',
        instructions: 'Go',
        estimatedDurationMinutes: 5,
        questionCount: 3,
        status: TestStatus.draft,
        createdBy: 'admin_1',
        createdAtUtc: '2026-12-10T00:00:00Z',
        updatedAtUtc: '2026-12-10T00:00:00Z',
      ));

      final assessment = AssessmentProvider(
        storageService: LocalStorageService(),
        testBankService: bank,
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => AuthProvider(authService: LocalAuthService()),
            ),
            ChangeNotifierProvider(create: (_) => AdminProvider(testBankService: bank)),
            ChangeNotifierProvider.value(value: assessment),
          ],
          child: const MaterialApp(home: DashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Published Confidence Test'), findsOneWidget);
      expect(find.text('Secret Draft Test'), findsNothing);

      // Verify AdminDashboardScreen denies access to non-admin
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => AuthProvider(authService: LocalAuthService()),
            ),
            ChangeNotifierProvider(create: (_) => AdminProvider(testBankService: bank)),
            ChangeNotifierProvider.value(value: assessment),
          ],
          child: const MaterialApp(home: AdminDashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Access Denied'), findsOneWidget);
    });
  });
}
