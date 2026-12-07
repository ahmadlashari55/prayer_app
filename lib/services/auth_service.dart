import 'package:firebase_auth/firebase_auth.dart';
import 'user_data_service.dart';

/// Firebase Authentication (Email + Password).
class Auth {
  static FirebaseAuth get _auth => FirebaseAuth.instance;

  static String _msg(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already registered';
      case 'invalid-email':
        return 'Enter a valid email address';
      case 'weak-password':
        return 'Password is too weak (minimum 6 characters)';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Wrong email or password';
      case 'user-disabled':
        return 'This account has been disabled';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later';
      case 'network-request-failed':
        return 'No internet connection';
      case 'operation-not-allowed':
        return 'Email/Password sign-in is not enabled in Firebase console';
      default:
        return e.message ?? 'Something went wrong (${e.code})';
    }
  }

  /// Returns an error message, or null on success.
  static Future<String?> register(String name, String email, String pass) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
          email: email.trim(), password: pass);
      await cred.user?.updateDisplayName(name.trim());
      await cred.user?.reload();
      await UserDataService.createProfile(
          cred.user!.uid, name.trim(), email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return _msg(e);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  static Future<String?> login(String email, String pass) async {
    try {
      await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: pass);
      return null;
    } on FirebaseAuthException catch (e) {
      return _msg(e);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  static Future<String?> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return _msg(e);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  /// Name of the logged-in user, or null if nobody is logged in.
  /// (Waits for Firebase to restore the saved session on app start.)
  static Future<String?> current() async {
    final u = await _auth.authStateChanges().first;
    if (u == null) return null;
    final n = u.displayName;
    if (n != null && n.trim().isNotEmpty) return n;
    return u.email?.split('@').first ?? 'User';
  }

  static Future<void> logout() => _auth.signOut();
}
