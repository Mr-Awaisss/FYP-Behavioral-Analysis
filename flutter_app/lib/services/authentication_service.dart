import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Role-based access control roles.
enum UserRole {
  user,
  admin,
}

/// Authenticated user profile (kept strictly separate from behavioral logs).
class AuthUser {
  final String uid;
  final String email;
  final String displayName;
  final String anonymousParticipantId;
  final UserRole role;

  const AuthUser({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.anonymousParticipantId,
    this.role = UserRole.user,
  });

  bool get isAdmin => role == UserRole.admin;

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'email': email,
        'displayName': displayName,
        'anonymousParticipantId': anonymousParticipantId,
        'role': role.name,
      };

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final roleStr = (json['role'] as String?) ?? 'user';
    return AuthUser(
      uid: json['uid'] as String,
      email: json['email'] as String,
      displayName: json['displayName'] as String,
      anonymousParticipantId: json['anonymousParticipantId'] as String,
      role: roleStr == 'admin' ? UserRole.admin : UserRole.user,
    );
  }
}

/// Authentication abstraction supporting Firebase Authentication and local testing.
abstract class AuthService {
  Future<AuthUser?> getCurrentUser();
  Future<AuthUser> signIn({required String email, required String password});
  Future<AuthUser> register({
    required String displayName,
    required String email,
    required String password,
  });
  Future<void> signOut();
}

/// Production authentication backed by Firebase Auth + Cloud Firestore user profile.
class FirebaseAuthService implements AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  FirebaseAuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  String _deriveAnonymousParticipantId(String uid) {
    final clean = uid.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    final suffix = clean.length >= 8 ? clean.substring(0, 8) : clean;
    return 'P_$suffix';
  }

  Future<AuthUser> _loadOrCreateUserProfile(
    User firebaseUser, {
    String? fallbackDisplayName,
  }) async {
    final docRef = _firestore.collection('users').doc(firebaseUser.uid);
    final anonId = _deriveAnonymousParticipantId(firebaseUser.uid);
    final email = firebaseUser.email ?? '';
    final name = (firebaseUser.displayName?.trim().isNotEmpty ?? false)
        ? firebaseUser.displayName!.trim()
        : (fallbackDisplayName?.trim().isNotEmpty ?? false)
            ? fallbackDisplayName!.trim()
            : email.split('@').first;

    bool hasAdminClaim = false;
    try {
      final tokenResult = await firebaseUser.getIdTokenResult();
      final claims = tokenResult.claims;
      hasAdminClaim = claims?['admin'] == true || claims?['role'] == 'admin';
    } catch (_) {
      hasAdminClaim = false;
    }

    try {
      final snap = await docRef.get();
      if (snap.exists && snap.data() != null) {
        final data = snap.data()!;
        final docRoleIsAdmin = (data['role'] as String?) == 'admin';
        return AuthUser(
          uid: firebaseUser.uid,
          email: (data['email'] as String?) ?? email,
          displayName: (data['displayName'] as String?) ?? name,
          anonymousParticipantId:
              (data['anonymousParticipantId'] as String?) ?? anonId,
          role: (hasAdminClaim || docRoleIsAdmin) ? UserRole.admin : UserRole.user,
        );
      }

      final newUser = AuthUser(
        uid: firebaseUser.uid,
        email: email,
        displayName: name,
        anonymousParticipantId: anonId,
        role: hasAdminClaim ? UserRole.admin : UserRole.user,
      );
      await docRef.set({
        ...newUser.toJson(),
        'researchConsentAccepted': false,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return newUser;
    } catch (_) {
      return AuthUser(
        uid: firebaseUser.uid,
        email: email,
        displayName: name,
        anonymousParticipantId: anonId,
        role: hasAdminClaim ? UserRole.admin : UserRole.user,
      );
    }
  }

  String _friendlyAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'weak-password':
        return 'Password is too weak (minimum 6 characters).';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return e.message ?? 'Authentication failed (${e.code}).';
    }
  }

  @override
  Future<AuthUser?> getCurrentUser() async {
    final current = _auth.currentUser;
    if (current == null) return null;
    return _loadOrCreateUserProfile(current);
  }

  @override
  Future<AuthUser> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw StateError('Registration succeeded but user profile is unavailable.');
      }
      await user.updateDisplayName(displayName.trim());
      return _loadOrCreateUserProfile(user, fallbackDisplayName: displayName);
    } on FirebaseAuthException catch (e) {
      throw StateError(_friendlyAuthError(e));
    }
  }

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw StateError('Sign-in succeeded but user profile is unavailable.');
      }
      return _loadOrCreateUserProfile(user);
    } on FirebaseAuthException catch (e) {
      throw StateError(_friendlyAuthError(e));
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
  }
}

/// Local authentication implementation for offline unit/widget testing.
class LocalAuthService implements AuthService {
  static const _usersKey = 'local_auth_users_v1';
  static const _currentUserKey = 'local_auth_current_user_v1';
  final _uuid = const Uuid();

  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt::$password');
    var acc = 0x811c9dc5;
    for (final b in bytes) {
      acc ^= b;
      acc = (acc * 0x01000193) & 0xFFFFFFFF;
    }
    return '${acc.toRadixString(16)}_${base64Encode(bytes.take(12).toList())}';
  }

  String _generateSalt() {
    final rng = Random.secure();
    return List.generate(12, (_) => rng.nextInt(256).toRadixString(16)).join();
  }

  Future<Map<String, dynamic>> _loadUsersMap() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_usersKey);
    if (raw == null || raw.isEmpty) return {};
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  @override
  Future<AuthUser?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_currentUserKey);
    if (raw == null || raw.isEmpty) return null;
    return AuthUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Future<AuthUser> register({
    required String displayName,
    required String email,
    required String password,
    UserRole role = UserRole.user,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final users = await _loadUsersMap();
    if (users.containsKey(normalizedEmail)) {
      throw StateError('An account with this email already exists.');
    }

    final salt = _generateSalt();
    final user = AuthUser(
      uid: _uuid.v4(),
      email: normalizedEmail,
      displayName: displayName.trim(),
      anonymousParticipantId: 'P_${_uuid.v4().substring(0, 8)}',
      role: role,
    );

    users[normalizedEmail] = {
      'user': user.toJson(),
      'salt': salt,
      'password_hash': _hashPassword(password, salt),
    };

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_usersKey, jsonEncode(users));
    await prefs.setString(_currentUserKey, jsonEncode(user.toJson()));
    return user;
  }

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final users = await _loadUsersMap();
    final record = users[normalizedEmail] as Map<String, dynamic>?;
    if (record == null) {
      throw StateError('Invalid email or password.');
    }

    final salt = record['salt'] as String;
    final expectedHash = record['password_hash'] as String;
    if (_hashPassword(password, salt) != expectedHash) {
      throw StateError('Invalid email or password.');
    }

    final user = AuthUser.fromJson(record['user'] as Map<String, dynamic>);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currentUserKey, jsonEncode(user.toJson()));
    return user;
  }

  @override
  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserKey);
  }
}
