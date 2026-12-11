import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/question_model.dart';
import '../../providers/admin_provider.dart';

class ManageQuestionsScreen extends StatefulWidget {
  final String? initialTestId;

  const ManageQuestionsScreen({super.key, this.initialTestId});

  @override
  State<ManageQuestionsScreen> createState() => _ManageQuestionsScreenState();
}

class _ManageQuestionsScreenState extends State<ManageQuestionsScreen> {
  static const int _pageSize = 20;
  String? _testFilter;
  int? _difficultyFilter;
  String _search = '';
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _testFilter = widget.initialTestId;
  }

  Future<void> _openQuestionDialog({QuestionModel? existing}) async {
    final admin = context.read<AdminProvider>();
    if (admin.tests.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a test first before adding questions.')),
      );
      return;
    }

    String targetTestId = existing?.testId ?? _testFilter ?? admin.tests.first.testId;
    final idCtrl = TextEditingController(
      text: existing != null ? existing.questionId : 'Q${admin.allQuestions.length + 100}',
    );
    final textCtrl = TextEditingController(text: existing?.promptText ?? '');
    final catCtrl = TextEditingController(text: existing?.category ?? 'academic');
    final typeCtrl = TextEditingController(text: existing?.questionType ?? 'open_ended');
    final orderCtrl = TextEditingController(text: '${existing?.displayOrder ?? 1}');
    int difficulty = existing?.difficulty ?? 1;
    bool isActive = existing?.isActive ?? true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Question' : 'Edit Question #${existing.questionId}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (existing == null) ...[
                  DropdownButtonFormField<String>(
                    initialValue: targetTestId,
                    decoration: const InputDecoration(labelText: 'Test'),
                    items: admin.tests
                        .map((t) => DropdownMenuItem(value: t.testId, child: Text(t.title)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => targetTestId = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: idCtrl,
                    decoration: const InputDecoration(labelText: 'Question ID (e.g. IQ001 or 101)'),
                  ),
                  const SizedBox(height: 8),
                ],
                TextField(
                  controller: textCtrl,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Question Text'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: catCtrl,
                  decoration: const InputDecoration(labelText: 'Category'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: typeCtrl,
                  decoration: const InputDecoration(labelText: 'Question Type'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: orderCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Display Order'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: difficulty,
                  decoration: const InputDecoration(labelText: 'Difficulty'),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('Easy')),
                    DropdownMenuItem(value: 2, child: Text('Medium')),
                    DropdownMenuItem(value: 3, child: Text('Hard')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => difficulty = v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: isActive,
                  onChanged: (v) => setDialogState(() => isActive = v),
                  title: const Text('Active'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final qId = idCtrl.text.trim();
                final order = int.tryParse(orderCtrl.text.trim()) ?? 1;
                if (qId.isEmpty || textCtrl.text.trim().isEmpty || catCtrl.text.trim().isEmpty) {
                  return;
                }
                final q = QuestionModel(
                  docId: existing?.docId ?? '${targetTestId}_q${QuestionModel.sanitizeId(qId)}',
                  testId: targetTestId,
                  questionId: qId,
                  category: catCtrl.text.trim().toLowerCase(),
                  difficulty: difficulty,
                  isBaseline: catCtrl.text.trim().toLowerCase() == 'baseline',
                  promptText: textCtrl.text.trim(),
                  questionType: typeCtrl.text.trim(),
                  displayOrder: order,
                  isActive: isActive,
                );
                if (existing == null) {
                  await admin.addQuestion(q);
                } else {
                  await admin.updateQuestion(q);
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final filtered = admin.allQuestions.where((q) {
      if (_testFilter != null && q.testId != _testFilter) return false;
      if (_difficultyFilter != null && q.difficulty != _difficultyFilter) return false;
      if (_search.isNotEmpty) {
        final s = _search.toLowerCase();
        return q.promptText.toLowerCase().contains(s) ||
            q.category.toLowerCase().contains(s) ||
            q.questionId.toLowerCase().contains(s);
      }
      return true;
    }).toList();

    final totalPages = (filtered.length / _pageSize).ceil().clamp(1, 9999);
    final safePage = _page.clamp(0, totalPages - 1);
    final start = safePage * _pageSize;
    final pageItems = filtered.skip(start).take(_pageSize).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Questions'),
        actions: [
          IconButton(
            tooltip: 'Add Question',
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _openQuestionDialog(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search by text, category, or ID...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() {
                _search = v;
                _page = 0;
              }),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: _testFilter,
                    decoration: const InputDecoration(labelText: 'Filter by Test'),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('All Tests')),
                      ...admin.tests.map(
                        (t) => DropdownMenuItem<String?>(value: t.testId, child: Text(t.title)),
                      ),
                    ],
                    onChanged: (v) => setState(() {
                      _testFilter = v;
                      _page = 0;
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    initialValue: _difficultyFilter,
                    decoration: const InputDecoration(labelText: 'Difficulty'),
                    items: const [
                      DropdownMenuItem<int?>(value: null, child: Text('All')),
                      DropdownMenuItem<int?>(value: 1, child: Text('Easy')),
                      DropdownMenuItem<int?>(value: 2, child: Text('Medium')),
                      DropdownMenuItem<int?>(value: 3, child: Text('Hard')),
                    ],
                    onChanged: (v) => setState(() {
                      _difficultyFilter = v;
                      _page = 0;
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: pageItems.isEmpty
                ? const Center(child: Text('No questions found.'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: pageItems.length,
                    itemBuilder: (context, idx) {
                      final q = pageItems[idx];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text('#${q.questionId} · ${q.promptText}'),
                          subtitle: Text(
                            '${q.category} · ${q.difficultyLabel} · Order ${q.displayOrder} · ${q.isActive ? "Active" : "Inactive"}',
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (action) async {
                              if (action == 'edit') {
                                await _openQuestionDialog(existing: q);
                              } else if (action == 'deactivate') {
                                await admin.deleteOrDeactivateQuestion(
                                  q.docId ?? '${q.testId}_q${q.questionId}',
                                  q.testId,
                                  hardDelete: false,
                                );
                              } else if (action == 'delete') {
                                await admin.deleteOrDeactivateQuestion(
                                  q.docId ?? '${q.testId}_q${q.questionId}',
                                  q.testId,
                                  hardDelete: true,
                                );
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit')),
                              PopupMenuItem(value: 'deactivate', child: Text('Deactivate')),
                              PopupMenuItem(value: 'delete', child: Text('Delete')),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (filtered.length > _pageSize)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: safePage > 0 ? () => setState(() => _page--) : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text('Page ${safePage + 1} of $totalPages (${filtered.length} questions)'),
                  IconButton(
                    onPressed: safePage + 1 < totalPages ? () => setState(() => _page++) : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
