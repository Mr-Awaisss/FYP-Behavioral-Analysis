import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/assessment_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/reusable_buttons.dart';
import 'assessment_screen.dart';

class AssessmentInstructionsScreen extends StatelessWidget {
  const AssessmentInstructionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final assessment = context.watch<AssessmentProvider>();
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Before You Begin')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Assessment Instructions',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '1. You will be presented with ${assessment.questions.length} structured questions, one at a time.\n'
                        '2. Type your response naturally using your mobile keyboard.\n'
                        '3. Empty submissions are not allowed.\n'
                        '4. You can navigate between questions before final submission.\n'
                        '5. Tap Submit on each question to save your response and behavioral timing.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                color: colors.secondaryContainer.withValues(alpha: 0.4),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.privacy_tip_outlined, color: colors.secondary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          AppConstants.privacyNotice,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.45),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              PrimaryButton(
                label: 'Begin Assessment',
                icon: Icons.edit_note_rounded,
                onPressed: () {
                  final participantId =
                      context.read<AuthProvider>().user?.anonymousParticipantId ?? 'P_ANONYMOUS';
                  context.read<AssessmentProvider>().startNewSession(participantId);
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const AssessmentScreen()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
