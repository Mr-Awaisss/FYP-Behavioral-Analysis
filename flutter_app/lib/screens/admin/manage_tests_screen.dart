import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../models/test_model.dart';
import '../../providers/admin_provider.dart';
import '../../providers/assessment_provider.dart';
import '../assessment/assessment_screen.dart';
import 'manage_questions_screen.dart';
import 'test_editor_screen.dart';

class ManageTestsScreen extends StatefulWidget {
  const ManageTestsScreen({super.key});

  @override
  State<ManageTestsScreen> createState() => _ManageTestsScreenState();
}

class _ManageTestsScreenState extends State<ManageTestsScreen> {
  TestStatus? _statusFilter;
  String _search = '';

  Future<void> _previewTest(TestModel test) async {
    final admin = context.read<AdminProvider>();
    final assessment = context.read<AssessmentProvider>();
    try {
      final questions = await admin.fetchQuestionsForTest(test.testId);
      await assessment.startPreviewSession(test: test, bankQuestions: questions);
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AssessmentScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot preview: $e')),
      );
    }
  }

  Future<void> _runStatusAction(Future<void> Function() action, String msg) async {
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final filtered = admin.tests.where((t) {
      if (_statusFilter != null && t.status != _statusFilter) return false;
      if (_search.isNotEmpty) {
        final q = _search.toLowerCase();
        return t.title.toLowerCase().contains(q) ||
            t.category.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Tests'),
        actions: [
          IconButton(
            tooltip: 'Create Test',
            icon: const Icon(Icons.add_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TestEditorScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search tests by title or category...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _statusFilter == null,
                  onSelected: (_) => setState(() => _statusFilter = null),
                ),
                const SizedBox(width: 8),
                ...TestStatus.values.map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(s.name.toUpperCase()),
                      selected: _statusFilter == s,
                      onSelected: (_) => setState(() => _statusFilter = s),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('No tests match the current filter.'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    itemBuilder: (context, idx) {
                      final t = filtered[idx];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      t.title,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: (t.isPublished
                                              ? AppTheme.emeraldSuccess
                                              : (t.isDraft
                                                  ? AppTheme.warmAmber
                                                  : AppTheme.slateMuted))
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '${t.status.name.toUpperCase()} · v${t.version}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: t.isPublished
                                            ? AppTheme.emeraldSuccess
                                            : (t.isDraft
                                                ? AppTheme.warmAmber
                                                : AppTheme.slateMuted),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text('${t.category} · ${t.questionCount} questions · ${t.estimatedDurationMinutes} min · ${t.selectionMode.name}'),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => TestEditorScreen(existingTest: t),
                                      ),
                                    ),
                                    icon: const Icon(Icons.edit_outlined, size: 16),
                                    label: const Text('Edit'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => ManageQuestionsScreen(initialTestId: t.testId),
                                      ),
                                    ),
                                    icon: const Icon(Icons.help_outline, size: 16),
                                    label: const Text('Questions'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => _previewTest(t),
                                    icon: const Icon(Icons.visibility_outlined, size: 16),
                                    label: const Text('Preview'),
                                  ),
                                  if (!t.isPublished)
                                    FilledButton.icon(
                                      onPressed: () => _runStatusAction(
                                        () => admin.publishTest(t.testId),
                                        'Published "${t.title}".',
                                      ),
                                      icon: const Icon(Icons.publish_rounded, size: 16),
                                      label: const Text('Publish'),
                                    ),
                                  if (t.isPublished)
                                    OutlinedButton.icon(
                                      onPressed: () => _runStatusAction(
                                        () => admin.unpublishTest(t.testId),
                                        'Unpublished "${t.title}".',
                                      ),
                                      icon: const Icon(Icons.unpublished_outlined, size: 16),
                                      label: const Text('Unpublish'),
                                    ),
                                  if (!t.isArchived)
                                    TextButton.icon(
                                      onPressed: () => _runStatusAction(
                                        () => admin.archiveTest(t.testId),
                                        'Archived "${t.title}".',
                                      ),
                                      icon: const Icon(Icons.archive_outlined, size: 16),
                                      label: const Text('Archive'),
                                    ),
                                  if (t.isDraft)
                                    TextButton.icon(
                                      onPressed: () => _runStatusAction(
                                        () => admin.deleteTest(t.testId),
                                        'Deleted draft "${t.title}".',
                                      ),
                                      icon: const Icon(Icons.delete_outline, size: 16),
                                      label: const Text('Delete'),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
