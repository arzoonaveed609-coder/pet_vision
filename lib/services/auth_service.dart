import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;
  final FirebaseAuth _auth;

  User? get currentUser => _auth.currentUser;
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<UserCredential> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
  Future<UserCredential> signUp(String email, String password) =>
      _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());
  Future<void> signOut() => _auth.signOut();

  /// True when the user simply closed the Google/Apple sheet.
  static bool isCancelled(FirebaseAuthException e) =>
      e.code.contains('cancel') || e.code.contains('closed');

  static String message(FirebaseAuthException e) => switch (e.code) {
    'email-already-in-use' => 'Email already registered.',
    'invalid-email' => 'Invalid email address.',
    'weak-password' => 'Password must be at least 6 characters.',
    'user-not-found' || 'wrong-password' || 'invalid-credential' => 'Incorrect email or password.',
    'operation-not-allowed' => 'This sign-in method is not enabled in Firebase Console.',
    'account-exists-with-different-credential' => 'An account already exists with this email using another sign-in method.',
    'network-request-failed' => 'No internet connection.',
    'too-many-requests' => 'Too many attempts. Please try again later.',
    _ => e.message ?? 'Authentication failed.',
  };
}
