import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keystroke_behavioral_app/models/typing_event.dart';
import 'package:keystroke_behavioral_app/services/keystroke_capture_service.dart';

void main() {
  group('KeystrokeCaptureService', () {
    test('detects insertions, backspaces, bulk deletes, paste, cursor jumps, and composition', () {
      int fakeNow = 1000;
      final capture = KeystrokeCaptureService(clockMs: () => fakeNow);

      capture.startQuestion(); // display at 1000
      fakeNow = 3000;
      capture.recordInputFocus(); // focus at 3000 (reading = 2.0s)

      // Normal typing: 'a', 'ab', 'abc'
      fakeNow = 4000;
      capture.handleTextEditingValueChanged(
        const TextEditingValue(text: 'a', selection: TextSelection.collapsed(offset: 1)),
      );
      fakeNow = 4200;
      capture.handleTextEditingValueChanged(
        const TextEditingValue(text: 'ab', selection: TextSelection.collapsed(offset: 2)),
      );
      fakeNow = 4400;
      capture.handleTextEditingValueChanged(
        const TextEditingValue(text: 'abc', selection: TextSelection.collapsed(offset: 3)),
      );

      // Single backspace -> 'ab'
      fakeNow = 4700;
      capture.handleTextEditingValueChanged(
        const TextEditingValue(text: 'ab', selection: TextSelection.collapsed(offset: 2)),
      );

      // Paste / bulk insert -> 'abhello world'
      fakeNow = 6200; // 1500ms pause
      capture.handleTextEditingValueChanged(
        const TextEditingValue(
          text: 'abhello world',
          selection: TextSelection.collapsed(offset: 13),
        ),
      );

      // Cursor jump to offset 2 without text change
      fakeNow = 6500;
      capture.handleTextEditingValueChanged(
        const TextEditingValue(
          text: 'abhello world',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );

      // Bulk delete 5 chars ('hello') -> 'ab world'
      fakeNow = 7000;
      capture.handleTextEditingValueChanged(
        const TextEditingValue(
          text: 'ab world',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );

      // Autocorrect / composition replacement
      fakeNow = 7300;
      capture.handleTextEditingValueChanged(
        const TextEditingValue(
          text: 'ab wired',
          selection: TextSelection.collapsed(offset: 8),
          composing: TextRange(start: 3, end: 8),
        ),
      );

      fakeNow = 8000;
      capture.recordSubmission(8);

      final types = capture.events.map((e) => e.type).toList();
      expect(types, contains(TypingEventType.insertion));
      expect(types, contains(TypingEventType.deletion));
      expect(types, contains(TypingEventType.pasteOrBulkInsert));
      expect(types, contains(TypingEventType.cursorJump));
      expect(types, contains(TypingEventType.bulkDeletion));
      expect(types, contains(TypingEventType.compositionUpdate));
      expect(types.last, TypingEventType.submission);
    });
  });
}
