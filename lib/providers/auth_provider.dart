import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Owns the signed-in user state. UI should use context.watch<AuthProvider>()
/// to rebuild when authentication changes and context.read<AuthProvider>() for actions.
class AuthProvider extends ChangeNotifier {
  AuthProvider({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance {
    _user = _auth.currentUser;
    _subscription = _auth.authStateChanges().listen((user) {
      _user = user;
      notifyListeners();
    });
  }
  final FirebaseAuth _auth;
  StreamSubscription<User?>? _subscription;
  User? _user;
  bool _busy = false;
  String? _error;
  User? get user => _user;
  bool get isBusy => _busy;
  String? get error => _error;

  Future<void> signIn(String email, String password) => _run(
          () => _auth.signInWithEmailAndPassword(email: email.trim(), password: password));

  /// Creates the account and stores the full name as the Firebase display name.
  Future<void> signUp(String email, String password, {String? fullName}) => _run(() async {
    final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(), password: password);
    if (fullName != null && fullName.trim().isNotEmpty) {
      await cred.user?.updateDisplayName(fullName.trim());
      await cred.user?.reload();
      _user = _auth.currentUser;
    }
  });

  /// Google sign-in through Firebase's own provider flow (no extra package).
  /// Needs Google enabled in Firebase Console and the SHA-1 added for Android.
  Future<void> signInWithGoogle() => _run(() {
    final provider = GoogleAuthProvider()..addScope('email');
    return kIsWeb ? _auth.signInWithPopup(provider) : _auth.signInWithProvider(provider);
  });

  Future<void> resetPassword(String email) =>
      _run(() => _auth.sendPasswordResetEmail(email: email.trim()));

  Future<void> updateDisplayName(String name) => _run(() async {
    await _auth.currentUser?.updateDisplayName(name.trim());
    await _auth.currentUser?.reload();
    _user = _auth.currentUser;
  });

  Future<void> signOut() => _run(_auth.signOut);

  Future<void> _run(Future<dynamic> Function() action) async {
    _busy = true; _error = null; notifyListeners();
    try {
      await action();
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _busy = false; notifyListeners();
    }
  }

  @override
  void dispose() { _subscription?.cancel(); super.dispose(); }
}
