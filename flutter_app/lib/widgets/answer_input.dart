import 'package:flutter/material.dart';
import '../services/keystroke_capture_service.dart';

/// Distraction-free multiline answer input that records behavioral timing
/// via TextEditingController & FocusNode without rebuilding the parent screen
/// on every keystroke.
class AnswerInput extends StatefulWidget {
  final TextEditingController controller;
  final KeystrokeCaptureService captureService;

  const AnswerInput({
    super.key,
    required this.controller,
    required this.captureService,
  });

  @override
  State<AnswerInput> createState() => _AnswerInputState();
}

class _AnswerInputState extends State<AnswerInput> {
  final FocusNode _fieldFocusNode = FocusNode();
  final FocusNode _keyboardListenerNode = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
    _fieldFocusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(covariant AnswerInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }
  }

  void _onControllerChanged() {
    widget.captureService.handleTextEditingValueChanged(widget.controller.value);
  }

  void _onFocusChanged() {
    if (_fieldFocusNode.hasFocus) {
      widget.captureService.recordInputFocus();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _fieldFocusNode.removeListener(_onFocusChanged);
    _fieldFocusNode.dispose();
    _keyboardListenerNode.dispose();
    super.dispose();
  }

  int _wordCount(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 0;
    return trimmed.split(RegExp(r'\s+')).length;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KeyboardListener(
          focusNode: _keyboardListenerNode,
          onKeyEvent: widget.captureService.recordHardwareKeyEvent,
          child: TextField(
            controller: widget.controller,
            focusNode: _fieldFocusNode,
            minLines: 6,
            maxLines: 12,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Write your response naturally here...',
              alignLabelWithHint: true,
              contentPadding: EdgeInsets.all(16),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: widget.controller,
          builder: (context, value, _) {
            final chars = value.text.length;
            final words = _wordCount(value.text);
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$chars characters · $words words',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
                Text(
                  'Timing captured anonymously',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
