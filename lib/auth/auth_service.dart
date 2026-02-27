import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show ChangeNotifier, kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

/// Top-level instance initialized once in main.dart.
late final AuthService authServiceInstance;

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  User? _currentUser;
  bool _hasProfile = false;
  bool _isInitialized = false;
  String? _role;
  String? _approvalStatus;
  String? _lockID;
  String? _firstName;
  String? _lastName;
  String? _organization;

  StreamSubscription<User?>? _authSub;

  // ── Public getters ────────────────────────────────────────────────────
  bool get isLoggedIn => _currentUser != null;
  bool get hasProfile => _hasProfile;
  bool get isInitialized => _isInitialized;
  User? get currentUser => _currentUser;
  String? get role => _role;
  bool get isAdmin => _role == 'admin';
  bool get isResident => _role == 'resident';
  String? get lockID => _lockID;
  String? get approvalStatus => _approvalStatus;
  // null approvalStatus means the field wasn't written yet (legacy users) → treat as approved
  bool get isPendingApproval => _approvalStatus != null && _approvalStatus != 'approved';
  String? get firstName => _firstName;
  String? get lastName => _lastName;
  String? get organization => _organization;


  AuthService() {
    _authSub = _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  Future<void> _onAuthStateChanged(User? user) async {
    _currentUser = user;
    if (user != null) {
      try {
        await _checkProfile(user.uid);
      } catch (_) {
        _hasProfile = false;
        _role = null;
        _approvalStatus = null;
        _lockID = null;
      }
    } else {
      _hasProfile = false;
      _role = null;
      _firstName = null;
      _lastName = null;
      _organization = null;
    }
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> _checkProfile(String uid) async {
  final doc =
      await FirebaseFirestore.instance.collection('users').doc(uid).get();

  _hasProfile = doc.exists;

  if (doc.exists) {
    final data = doc.data() as Map<String, dynamic>;
    _role = data['role'] as String?;
    _lockID = data['lock_id'] as String?;
    _approvalStatus = data['approvalStatus'] as String?;
    _firstName = data['first_name'] as String?;
    _lastName = data['last_name'] as String?;
    _organization = data['organization'] as String?;
  } else {
    _role = null;
    _approvalStatus = null;
    _firstName = null;
    _lastName = null;
    _organization = null;
  }
}


  /// Call after onboarding saves a Firestore profile so the router re-evaluates.
  Future<void> refreshProfile() async {
    if (_currentUser == null) return;
    await _checkProfile(_currentUser!.uid);
    notifyListeners();
  }

  // ── Auth methods ──────────────────────────────────────────────────────
  Future<User?> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        final userCredential =
            await _auth.signInWithPopup(GoogleAuthProvider());
        return userCredential.user;
      }

      await _googleSignIn.initialize();
      final GoogleSignInAccount googleUser =
          await _googleSignIn.authenticate();

      final googleAuth = googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      return userCredential.user;
    } catch (e) {
      // Caller receives null and should surface an error to the user.
      return null;
    }
  }

  Future<User?> signInWithEmail(String email, String password) async {
    final userCredential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return userCredential.user;
  }

  Future<User?> signUpWithEmail(String email, String password) async {
    final userCredential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    return userCredential.user;
  }

  Future<void> signOut() async {
    if (!kIsWeb) {
      await _googleSignIn.signOut();
    }
    await _auth.signOut();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
