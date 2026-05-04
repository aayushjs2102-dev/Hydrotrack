import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

// ── Providers ──

/// Provides a singleton instance of the Firebase-backed auth service.
final authServiceProvider = Provider((ref) => AuthService());

/// Streams the current Firebase auth state (null = signed out, User = signed in).
final firebaseAuthStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

class OtpChallenge {
  final String verificationId;
  final int? resendToken;
  final bool autoVerified;

  const OtpChallenge({
    required this.verificationId,
    this.resendToken,
    this.autoVerified = false,
  });
}

// ── Auth Service ──

class AuthService {
  static const _otpVerifierAppName = 'hydrotrack-otp-verifier';
  static const _otpTimeout = Duration(seconds: 60);
  static Future<FirebaseAuth>? _otpAuthFuture;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  // Explicitly provide the web client ID from google-services.json (client_type: 3)
  // This is required when the SHA-1 Android OAuth client is missing from the config.
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId:
        '666120722110-vn6att23q0as4nfjae4keiavqrv4ghvi.apps.googleusercontent.com',
  );

  /// The currently signed-in Firebase user, or null.
  User? get currentUser => _auth.currentUser;

  // ─────────────────────────────────────────────
  // Google Sign-In
  // ─────────────────────────────────────────────

  /// Initiates Google Sign-In and authenticates with Firebase.
  /// Returns the [UserCredential] on success, or throws on failure.
  Future<UserCredential> signInWithGoogle() async {
    // 1. Trigger the Google Sign-In flow (native UI)
    final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

    if (googleUser == null) {
      // User cancelled the sign-in
      throw FirebaseAuthException(
        code: 'sign-in-cancelled',
        message: 'Google Sign-In was cancelled by the user.',
      );
    }

    // 2. Obtain the auth details from the Google account
    final GoogleSignInAuthentication googleAuth =
        await googleUser.authentication;

    // 3. Create a Firebase credential from the Google tokens
    final OAuthCredential credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    // 4. Sign in to Firebase with the Google credential
    return await _auth.signInWithCredential(credential);
  }

  // ─────────────────────────────────────────────
  // Email / Password Auth
  // ─────────────────────────────────────────────

  /// Sign in with email and password.
  Future<UserCredential> signInWithEmail(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  /// Create a new account with email and password.
  Future<UserCredential> signUpWithEmail(String email, String password) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  /// Sends a Firebase password reset email to the given address.
  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // ─────────────────────────────────────────────
  // Sign Out
  // ─────────────────────────────────────────────

  /// Signs out of both Firebase and Google.
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  // ─────────────────────────────────────────────
  // OTP (Forgot Password flow)
  // ─────────────────────────────────────────────

  /// Sends an SMS OTP using Firebase Phone Auth and returns challenge metadata.
  Future<OtpChallenge> sendOtp(
    String mobileNumber, {
    int? forceResendingToken,
  }) async {
    final phoneNumber = _normalizePhoneNumber(mobileNumber);
    final otpAuth = await _getOtpAuth();
    final completer = Completer<OtpChallenge>();

    await otpAuth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      timeout: _otpTimeout,
      forceResendingToken: forceResendingToken,
      verificationCompleted: (credential) async {
        try {
          await otpAuth.signInWithCredential(credential);
          await otpAuth.signOut();
          if (!completer.isCompleted) {
            completer.complete(
              const OtpChallenge(verificationId: '', autoVerified: true),
            );
          }
        } on FirebaseAuthException catch (e) {
          if (!completer.isCompleted) {
            completer.completeError(e);
          }
        }
      },
      verificationFailed: (e) {
        if (!completer.isCompleted) {
          completer.completeError(e);
        }
      },
      codeSent: (verificationId, resendToken) {
        if (!completer.isCompleted) {
          completer.complete(
            OtpChallenge(
              verificationId: verificationId,
              resendToken: resendToken,
            ),
          );
        }
      },
      codeAutoRetrievalTimeout: (verificationId) {
        if (!completer.isCompleted) {
          completer.complete(
            OtpChallenge(
              verificationId: verificationId,
              resendToken: forceResendingToken,
            ),
          );
        }
      },
    );

    return completer.future;
  }

  /// Verifies the OTP against Firebase by exchanging [verificationId] + [otp].
  Future<void> verifyOtp({
    required String verificationId,
    required String otp,
  }) async {
    final trimmedOtp = otp.trim();
    if (verificationId.trim().isEmpty) {
      throw FirebaseAuthException(
        code: 'missing-verification-id',
        message: 'Session expired. Please request a new code.',
      );
    }
    if (trimmedOtp.length < 4) {
      throw FirebaseAuthException(
        code: 'invalid-verification-code',
        message: 'Please enter a valid verification code.',
      );
    }

    final otpAuth = await _getOtpAuth();
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: trimmedOtp,
    );
    await otpAuth.signInWithCredential(credential);
    await otpAuth.signOut();
  }

  String otpErrorMessage(Object error) {
    if (error is! FirebaseAuthException) {
      return 'Unable to process OTP right now. Please try again.';
    }

    switch (error.code) {
      case 'invalid-phone-number':
        return 'Enter a valid phone number in international format (e.g. +14155552671).';
      case 'invalid-verification-code':
        return 'Incorrect code. Please try again.';
      case 'session-expired':
      case 'missing-verification-id':
        return 'Code expired. Please request a new OTP.';
      case 'quota-exceeded':
        return 'SMS quota reached. Try again later.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait and try again.';
      case 'network-request-failed':
        return 'Network error. Check your connection and retry.';
      default:
        return error.message ?? 'OTP verification failed. Please try again.';
    }
  }

  String passwordResetErrorMessage(Object error) {
    if (error is! FirebaseAuthException) {
      return 'Unable to send reset email right now. Please try again.';
    }

    switch (error.code) {
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'network-request-failed':
        return 'Network error. Check your connection and retry.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait and try again.';
      default:
        return error.message ?? 'Could not send password reset email.';
    }
  }

  Future<FirebaseAuth> _getOtpAuth() {
    _otpAuthFuture ??= _initializeOtpAuth();
    return _otpAuthFuture!;
  }

  Future<FirebaseAuth> _initializeOtpAuth() async {
    FirebaseApp? otpApp;
    for (final app in Firebase.apps) {
      if (app.name == _otpVerifierAppName) {
        otpApp = app;
        break;
      }
    }

    otpApp ??= await Firebase.initializeApp(
      name: _otpVerifierAppName,
      options: Firebase.app().options,
    );

    return FirebaseAuth.instanceFor(app: otpApp);
  }

  String _normalizePhoneNumber(String input) {
    final sanitized = input.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(sanitized)) {
      throw FirebaseAuthException(
        code: 'invalid-phone-number',
        message: 'Phone number must be in E.164 format.',
      );
    }
    return sanitized;
  }
}
