import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_provider.dart';
import '../../services/question_import_service.dart';

class QuestionUploadScreen extends StatefulWidget {
  const QuestionUploadScreen({super.key});

  @override
  State<QuestionUploadScreen> createState() => _QuestionUploadScreenState();
}

class _QuestionUploadScreenState extends State<QuestionUploadScreen> {
  String? _selectedTestId;
  String? _pickedFileName;
  bool _isImporting = false;

  @override
  void initState() {
    super.initState();
    final admin = context.read<AdminProvider>();
    if (admin.tests.isNotEmpty) {
      _selectedTestId = admin.tests.first.testId;
    }
  }

  Future<void> _downloadTemplate() async {
    final admin = context.read<AdminProvider>();
    final file = await admin.downloadCsvTemplate();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('CSV template saved to: ${file.path}')),
    );
  }

  Future<void> _pickAndValidateFile() async {
    if (_selectedTestId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please create and select a test first.')),
      );
      return;
    }
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'xlsx', 'json'],
    );
    if (picked.isEmpty) return;

    final file = picked.first;
    final bytes = await file.readAsBytes();
    final ext = file.extension ?? '';

    setState(() => _pickedFileName = file.name);
    if (!mounted) return;
    await context.read<AdminProvider>().previewImport(
          bytes: bytes,
          extension: ext,
          targetTestId: _selectedTestId!,
        );
  }

  Future<void> _confirmImport() async {
    if (_selectedTestId == null) return;
    setState(() => _isImporting = true);
    try {
      final count =
          await context.read<AdminProvider>().confirmImport(_selectedTestId!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Successfully imported $count questions.')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Import failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final preview = admin.importPreview;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Upload Question Bank')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '1. Select Target Test',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    if (admin.tests.isEmpty)
                      const Text('No tests found. Create a test first.')
                    else
                      DropdownButtonFormField<String>(
                        initialValue: _selectedTestId,
                        decoration: const InputDecoration(labelText: 'Target Test'),
                        items: admin.tests
                            .map(
                              (t) => DropdownMenuItem(
                                value: t.testId,
                                child: Text('${t.title} (${t.status.name})'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          setState(() => _selectedTestId = v);
                          admin.clearImportPreview();
                        },
                      ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _downloadTemplate,
                          icon: const Icon(Icons.download_rounded),
                          label: const Text('Download CSV Template'),
                        ),
                        FilledButton.icon(
                          onPressed: _pickAndValidateFile,
                          icon: const Icon(Icons.upload_file_rounded),
                          label: const Text('Choose CSV / XLSX / JSON'),
                        ),
                      ],
                    ),
                    if (_pickedFileName != null) ...[
                      const SizedBox(height: 10),
                      Text('Selected file: $_pickedFileName'),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Required columns: ${QuestionImportService.requiredColumns.join(', ')}\n'
                  'Optional columns: question_type, order, estimated_time, is_active',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
            if (preview != null) ...[
              const SizedBox(height: 16),
              Card(
                color: preview.canImport
                    ? colors.primaryContainer.withValues(alpha: 0.35)
                    : colors.errorContainer.withValues(alpha: 0.45),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Import Validation Preview',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text('Total rows: ${preview.totalRows}'),
                      Text('Valid questions: ${preview.validQuestions.length}'),
                      Text('Invalid rows: ${preview.invalidRows.length}'),
                      Text('Duplicate IDs: ${preview.duplicateCount}'),
                      if (preview.fileLevelErrors.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        ...preview.fileLevelErrors.map(
                          (e) => Text('• $e', style: TextStyle(color: colors.error)),
                        ),
                      ],
                      if (preview.invalidRows.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        const Text(
                          'Validation Errors (fix & re-upload):',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        ...preview.invalidRows.take(15).map(
                              (err) => Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Row ${err.rowNumber} (${err.rawPreview}): ${err.errors.join('; ')}',
                                  style: TextStyle(color: colors.error, fontSize: 12),
                                ),
                              ),
                            ),
                      ],
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed:
                            (preview.canImport && !_isImporting) ? _confirmImport : null,
                        icon: const Icon(Icons.check_circle_outline),
                        label: Text(
                          _isImporting
                              ? 'Importing...'
                              : 'Confirm Import (${preview.validQuestions.length} Questions)',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
