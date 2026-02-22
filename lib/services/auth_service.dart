import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// AuthService for KennelPax
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Register a new user
  Future<String?> registerUser(String email, String password) async {
    print('[AuthService] registerUser START for $email');

    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = cred.user;
      if (user == null) {
        return "Failed to create user.";
      }

      // Send verification email (do not fail registration if this throws)
      try {
        await user.sendEmailVerification();
        print('[AuthService] Email verification sent to $email');
      } catch (e) {
        print('[AuthService] Failed to send verification email: $e');
      }

      // Create Firestore user document
      await _firestore.collection('users').doc(user.uid).set(
        {
          'email': email,
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      print('[AuthService] registerUser SUCCESS for $email');
      return null; // ✅ success
    } on FirebaseAuthException catch (e) {
      print('[AuthService] FirebaseAuthException: ${e.code}, ${e.message}');

      switch (e.code) {
        case 'email-already-in-use':
          return "This email is already registered.";
        case 'invalid-email':
          return "Invalid email format.";
        case 'weak-password':
          return "Password must be at least 6 characters.";
        default:
          return "Registration failed. Please try again.";
      }
    } catch (e) {
      print('[AuthService] Unknown exception in registerUser: $e');
      return "Registration failed. Please try again.";
    }
  }

  /// Login user
  Future<String?> loginUser(String email, String password) async {
    print('[AuthService] loginUser START for $email');

    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = cred.user;
      if (user == null) return "Login failed. Please try again.";

      // Refresh verification state
      await user.reload();
      final refreshedUser = _auth.currentUser;

      if (refreshedUser == null) return "Login failed. Please try again.";

      // 🚫 Block unverified emails
      if (!refreshedUser.emailVerified) {
        await _auth.signOut();
        print('[AuthService] loginUser: email not verified for $email');
        return "Email not verified. Please check your spam message.";
      }

      // Ensure Firestore doc exists
      await _firestore.collection('users').doc(refreshedUser.uid).set(
        {'email': email},
        SetOptions(merge: true),
      );

      print('[AuthService] loginUser SUCCESS for $email');
      return null;
    } on FirebaseAuthException catch (e) {
      print('[AuthService] FirebaseAuthException: ${e.code}, ${e.message}');

      // 🔧 Custom friendly error messages
      switch (e.code) {
        case 'user-not-found':
          return "Incorrect Email and Password!";
        case 'wrong-password':
          return "Incorrect Password!";
        case 'invalid-email':
          return "Invalid email format.";
        case 'user-disabled':
          return "This account has been disabled.";
        case 'too-many-requests':
          return "Too many attempts. Please try again later.";
        default:
          return "Incorrect Email and Password!";
      }
    } catch (e) {
      print('[AuthService] Unknown exception in loginUser: $e');
      return "Login failed. Please try again.";
    }
  }

  /// Logout
  Future<void> logout() async {
    await _auth.signOut();
  }

  /// Forgot password
  Future<String?> sendForgotPasswordEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      print('[AuthService] sendForgotPasswordEmail success for $email');
      return null;
    } on FirebaseAuthException catch (e) {
      print('[AuthService] FirebaseAuthException: ${e.code}, ${e.message}');
      switch (e.code) {
        case 'user-not-found':
          return "No account found with this email.";
        case 'invalid-email':
          return "Invalid email format.";
        default:
          return "Failed to send reset email.";
      }
    } catch (e) {
      print('[AuthService] Unknown exception: $e');
      return "Failed to send reset email.";
    }
  }
}
