import 'package:flutter/services.dart';
import '../core/constants/app_constants.dart';
import '../models/typing_event.dart';

/// Records timestamped text-editing and optional hardware key events
/// without storing typed text content.
class KeystrokeCaptureService {
  final int Function() _clockMs;
  final List<TypingEvent> _events = [];

  TextEditingValue _previousValue = TextEditingValue.empty;
  int? _questionDisplayMs;
  int? _inputFocusMs;
  int? _firstTypingMs;
  int? _lastEditMs;
  int? _submissionMs;
  bool _hardwareKeyObserved = false;

  KeystrokeCaptureService({int Function()? clockMs})
      : _clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  List<TypingEvent> get events => List.unmodifiable(_events);
  int? get questionDisplayMs => _questionDisplayMs;
  int? get inputFocusMs => _inputFocusMs;
  int? get firstTypingMs => _firstTypingMs;
  int? get lastEditMs => _lastEditMs;
  int? get submissionMs => _submissionMs;
  bool get hardwareKeyObserved => _hardwareKeyObserved;

  void startQuestion({TextEditingValue initialValue = TextEditingValue.empty}) {
    _events.clear();
    _previousValue = initialValue;
    _questionDisplayMs = _clockMs();
    _inputFocusMs = null;
    _firstTypingMs = null;
    _lastEditMs = null;
    _submissionMs = null;
    _hardwareKeyObserved = false;
  }

  void recordInputFocus() {
    _inputFocusMs ??= _clockMs();
  }

  void recordHardwareKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent) {
      _hardwareKeyObserved = true;
    }
  }

  /// Processes a TextEditingController value transition and logs behavioral deltas.
  void handleTextEditingValueChanged(TextEditingValue newValue) {
    if (newValue.text == _previousValue.text &&
        newValue.selection == _previousValue.selection) {
      return;
    }

    final nowMs = _clockMs();
    _inputFocusMs ??= nowMs;

    final oldText = _previousValue.text;
    final newText = newValue.text;

    // Cursor movement without text modification
    if (oldText == newText) {
      final oldOffset = _previousValue.selection.baseOffset;
      final newOffset = newValue.selection.baseOffset;
      if (oldOffset >= 0 && newOffset >= 0 && (newOffset - oldOffset).abs() > 1) {
        _events.add(TypingEvent(
          timestampMs: nowMs,
          type: TypingEventType.cursorJump,
          timingSource: TimingSource.textEditingValue,
          textLengthAfter: newText.length,
          cursorOffsetAfter: newOffset,
        ));
      }
      _previousValue = newValue;
      return;
    }

    // Compute longest common prefix & suffix to isolate inserted/deleted counts
    int prefix = 0;
    final minLen = oldText.length < newText.length ? oldText.length : newText.length;
    while (prefix < minLen && oldText.codeUnitAt(prefix) == newText.codeUnitAt(prefix)) {
      prefix++;
    }

    int suffix = 0;
    while (suffix < (minLen - prefix) &&
        oldText.codeUnitAt(oldText.length - 1 - suffix) ==
            newText.codeUnitAt(newText.length - 1 - suffix)) {
      suffix++;
    }

    final deleted = oldText.length - prefix - suffix;
    final inserted = newText.length - prefix - suffix;
    final isComposing = newValue.composing.isValid && !newValue.composing.isCollapsed;

    late final TypingEventType eventType;
    if (deleted > 0 && inserted > 0) {
      eventType = isComposing
          ? TypingEventType.compositionUpdate
          : TypingEventType.replacement;
    } else if (deleted >= AppConstants.bulkDeleteMinChars) {
      eventType = TypingEventType.bulkDeletion;
    } else if (deleted > 0) {
      eventType = TypingEventType.deletion;
    } else if (inserted >= AppConstants.pasteMinChars && !isComposing) {
      eventType = TypingEventType.pasteOrBulkInsert;
    } else {
      eventType = TypingEventType.insertion;
    }

    final intervalMs = _lastEditMs != null ? (nowMs - _lastEditMs!).clamp(0, 1 << 30) : null;
    _firstTypingMs ??= nowMs;
    _lastEditMs = nowMs;

    _events.add(TypingEvent(
      timestampMs: nowMs,
      type: eventType,
      timingSource: _hardwareKeyObserved
          ? TimingSource.hardwareKeyEvent
          : TimingSource.textEditingValue,
      charsInserted: inserted > 0 ? inserted : 0,
      charsDeleted: deleted > 0 ? deleted : 0,
      textLengthAfter: newText.length,
      cursorOffsetAfter: newValue.selection.baseOffset,
      intervalSincePreviousEditMs: intervalMs,
    ));

    _previousValue = newValue;
  }

  void recordSubmission(int finalLengthChars) {
    final nowMs = _clockMs();
    _submissionMs = nowMs;
    _events.add(TypingEvent(
      timestampMs: nowMs,
      type: TypingEventType.submission,
      timingSource: TimingSource.textEditingValue,
      textLengthAfter: finalLengthChars,
      cursorOffsetAfter: finalLengthChars,
    ));
  }
}
