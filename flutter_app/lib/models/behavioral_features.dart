import '../core/constants/app_constants.dart';

class BehavioralFeatures {
  final Map<String, dynamic> _values;

  BehavioralFeatures.fromJson(Map<String, dynamic> json)
    : _values = Map.unmodifiable({for (final k in csvColumns) k: json[k]});

  String get anonymousSessionId => _values['anonymous_session_id'];
  String get recordedAtUtc => _values['recorded_at_utc'];
  String get questionId => _values['question_id'];
  String? get testId => _values['test_id'];
  int? get testVersion => _values['test_version'];

  static const csvColumns = [
    'anonymous_session_id',
    'participant_id',
    'test_id',
    'test_version',
    'question_id',
    'text_id',
    ...AppConstants.mlRawInputFeatures,
    'recorded_at_utc',
  ];

  Map<String, dynamic> toMlInputJson() => {
    for (final k in AppConstants.mlRawInputFeatures) k: _values[k],
  };

  Map<String, dynamic> toJson() => Map.of(_values);
  List<String> toCsvRow() => [
    for (final k in csvColumns) _values[k]?.toString() ?? '',
  ];
}
