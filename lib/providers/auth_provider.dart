import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final _service = AuthService();
  StreamSubscription<User?>? _sub;
  bool _registering = false;

  AppUser? user;
  bool ready = false;

  AuthProvider() {
    _sub = _service.authChanges.listen((u) async {
      if (_registering) return; // register()/Google sets the user itself
      user = u == null ? null : await _service.fetchUser(u);
      ready = true;
      notifyListeners();
    });
  }

  String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'weak-password':
        return 'Password should be at least 6 characters.';
      case 'network-request-failed':
        return 'No internet connection.';
      default:
        return e.message ?? 'Something went wrong.';
    }
  }

  /// Returns an error message, or null on success.
  Future<String?> login(String email, String password) async {
    try {
      await _service.login(email, password);
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e);
    }
  }

  Future<String?> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    _registering = true;
    try {
      user = await _service.register(
          name: name, email: email, phone: phone, password: password);
      ready = true;
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _message(e);
    } finally {
      _registering = false;
    }
  }

  Future<String?> loginWithGoogle() async {
    _registering = true;
    try {
      user = await _service.signInWithGoogle();
      ready = true;
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return e.code == 'cancelled' ? null : _message(e);
    } catch (e) {
      return 'Google sign-in failed: $e';
    } finally {
      _registering = false;
    }
  }

  Future<void> logout() => _service.logout();

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
