/// Type of observed typing or text-editing interaction event.
enum TypingEventType {
  insertion,
  deletion,
  bulkDeletion,
  replacement,
  pasteOrBulkInsert,
  cursorJump,
  compositionUpdate,
  submission,
}

/// Distinguishes mobile soft-keyboard TextEditingValue observations from
/// physical hardware keyboard key-down/key-up events.
enum TimingSource {
  textEditingValue,
  hardwareKeyEvent,
}

/// Privacy-preserving timestamped behavioral event (stores counts/offsets, never text).
class TypingEvent {
  final int timestampMs;
  final TypingEventType type;
  final TimingSource timingSource;
  final int charsInserted;
  final int charsDeleted;
  final int textLengthAfter;
  final int cursorOffsetAfter;
  final int? intervalSincePreviousEditMs;

  const TypingEvent({
    required this.timestampMs,
    required this.type,
    required this.timingSource,
    this.charsInserted = 0,
    this.charsDeleted = 0,
    required this.textLengthAfter,
    required this.cursorOffsetAfter,
    this.intervalSincePreviousEditMs,
  });

  bool get isEditEvent =>
      type == TypingEventType.insertion ||
      type == TypingEventType.deletion ||
      type == TypingEventType.bulkDeletion ||
      type == TypingEventType.replacement ||
      type == TypingEventType.pasteOrBulkInsert;

  Map<String, dynamic> toJson() => {
        'timestamp_ms': timestampMs,
        'type': type.name,
        'timing_source': timingSource.name,
        'chars_inserted': charsInserted,
        'chars_deleted': charsDeleted,
        'text_length_after': textLengthAfter,
        'cursor_offset_after': cursorOffsetAfter,
        'interval_ms': intervalSincePreviousEditMs,
      };
}
