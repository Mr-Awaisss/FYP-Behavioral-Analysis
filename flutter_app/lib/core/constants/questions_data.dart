import '../../models/question_model.dart';

/// Predefined structured questions separated from UI for easy modification.
/// Categories match the Part 1 dataset: baseline, personal, academic, ethics, everyday, hypothetical.
class QuestionsData {
  QuestionsData._();

  static const List<QuestionModel> defaultQuestions = [
    QuestionModel(
      questionId: '1',
      category: 'baseline',
      difficulty: 1,
      isBaseline: true,
      promptText:
          'Describe your typical morning routine from the time you wake up until you begin your classes or daily work.',
    ),
    QuestionModel(
      questionId: '2',
      category: 'baseline',
      difficulty: 1,
      isBaseline: true,
      promptText:
          'Explain what your favorite hobby or leisure activity is and why you enjoy spending time on it.',
    ),
    QuestionModel(
      questionId: '7',
      category: 'academic',
      difficulty: 1,
      isBaseline: false,
      promptText:
          'Which university subject or technical topic have you found most interesting so far, and what makes it engaging for you?',
    ),
    QuestionModel(
      questionId: '13',
      category: 'academic',
      difficulty: 3,
      isBaseline: false,
      promptText:
          'Explain how you would debug a complex software system that fails intermittently only in production without crashing locally.',
    ),
    QuestionModel(
      questionId: '25',
      category: 'ethics',
      difficulty: 3,
      isBaseline: false,
      promptText:
          'If a predictive AI system improves overall efficiency but disadvantages a small minority group, how should engineers handle deployment?',
    ),
    QuestionModel(
      questionId: '33',
      category: 'everyday',
      difficulty: 2,
      isBaseline: false,
      promptText:
          'Describe a recent situation where you had to manage multiple deadlines on the same day and how you prioritized them.',
    ),
    QuestionModel(
      questionId: '44',
      category: 'personal',
      difficulty: 2,
      isBaseline: false,
      promptText:
          'Tell us about a challenging goal you worked toward recently and what helped you stay focused when things became difficult.',
    ),
    QuestionModel(
      questionId: '52',
      category: 'hypothetical',
      difficulty: 1,
      isBaseline: false,
      promptText:
          'If you could design one digital tool to improve student life on campus, what problem would it solve and how would it work?',
    ),
  ];
}
