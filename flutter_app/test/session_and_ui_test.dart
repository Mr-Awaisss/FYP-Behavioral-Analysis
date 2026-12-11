import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:keystroke_behavioral_app/providers/assessment_provider.dart';
import 'package:keystroke_behavioral_app/providers/auth_provider.dart';
import 'package:keystroke_behavioral_app/screens/assessment/assessment_screen.dart';
import 'package:keystroke_behavioral_app/screens/authentication/login_screen.dart';

import 'package:keystroke_behavioral_app/services/authentication_service.dart';
import 'package:keystroke_behavioral_app/services/storage_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('LoginScreen validates empty fields', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => AuthProvider(authService: LocalAuthService()),
          ),
          ChangeNotifierProvider(
            create: (_) => AssessmentProvider(storageService: LocalStorageService()),
          ),
        ],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );

    await tester.tap(find.text('Sign In'));
    await tester.pump();

    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });

  testWidgets('AssessmentScreen navigates questions and blocks empty submission', (tester) async {
    final assessment = AssessmentProvider(storageService: LocalStorageService());
    assessment.startNewSession('P_ui_test');

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => AuthProvider(authService: LocalAuthService()),
          ),
          ChangeNotifierProvider.value(value: assessment),
        ],
        child: const MaterialApp(home: AssessmentScreen()),
      ),
    );

    expect(find.text('Question 1 of 8'), findsOneWidget);

    // Attempt empty submission
    await tester.tap(find.text('Submit'));
    await tester.pump();
    expect(find.text('Please write an answer before submitting.'), findsOneWidget);

    // Type an answer and navigate Next -> Previous, verifying draft is preserved
    await tester.enterText(find.byType(TextField), 'My morning starts at 7 AM.');
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pump();

    expect(find.text('Question 2 of 8'), findsOneWidget);
    await tester.tap(find.text('Previous'));
    await tester.pump();

    expect(find.text('Question 1 of 8'), findsOneWidget);
    expect(find.text('My morning starts at 7 AM.'), findsOneWidget);
  });

  testWidgets('AssessmentScreen submits directly without self-rating dialog and stores answer', (tester) async {
    final storage = LocalStorageService();
    final assessment = AssessmentProvider(storageService: storage);
    assessment.startNewSession('P_submit_test');

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => AuthProvider(authService: LocalAuthService()),
          ),
          ChangeNotifierProvider.value(value: assessment),
        ],
        child: const MaterialApp(home: AssessmentScreen()),
      ),
    );

    const answer = 'I wake up at 7 AM and drink coffee before classes.';
    await tester.enterText(find.byType(TextField), answer);
    await tester.pump();
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    // No self-report dialog should appear; should advance directly to Question 2
    expect(find.text('Optional Self-Report (Ground Truth)'), findsNothing);
    expect(find.text('Question 2 of 8'), findsOneWidget);

    final savedAnswers = await storage.loadAnswerResponses();
    expect(savedAnswers.length, 1);
    expect(savedAnswers.first['answer_text'], answer);
    expect(savedAnswers.first['question_id'], '1');
  });
}
