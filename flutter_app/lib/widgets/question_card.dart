import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/question_model.dart';

class QuestionCard extends StatelessWidget {
  final QuestionModel question;

  const QuestionCard({super.key, required this.question});

  Color _difficultyBg(int difficulty) {
    switch (difficulty) {
      case 1:
        return AppTheme.emeraldSuccess.withValues(alpha: 0.12);
      case 2:
        return AppTheme.warmAmber.withValues(alpha: 0.14);
      case 3:
        return AppTheme.roseDanger.withValues(alpha: 0.12);
      default:
        return AppTheme.slateMuted.withValues(alpha: 0.12);
    }
  }

  Color _difficultyFg(int difficulty) {
    switch (difficulty) {
      case 1:
        return AppTheme.emeraldSuccess;
      case 2:
        return AppTheme.warmAmber;
      case 3:
        return AppTheme.roseDanger;
      default:
        return AppTheme.slateMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderSlate),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryIndigo.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    question.category.toUpperCase(),
                    style: const TextStyle(
                      color: AppTheme.primaryIndigo,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _difficultyBg(question.difficulty),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Difficulty: ${question.difficultyLabel}',
                    style: TextStyle(
                      color: _difficultyFg(question.difficulty),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              question.promptText,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: const Color(0xFF0F172A),
                    height: 1.5,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
