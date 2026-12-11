import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/test_model.dart';
import '../../providers/admin_provider.dart';
import '../../widgets/reusable_buttons.dart';

class TestEditorScreen extends StatefulWidget {
  final TestModel? existingTest;

  const TestEditorScreen({super.key, this.existingTest});

  @override
  State<TestEditorScreen> createState() => _TestEditorScreenState();
}

class _TestEditorScreenState extends State<TestEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descController;
  late TextEditingController _categoryController;
  late TextEditingController _instructionsController;
  late TextEditingController _durationController;
  late TextEditingController _countController;

  late QuestionSelectionMode _selectionMode;
  late String _difficulty;
  late bool _allowRetakes;
  bool _isSaving = false;

  static const _suggestedCategories = [
    'Confidence Assessment',
    'Stress Assessment',
    'Personal Reflection',
    'Decision-Making',
    'Situational Judgment',
    'Communication Confidence',
    'Custom',
  ];

  @override
  void initState() {
    super.initState();
    final t = widget.existingTest;
    _titleController = TextEditingController(text: t?.title ?? '');
    _descController = TextEditingController(text: t?.description ?? '');
    _categoryController =
        TextEditingController(text: t?.category ?? 'Confidence Assessment');
    _instructionsController = TextEditingController(
      text: t?.instructions ??
          'Read each prompt carefully and type your response naturally.',
    );
    _durationController =
        TextEditingController(text: '${t?.estimatedDurationMinutes ?? 10}');
    _countController = TextEditingController(text: '${t?.questionCount ?? 5}');
    _selectionMode = t?.selectionMode ?? QuestionSelectionMode.fixed;
    _difficulty = t?.difficulty ?? 'Mixed';
    _allowRetakes = t?.allowRetakes ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _categoryController.dispose();
    _instructionsController.dispose();
    _durationController.dispose();
    _countController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final admin = context.read<AdminProvider>();
      final duration = int.parse(_durationController.text.trim());
      final count = int.parse(_countController.text.trim());

      if (widget.existingTest == null) {
        await admin.createTest(
          title: _titleController.text,
          description: _descController.text,
          category: _categoryController.text,
          instructions: _instructionsController.text,
          estimatedDurationMinutes: duration,
          questionCount: count,
          selectionMode: _selectionMode,
          difficulty: _difficulty,
          allowRetakes: _allowRetakes,
        );
      } else {
        final updated = widget.existingTest!.copyWith(
          title: _titleController.text.trim(),
          description: _descController.text.trim(),
          category: _categoryController.text.trim(),
          instructions: _instructionsController.text.trim(),
          estimatedDurationMinutes: duration,
          questionCount: count,
          selectionMode: _selectionMode,
          difficulty: _difficulty,
          allowRetakes: _allowRetakes,
        );
        await admin.updateTest(updated);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.existingTest == null
                ? 'Test created as Draft.'
                : 'Test updated successfully.',
          ),
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving test: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingTest != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Test' : 'Create New Test')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Test Title'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Title is required' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _categoryController,
                decoration: const InputDecoration(
                  labelText: 'Test Category (or type custom)',
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Category is required'
                    : null,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _suggestedCategories
                    .map(
                      (c) => ActionChip(
                        label: Text(c, style: const TextStyle(fontSize: 12)),
                        onPressed: () => _categoryController.text = c,
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descController,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Description'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Description is required'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _instructionsController,
                minLines: 2,
                maxLines: 4,
                decoration:
                    const InputDecoration(labelText: 'Participant Instructions'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Instructions are required'
                    : null,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _durationController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Est. Duration (min)',
                      ),
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        return (n == null || n <= 0) ? 'Invalid' : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _countController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Questions to Serve',
                      ),
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        return (n == null || n <= 0) ? 'Invalid' : null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<QuestionSelectionMode>(
                initialValue: _selectionMode,
                decoration: const InputDecoration(labelText: 'Question Selection Mode'),
                items: const [
                  DropdownMenuItem(
                    value: QuestionSelectionMode.fixed,
                    child: Text('Fixed Order'),
                  ),
                  DropdownMenuItem(
                    value: QuestionSelectionMode.random,
                    child: Text('Random Sampling'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _selectionMode = v);
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _difficulty,
                decoration: const InputDecoration(labelText: 'Difficulty Level'),
                items: const [
                  DropdownMenuItem(value: 'Easy', child: Text('Easy')),
                  DropdownMenuItem(value: 'Medium', child: Text('Medium')),
                  DropdownMenuItem(value: 'Hard', child: Text('Hard')),
                  DropdownMenuItem(value: 'Mixed', child: Text('Mixed')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _difficulty = v);
                },
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _allowRetakes,
                onChanged: (v) => setState(() => _allowRetakes = v),
                title: const Text('Allow multiple attempts (retakes)'),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: isEdit ? 'Save Changes' : 'Create Draft Test',
                icon: Icons.save_rounded,
                isLoading: _isSaving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
