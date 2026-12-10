import 'package:firebase_auth/firebase_auth.dart';

/// Thin wrapper around Firebase Authentication (email + password, or guest).
class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static User? get user => _auth.currentUser;
  static Stream<User?> get changes => _auth.authStateChanges();
  static bool get isGuest => user?.isAnonymous ?? false;

  static Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  static Future<void> register(String email, String password, String name) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
    await cred.user?.updateDisplayName(name.trim());
  }

  static Future<void> guest() => _auth.signInAnonymously();

  /// Turn a guest account into a normal account (keeps the same user id and cloud data).
  static Future<void> upgradeGuest(String email, String password, String name) async {
    final u = user;
    if (u == null) return;
    await u.linkWithCredential(EmailAuthProvider.credential(email: email.trim(), password: password));
    await u.updateDisplayName(name.trim());
  }

  static Future<void> resetPassword(String email) => _auth.sendPasswordResetEmail(email: email.trim());
  static Future<void> signOut() => _auth.signOut();

  /// ID token sent to the backend (used only if the server has REQUIRE_FIREBASE_AUTH=1).
  static Future<String?> idToken() async {
    try {
      return await user?.getIdToken();
    } catch (_) {
      return null;
    }
  }

  /// Short, farmer-friendly messages for common Firebase errors.
  static String message(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-email':
          return 'This email address is not valid.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Email or password is wrong.';
        case 'email-already-in-use':
        case 'credential-already-in-use':
          return 'An account with this email already exists. Please sign in.';
        case 'weak-password':
          return 'Password must have at least 6 characters.';
        case 'network-request-failed':
          return 'No internet connection.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait a few minutes.';
        case 'operation-not-allowed':
          return 'This sign-in method is not enabled in Firebase.';
      }
      return e.message ?? 'Sign-in failed (${e.code}).';
    }
    return 'Something went wrong. Please try again.';
  }
}
