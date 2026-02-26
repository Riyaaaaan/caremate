import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';
import 'firestore_service.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  User? get currentUser => _auth.currentUser;
  UserProfile? _profile;
  UserProfile? get profile => _profile;
  bool _isAdmin = false;
  bool get isAdmin => _isAdmin;

  static const _adminEmailKey = 'caremate_admin_email';

  AuthService() {
    _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  Future<void> _onAuthStateChanged(User? user) async {
    if (user == null) {
      _profile = null;
      _isAdmin = false;
      notifyListeners();
      return;
    }
    try {
      _profile = await FirestoreService.getUserProfile(user.uid);
      _isAdmin = await _checkAdmin(user.email);
    } catch (_) {
      _profile = null;
      _isAdmin = false;
    }
    notifyListeners();
  }

  Future<bool> _checkAdmin(String? email) async {
    if (email == null) return false;
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_adminEmailKey);
    return stored != null && email.toLowerCase() == stored.toLowerCase();
  }

  Future<void> setAdminEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_adminEmailKey, email.trim().toLowerCase());
  }

  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
  }

  Future<void> register(String name, int age, String email, String password) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    if (cred.user == null) return;
    final profile = UserProfile(
      uid: cred.user!.uid,
      name: name.trim(),
      age: age,
      email: email.trim(),
    );
    await FirestoreService.setUserProfile(profile);
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> refreshProfile() async {
    final uid = currentUser?.uid;
    if (uid == null) return;
    try {
      _profile = await FirestoreService.getUserProfile(uid);
    } catch (_) {
      _profile = null;
    }
    notifyListeners();
  }

  Future<void> updateDependencyCategory(String category) async {
    final uid = currentUser?.uid;
    if (uid == null || _profile == null) return;
    await FirestoreService.updateUserDependency(uid, category);
    _profile = await FirestoreService.getUserProfile(uid);
    notifyListeners();
  }
}
