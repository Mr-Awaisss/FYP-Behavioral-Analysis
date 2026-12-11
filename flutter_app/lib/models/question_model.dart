/// Structured assessment question model aligned with the FYP dataset schema
/// and extended for dynamic Admin Question Bank management.
class QuestionModel {
  final String? docId;
  final String testId;
  final String questionId;
  final String category;
  final int difficulty; // 1 = Easy, 2 = Medium, 3 = Hard
  final bool isBaseline;
  final String promptText;
  final String questionType;
  final int displayOrder;
  final int estimatedTimeSeconds;
  final bool isActive;
  final String? createdAtUtc;
  final String? updatedAtUtc;

  const QuestionModel({
    this.docId,
    this.testId = 'default',
    required this.questionId,
    required this.category,
    required this.difficulty,
    required this.isBaseline,
    required this.promptText,
    this.questionType = 'open_ended',
    this.displayOrder = 0,
    this.estimatedTimeSeconds = 60,
    this.isActive = true,
    this.createdAtUtc,
    this.updatedAtUtc,
  });

  int get wordCount {
    final trimmed = promptText.trim();
    if (trimmed.isEmpty) return 0;
    return trimmed.split(RegExp(r'\s+')).length;
  }

  String get difficultyLabel {
    switch (difficulty) {
      case 1:
        return 'Easy';
      case 2:
        return 'Medium';
      case 3:
        return 'Hard';
      default:
        return 'Standard';
    }
  }

  QuestionModel copyWith({
    String? docId,
    String? testId,
    String? questionId,
    String? category,
    int? difficulty,
    bool? isBaseline,
    String? promptText,
    String? questionType,
    int? displayOrder,
    int? estimatedTimeSeconds,
    bool? isActive,
    String? createdAtUtc,
    String? updatedAtUtc,
  }) {
    return QuestionModel(
      docId: docId ?? this.docId,
      testId: testId ?? this.testId,
      questionId: questionId ?? this.questionId,
      category: category ?? this.category,
      difficulty: difficulty ?? this.difficulty,
      isBaseline: isBaseline ?? this.isBaseline,
      promptText: promptText ?? this.promptText,
      questionType: questionType ?? this.questionType,
      displayOrder: displayOrder ?? this.displayOrder,
      estimatedTimeSeconds: estimatedTimeSeconds ?? this.estimatedTimeSeconds,
      isActive: isActive ?? this.isActive,
      createdAtUtc: createdAtUtc ?? this.createdAtUtc,
      updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
    );
  }

  /// Immutable snapshot stored with assessment sessions for version consistency.
  Map<String, dynamic> toSnapshotMap() => {
        'questionId': questionId,
        'category': category,
        'difficulty': difficulty,
        'isBaseline': isBaseline,
        'promptText': promptText,
        'questionType': questionType,
        'displayOrder': displayOrder,
      };

  static String sanitizeId(String id) =>
      id.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

  Map<String, dynamic> toJson() => {
        'docId': docId ?? '${testId}_q${sanitizeId(questionId)}',
        'testId': testId,
        'questionId': questionId,
        'category': category,
        'difficulty': difficulty,
        'isBaseline': isBaseline,
        'questionText': promptText,
        'questionType': questionType,
        'displayOrder': displayOrder,
        'estimatedTime': estimatedTimeSeconds,
        'isActive': isActive,
        'createdAt': createdAtUtc,
        'updatedAt': updatedAtUtc,
      };

  factory QuestionModel.fromJson(Map<String, dynamic> json) {
    final cat = (json['category'] as String?) ?? 'general';
    return QuestionModel(
      docId: json['docId'] as String?,
      testId: (json['testId'] as String?) ?? 'default',
      questionId: (json['questionId'] ?? '').toString(),
      category: cat,
      difficulty: (json['difficulty'] as num?)?.toInt() ?? 1,
      isBaseline: (json['isBaseline'] as bool?) ?? (cat.toLowerCase() == 'baseline'),
      promptText: (json['questionText'] as String?) ??
          (json['promptText'] as String?) ??
          '',
      questionType: (json['questionType'] as String?) ?? 'open_ended',
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
      estimatedTimeSeconds: (json['estimatedTime'] as num?)?.toInt() ?? 60,
      isActive: (json['isActive'] as bool?) ?? true,
      createdAtUtc: json['createdAt'] as String?,
      updatedAtUtc: json['updatedAt'] as String?,
    );
  }
}
