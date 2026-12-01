import 'package:firebase_auth/firebase_auth.dart';

import '../core/exceptions/app_exception.dart';

/// Layanan autentikasi menggunakan Firebase Authentication.
class AuthService {
  AuthService([this._firebaseAuth]);

  final FirebaseAuth? _firebaseAuth;

  FirebaseAuth get _auth => _firebaseAuth ?? FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailureException.fromFirebaseCode(e.code);
    } catch (e) {
      throw AuthFailureException(
        'Gagal mendaftarkan akun: $e',
      );
    }
  }

  Future<UserCredential> loginWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailureException.fromFirebaseCode(e.code);
    } catch (e) {
      throw AuthFailureException(
        'Gagal masuk ke akun: $e',
      );
    }
  }

  Future<void> logout() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (e) {
      throw AuthFailureException.fromFirebaseCode(e.code);
    } catch (e) {
      throw AuthFailureException(
        'Gagal keluar dari akun: $e',
      );
    }
  }
}
