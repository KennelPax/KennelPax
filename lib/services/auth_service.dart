import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Web-safe AuthService for KennelPax
/// Registration flow works on Flutter Web without blocking on email sending
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ================== REGISTRATION (CODE-BASED) ==================

  // Generate random 5-character code
  String _generateRandomCode(int length) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rand = Random.secure();
    return List.generate(length, (_) => chars[rand.nextInt(chars.length)]).join();
  }

  /// Mocked email sending for Web (non-blocking)
  Future<void> _sendVerificationEmailWithCode(String toEmail, String code) async {
    // Web-safe: just print to console instead of sending email
    print('[AuthService] (Web) Sending verification code "$code" to $toEmail');
    await Future.delayed(const Duration(milliseconds: 100)); // simulate async
  }

  // Non-blocking wrapper
  Future<void> _safeSendVerificationEmailWithCode(String email, String code) async {
    try {
      await _sendVerificationEmailWithCode(email, code).timeout(const Duration(seconds: 5));
    } catch (e) {
      print('[AuthService] WARNING: Failed to send verification email (non-blocking): $e');
    }
  }

  /// Register a new user
  Future<String?> registerUser(String email, String password) async {
    print('[AuthService] registerUser START for $email');

    try {
      // STEP 1: Create user in Firebase Auth
      final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      final user = cred.user;
      if (user == null) return "Failed to create user.";

      // STEP 2: Create Firestore user doc
      await _firestore.collection('users').doc(user.uid).set({
        'email': email,
        'verified': false,
      }, SetOptions(merge: true));

      // STEP 3: Generate 5-character registration code
      final code = _generateRandomCode(5);

      // STEP 4: Store the code in Firestore
      await _firestore.collection('verification_codes').doc('$email-register').set({
        'code': code,
        'type': 'register',
        'timestamp': FieldValue.serverTimestamp(),
      });

      // STEP 5: Send code via mocked Web email
      _safeSendVerificationEmailWithCode(email, code);

      // STEP 6: Send Firebase email verification link as backup
      await user.sendEmailVerification();

      print('[AuthService] registerUser SUCCESS for $email');
      return null; // success
    } on FirebaseAuthException catch (e) {
      print('[AuthService] FirebaseAuthException: ${e.code}, ${e.message}');
      return e.message;
    } catch (e) {
      print('[AuthService] Unknown exception: $e');
      return e.toString();
    }
  }

  /// Verify the 5-character registration code
  Future<bool> verifyRegisterCode(String email, String code) async {
    final doc = await _firestore.collection('verification_codes').doc('$email-register').get();
    if (!doc.exists || doc.data() == null) return false;

    final data = doc.data()!;
    if (data['type'] != 'register' || data['code'] != code) return false;

    print('[AuthService] verifyRegisterCode SUCCESS for $email');
    return true;
  }

  /// Mark user as verified in Firestore
  Future<void> markEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore.collection('users').doc(user.uid).set({
      'verified': true,
    }, SetOptions(merge: true));

    print('[AuthService] markEmailVerified done for uid=${user.uid}');
  }

  /// Login user
  Future<String?> loginUser(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(email: email, password: password);
      final user = cred.user;
      if (user == null) return "Login failed.";

      // Check Firestore verified flag
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final isVerified = (userDoc.data()?['verified'] as bool?) ?? false;
      if (!isVerified) {
        await _auth.signOut();
        return "Email not verified. Enter the 5-character code to complete registration.";
      }

      // Ensure Firestore has correct verified flag
      await _firestore.collection('users').doc(user.uid).set({
        'email': email,
        'verified': true,
      }, SetOptions(merge: true));

      return null; // success
    } on FirebaseAuthException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  /// Logout
  Future<void> logout() async {
    await _auth.signOut();
  }

  /// Forgot password (Web-safe)
  Future<String?> sendForgotPasswordEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      print('[AuthService] sendForgotPasswordEmail success for $email');
      return null; // success
    } on FirebaseAuthException catch (e) {
      print('[AuthService] FirebaseAuthException: ${e.code}, ${e.message}');
      return e.message;
    } catch (e) {
      print('[AuthService] Unknown exception: $e');
      return e.toString();
    }
  }
}
