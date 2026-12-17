import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/behavioral_features.dart';
import '../models/question_model.dart';
import '../models/session_model.dart';

/// Storage abstraction for anonymized behavioral records, sessions, and CSV/JSON export.
/// Never stores typed answer text or personally identifiable information in behavioral logs.
abstract class BehavioralStorageService {
  Future<bool> hasConsent();
  Future<void> setConsent(bool accepted);
  Future<void> saveSession(AssessmentSession session);
  Future<List<Map<String, dynamic>>> loadSessions();
  Future<void> saveBehavioralRecord(BehavioralFeatures record);
  Future<List<BehavioralFeatures>> loadBehavioralRecords();
  Future<void> saveAnswerResponse({
    required String anonymousSessionId,
    required String anonymousParticipantId,
    required String questionId,
    required String questionCategory,
    required String questionPrompt,
    required String answerText,
    required String recordedAtUtc,
  });
  Future<List<Map<String, dynamic>>> loadAnswerResponses();

  String _csvEscape(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  String buildCsvString(List<BehavioralFeatures> records) {
    final lines = <String>[
      BehavioralFeatures.csvColumns.map(_csvEscape).join(','),
      ...records.map((r) => r.toCsvRow().map(_csvEscape).join(',')),
    ];
    return lines.join('\n');
  }

  String buildJsonString(List<BehavioralFeatures> records) {
    return const JsonEncoder.withIndent('  ')
        .convert(records.map((r) => r.toJson()).toList());
  }

  Future<File> exportRecordsToCsv({Directory? targetDirectory}) async {
    final records = await loadBehavioralRecords();
    final dir = targetDirectory ?? await getApplicationDocumentsDirectory();
    final file = File('${dir.path}${Platform.pathSeparator}keystroke_behavioral_export.csv');
    return file.writeAsString(buildCsvString(records));
  }

  Future<File> exportRecordsToJson({Directory? targetDirectory}) async {
    final records = await loadBehavioralRecords();
    final dir = targetDirectory ?? await getApplicationDocumentsDirectory();
    final file = File('${dir.path}${Platform.pathSeparator}keystroke_behavioral_export.json');
    return file.writeAsString(buildJsonString(records));
  }
}

/// Cloud Firestore implementation for storing consent, sessions, and
/// anonymized behavioral feature vectors per authenticated user.
class FirestoreStorageService extends BehavioralStorageService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreStorageService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('User must be signed in to access Cloud Firestore storage.');
    }
    return user.uid;
  }

  @override
  Future<bool> hasConsent() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    final snap = await _firestore.collection('users').doc(user.uid).get();
    return (snap.data()?['researchConsentAccepted'] as bool?) ?? false;
  }

  @override
  Future<void> setConsent(bool accepted) async {
    final uid = _uid;
    await _firestore.collection('users').doc(uid).set({
      'researchConsentAccepted': accepted,
      'consentUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> saveSession(AssessmentSession session) async {
    final uid = _uid;
    await _firestore
        .collection('assessment_sessions')
        .doc(session.anonymousSessionId)
        .set({
      'owner_uid': uid,
      ...session.toJson(),
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<List<Map<String, dynamic>>> loadSessions() async {
    final user = _auth.currentUser;
    if (user == null) return [];
    final query = await _firestore
        .collection('assessment_sessions')
        .where('owner_uid', isEqualTo: user.uid)
        .get();
    final list = query.docs.map((doc) => doc.data()).toList();
    list.sort((a, b) {
      final aStr = (a['session_start_utc'] as String?) ?? '';
      final bStr = (b['session_start_utc'] as String?) ?? '';
      return bStr.compareTo(aStr);
    });
    return list;
  }

  @override
  Future<void> saveBehavioralRecord(BehavioralFeatures record) async {
    final uid = _uid;
    final docId = '${record.anonymousSessionId}_q${QuestionModel.sanitizeId(record.questionId)}';
    await _firestore.collection('behavioral_records').doc(docId).set({
      'owner_uid': uid,
      ...record.toJson(),
      'server_timestamp': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<List<BehavioralFeatures>> loadBehavioralRecords() async {
    final user = _auth.currentUser;
    if (user == null) return [];
    final query = await _firestore
        .collection('behavioral_records')
        .where('owner_uid', isEqualTo: user.uid)
        .get();
    final records = query.docs
        .where((doc) => doc.data().containsKey("keypress_count"))
        .map((doc) => BehavioralFeatures.fromJson(doc.data()))
        .toList();
    records.sort((a, b) => a.recordedAtUtc.compareTo(b.recordedAtUtc));
    return records;
  }

  @override
  Future<void> saveAnswerResponse({
    required String anonymousSessionId,
    required String anonymousParticipantId,
    required String questionId,
    required String questionCategory,
    required String questionPrompt,
    required String answerText,
    required String recordedAtUtc,
  }) async {
    final uid = _uid;
    final docId = '${anonymousSessionId}_q${QuestionModel.sanitizeId(questionId)}';
    await _firestore.collection('question_responses').doc(docId).set({
      'owner_uid': uid,
      'anonymous_session_id': anonymousSessionId,
      'user_id': anonymousParticipantId,
      'question_id': questionId,
      'question_category': questionCategory,
      'question_prompt': questionPrompt,
      'answer_text': answerText,
      'answer_length_chars': answerText.length,
      'recorded_at_utc': recordedAtUtc,
      'server_timestamp': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<List<Map<String, dynamic>>> loadAnswerResponses() async {
    final user = _auth.currentUser;
    if (user == null) return [];
    final query = await _firestore
        .collection('question_responses')
        .where('owner_uid', isEqualTo: user.uid)
        .get();
    return query.docs.map((doc) => doc.data()).toList();
  }
}

/// Local SharedPreferences storage implementation for unit/widget testing.
class LocalStorageService extends BehavioralStorageService {
  static const _recordsKey = 'behavioral_records_v2';
  static const _sessionsKey = 'behavioral_sessions_v1';
  static const _answersKey = 'question_responses_v1';
  static const _consentKey = 'research_consent_accepted_v1';

  @override
  Future<bool> hasConsent() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_consentKey) ?? false;
  }

  @override
  Future<void> setConsent(bool accepted) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_consentKey, accepted);
  }

  @override
  Future<void> saveSession(AssessmentSession session) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await loadSessions();
    final updated = [
      session.toJson(),
      ...existing.where((s) => s['anonymous_session_id'] != session.anonymousSessionId),
    ];
    await prefs.setString(_sessionsKey, jsonEncode(updated));
  }

  @override
  Future<List<Map<String, dynamic>>> loadSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionsKey);
    if (raw == null || raw.isEmpty) return [];
    return (jsonDecode(raw) as List<dynamic>).cast<Map<String, dynamic>>();
  }

  @override
  Future<void> saveBehavioralRecord(BehavioralFeatures record) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await loadBehavioralRecords();
    final updated = [...existing, record];
    await prefs.setString(
      _recordsKey,
      jsonEncode(updated.map((r) => r.toJson()).toList()),
    );
  }

  @override
  Future<List<BehavioralFeatures>> loadBehavioralRecords() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_recordsKey);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => BehavioralFeatures.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> saveAnswerResponse({
    required String anonymousSessionId,
    required String anonymousParticipantId,
    required String questionId,
    required String questionCategory,
    required String questionPrompt,
    required String answerText,
    required String recordedAtUtc,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await loadAnswerResponses();
    final updated = [
      ...existing,
      {
        'anonymous_session_id': anonymousSessionId,
        'user_id': anonymousParticipantId,
        'question_id': questionId,
        'question_category': questionCategory,
        'question_prompt': questionPrompt,
        'answer_text': answerText,
        'answer_length_chars': answerText.length,
        'recorded_at_utc': recordedAtUtc,
      },
    ];
    await prefs.setString(_answersKey, jsonEncode(updated));
  }

  @override
  Future<List<Map<String, dynamic>>> loadAnswerResponses() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_answersKey);
    if (raw == null || raw.isEmpty) return [];
    return (jsonDecode(raw) as List<dynamic>).cast<Map<String, dynamic>>();
  }
}

/// Backwards-compatible alias for unit tests.
typedef StorageService = LocalStorageService;
