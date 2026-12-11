import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keystroke_behavioral_app/core/constants/app_constants.dart';
import 'package:keystroke_behavioral_app/models/behavioral_features.dart';
import 'package:keystroke_behavioral_app/models/question_model.dart';
import 'package:keystroke_behavioral_app/services/feature_extraction_service.dart';
import 'package:keystroke_behavioral_app/services/keystroke_capture_service.dart';
import 'package:keystroke_behavioral_app/services/storage_service.dart';

void main() {
  const sampleQuestion = QuestionModel(
    questionId: '7',
    category: 'academic',
    difficulty: 1,
    isBaseline: false,
    promptText: 'Explain your favorite subject.',
  );

  group('FeatureExtractionService', () {
    test('computes exact timing, IKI, pause, and editing ratios from controlled timestamps', () {
      int fakeNow = 0;
      final capture = KeystrokeCaptureService(clockMs: () => fakeNow);

      capture.startQuestion(); // display = 0ms
      fakeNow = 2000;
      capture.recordInputFocus(); // focus = 2000ms -> reading_time_s = 2.0

      // First char at 3000ms -> focus_to_first_char_s = 1.0, initiation = 3.0
      fakeNow = 3000;
      capture.handleTextEditingValueChanged(
        const TextEditingValue(text: 'h', selection: TextSelection.collapsed(offset: 1)),
      );
      // IKI = 200ms
      fakeNow = 3200;
      capture.handleTextEditingValueChanged(
        const TextEditingValue(text: 'he', selection: TextSelection.collapsed(offset: 2)),
      );
      // IKI = 1500ms (pause >= 1s)
      fakeNow = 4700;
      capture.handleTextEditingValueChanged(
        const TextEditingValue(text: 'hel', selection: TextSelection.collapsed(offset: 3)),
      );
      // IKI = 2500ms (pause >= 2s)
      fakeNow = 7200;
      capture.handleTextEditingValueChanged(
        const TextEditingValue(text: 'hell', selection: TextSelection.collapsed(offset: 4)),
      );
      // Backspace at 7400ms (IKI = 200ms) -> 'hel'
      fakeNow = 7400;
      capture.handleTextEditingValueChanged(
        const TextEditingValue(text: 'hel', selection: TextSelection.collapsed(offset: 3)),
      );
      // Type 'l', 'o' -> 'hello' (5 chars)
      fakeNow = 7600;
      capture.handleTextEditingValueChanged(
        const TextEditingValue(text: 'hell', selection: TextSelection.collapsed(offset: 4)),
      );
      fakeNow = 7800;
      capture.handleTextEditingValueChanged(
        const TextEditingValue(text: 'hello', selection: TextSelection.collapsed(offset: 5)),
      );

      // Submit after 1.2s pre-submit delay
      fakeNow = 9000;
      capture.recordSubmission(5);

      const extractor = FeatureExtractionService();
      final features = extractor.extract(
        capture: capture,
        question: sampleQuestion,
        anonymousSessionId: 'S_test01',
        anonymousParticipantId: 'P_test01',
        finalAnswerLengthChars: 5,
      );

      expect(features.answerLengthChars, 5);
      expect(features.readingTimeS, 2.0);
      expect(features.focusToFirstCharS, 1.0);
      expect(features.responseInitiationTimeS, 3.0);
      expect(features.pauseCount1s, 2);
      expect(features.pauseCount2s, 1);
      expect(features.totalPauseS, 4.0);
      expect(features.avgPauseDurationS, 2.0);
      expect(features.maxPauseS, 2.5);
      // Total inserted = 6 ('h','e','l','l','l','o'), deleted = 1 -> 1/6 = 0.167, rewrite = 6/5 = 1.2
      expect(features.backspaceRatio, 0.167);
      expect(features.rewriteRatio, 1.2);
      expect(features.preSubmitDelayS, 1.2);
      expect(features.pasteFlag, 0);

      // Verify ML schema compatibility (exact 20 keys, no answer text)
      final mlJson = features.toMlInputJson();
      expect(mlJson.keys.toList(), equals(AppConstants.mlRawInputFeatures));
    });

    test('handles zero-length / no-event edge cases and flags unavailable features', () {
      final capture = KeystrokeCaptureService(clockMs: () => 1000);
      capture.startQuestion();
      capture.recordSubmission(0);

      const extractor = FeatureExtractionService();
      final features = extractor.extract(
        capture: capture,
        question: sampleQuestion,
        anonymousSessionId: 'S_empty',
        anonymousParticipantId: 'P_empty',
        finalAnswerLengthChars: 0,
      );

      expect(features.answerLengthChars, 0);
      expect(features.typingSpeedWpm, 0.0);
      expect(features.unavailableFeatures, contains('mean_iki_ms'));
      expect(features.unavailableFeatures, contains('focus_to_first_char_s'));
    });

    test('CSV and JSON export exclude actual answer text', () {
      final capture = KeystrokeCaptureService(clockMs: () => 1000);
      capture.startQuestion();
      capture.handleTextEditingValueChanged(
        const TextEditingValue(text: 'secret answer text'),
      );
      capture.recordSubmission(18);

      const extractor = FeatureExtractionService();
      final record = extractor.extract(
        capture: capture,
        question: sampleQuestion,
        anonymousSessionId: 'S_priv',
        anonymousParticipantId: 'P_priv',
        finalAnswerLengthChars: 18,
      );

      final storage = StorageService();
      final csv = storage.buildCsvString([record]);
      final jsonStr = storage.buildJsonString([record]);

      expect(csv.contains('secret answer text'), isFalse);
      expect(jsonStr.contains('secret answer text'), isFalse);
      expect(csv.split('\n').first.split(','), equals(BehavioralFeatures.csvColumns));
    });
  });
}
