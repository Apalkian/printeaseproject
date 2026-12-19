import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

import '../core/constants.dart';
import '../models/app_user.dart';

class AuthService {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  Stream<User?> get authChanges => _auth.authStateChanges();

  Future<AppUser> fetchUser(User u) async {
    final doc = await _db.collection('users').doc(u.uid).get();
    if (doc.exists) return AppUser.fromDoc(doc);
    return AppUser(uid: u.uid, name: u.displayName ?? '', email: u.email ?? '');
  }

  Future<void> login(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  /// Creates the Firebase account and the matching /users document.
  /// New accounts are ALWAYS customers. Staff roles are set manually in Firestore.
  Future<AppUser> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(), password: password);
    final user = AppUser(
        uid: cred.user!.uid,
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        role: Roles.customer);
    await _db.collection('users').doc(user.uid).set(user.toMap());
    await cred.user!.updateDisplayName(user.name);
    return user;
  }

  /// Google sign-in. A /users document is created the first time (role: customer).
  Future<AppUser> signInWithGoogle() async {
    final UserCredential cred;
    if (kIsWeb) {
      cred = await _auth.signInWithPopup(GoogleAuthProvider());
    } else {
      final googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        throw FirebaseAuthException(
            code: 'cancelled', message: 'Sign-in cancelled');
      }
      final googleAuth = await googleUser.authentication;
      cred = await _auth.signInWithCredential(GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken, idToken: googleAuth.idToken));
    }
    final u = cred.user!;

    final ref = _db.collection('users').doc(u.uid);
    final doc = await ref.get();
    if (!doc.exists) {
      await ref.set(AppUser(
              uid: u.uid,
              name: u.displayName ?? '',
              email: u.email ?? '',
              phone: u.phoneNumber ?? '',
              role: Roles.customer)
          .toMap());
    }
    return AppUser.fromDoc(await ref.get());
  }

  Future<void> logout() async {
    if (!kIsWeb) {
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
    }
    await _auth.signOut();
  }
}