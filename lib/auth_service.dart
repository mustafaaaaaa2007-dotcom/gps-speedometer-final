import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Signup
  Future<User?> signup(
      String name, String email, String password) async {
    UserCredential result =
    await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    await result.user!.updateDisplayName(name);
    await result.user!.reload();

    return _auth.currentUser;
  }

  // Login
  Future<User?> login(String email, String password) async {
    UserCredential result = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    return result.user;
  }

  // Logout
  Future<void> logout() async {
    await _auth.signOut();
  }

  // Forgot Password
  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  // Session Check
  Stream<User?> get authStateChanges {
    return _auth.authStateChanges();
  }

  // Current User
  User? get currentUser {
    return _auth.currentUser;
  }
}