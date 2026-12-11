import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../models/test_model.dart';
import '../../providers/assessment_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/reusable_buttons.dart';
import '../assessment/assessment_screen.dart';

class TestDetailsScreen extends StatefulWidget {
  final TestModel test;

  const TestDetailsScreen({super.key, required this.test});

  @override
  State<TestDetailsScreen> createState() => _TestDetailsScreenState();
}

class _TestDetailsScreenState extends State<TestDetailsScreen> {
  bool _isStarting = false;

  Future<void> _startTest() async {
    final assessment = context.read<AssessmentProvider>();
    final auth = context.read<AuthProvider>();

    if (!widget.test.allowRetakes && assessment.hasCompletedTest(widget.test.testId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You have already completed this test (retakes disabled).')),
      );
      return;
    }

    if (!assessment.hasConsent) {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Research & Privacy Consent'),
          content: const Text(AppConstants.privacyNotice),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Decline'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('I Agree'),
            ),
          ],
        ),
      );
      if (accepted != true || !mounted) return;
      await assessment.acceptConsent();
    }

    setState(() => _isStarting = true);
    try {
      final participantId = auth.user?.anonymousParticipantId ?? 'P_ANONYMOUS';
      await assessment.startTestSession(
        test: widget.test,
        anonymousParticipantId: participantId,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AssessmentScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to start test: $e')),
      );
    } finally {
      if (mounted) setState(() => _isStarting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.test;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(t.title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Chip(label: Text(t.category), visualDensity: VisualDensity.compact),
                        Chip(label: Text('Difficulty: ${t.difficulty}'), visualDensity: VisualDensity.compact),
                        Chip(label: Text('v${t.version}'), visualDensity: VisualDensity.compact),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      t.description,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${t.questionCount} questions · ~${t.estimatedDurationMinutes} min · ${t.allowRetakes ? "Retakes allowed" : "Single attempt"}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Instructions',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    Text(t.instructions, style: const TextStyle(height: 1.5)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              color: colors.secondaryContainer.withValues(alpha: 0.35),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  AppConstants.privacyNotice,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'Confirm & Start Test',
              icon: Icons.play_arrow_rounded,
              isLoading: _isStarting,
              onPressed: _startTest,
            ),
          ],
        ),
      ),
    );
  }
}
