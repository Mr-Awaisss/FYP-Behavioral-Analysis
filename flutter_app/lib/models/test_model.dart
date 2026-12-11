enum TestStatus {
  draft,
  published,
  archived,
}

enum QuestionSelectionMode {
  fixed,
  random,
}

/// Dynamic behavioral test configuration and publishing metadata.
class TestModel {
  final String testId;
  final String title;
  final String description;
  final String category;
  final String instructions;
  final int estimatedDurationMinutes;
  final int questionCount;
  final QuestionSelectionMode selectionMode;
  final String difficulty; // Easy, Medium, Hard, Mixed
  final TestStatus status;
  final bool allowRetakes;
  final int version;
  final String createdBy;
  final String createdAtUtc;
  final String updatedAtUtc;

  const TestModel({
    required this.testId,
    required this.title,
    required this.description,
    required this.category,
    required this.instructions,
    required this.estimatedDurationMinutes,
    required this.questionCount,
    this.selectionMode = QuestionSelectionMode.fixed,
    this.difficulty = 'Mixed',
    this.status = TestStatus.draft,
    this.allowRetakes = true,
    this.version = 1,
    required this.createdBy,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  bool get isDraft => status == TestStatus.draft;
  bool get isPublished => status == TestStatus.published;
  bool get isArchived => status == TestStatus.archived;

  TestModel copyWith({
    String? testId,
    String? title,
    String? description,
    String? category,
    String? instructions,
    int? estimatedDurationMinutes,
    int? questionCount,
    QuestionSelectionMode? selectionMode,
    String? difficulty,
    TestStatus? status,
    bool? allowRetakes,
    int? version,
    String? createdBy,
    String? createdAtUtc,
    String? updatedAtUtc,
  }) {
    return TestModel(
      testId: testId ?? this.testId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      instructions: instructions ?? this.instructions,
      estimatedDurationMinutes:
          estimatedDurationMinutes ?? this.estimatedDurationMinutes,
      questionCount: questionCount ?? this.questionCount,
      selectionMode: selectionMode ?? this.selectionMode,
      difficulty: difficulty ?? this.difficulty,
      status: status ?? this.status,
      allowRetakes: allowRetakes ?? this.allowRetakes,
      version: version ?? this.version,
      createdBy: createdBy ?? this.createdBy,
      createdAtUtc: createdAtUtc ?? this.createdAtUtc,
      updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
    );
  }

  Map<String, dynamic> toJson() => {
        'testId': testId,
        'title': title,
        'description': description,
        'category': category,
        'instructions': instructions,
        'estimatedDuration': estimatedDurationMinutes,
        'questionCount': questionCount,
        'selectionMode': selectionMode.name,
        'difficulty': difficulty,
        'status': status.name,
        'allowRetakes': allowRetakes,
        'version': version,
        'createdBy': createdBy,
        'createdAt': createdAtUtc,
        'updatedAt': updatedAtUtc,
      };

  factory TestModel.fromJson(Map<String, dynamic> json) {
    final statusName = (json['status'] as String?) ?? 'draft';
    final modeName = (json['selectionMode'] as String?) ?? 'fixed';
    return TestModel(
      testId: (json['testId'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Untitled Test',
      description: (json['description'] as String?) ?? '',
      category: (json['category'] as String?) ?? 'General',
      instructions: (json['instructions'] as String?) ?? '',
      estimatedDurationMinutes:
          (json['estimatedDuration'] as num?)?.toInt() ?? 5,
      questionCount: (json['questionCount'] as num?)?.toInt() ?? 0,
      selectionMode: QuestionSelectionMode.values.firstWhere(
        (m) => m.name == modeName,
        orElse: () => QuestionSelectionMode.fixed,
      ),
      difficulty: (json['difficulty'] as String?) ?? 'Mixed',
      status: TestStatus.values.firstWhere(
        (s) => s.name == statusName,
        orElse: () => TestStatus.draft,
      ),
      allowRetakes: (json['allowRetakes'] as bool?) ?? true,
      version: (json['version'] as num?)?.toInt() ?? 1,
      createdBy: (json['createdBy'] as String?) ?? '',
      createdAtUtc: (json['createdAt'] as String?) ?? '',
      updatedAtUtc: (json['updatedAt'] as String?) ?? '',
    );
  }
}
