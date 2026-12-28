import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rider_app/core/network/delivery_api_exception.dart';

/// Abstraction for Firebase Phone Auth on the Flutter client.
/// Flow in delivery-app-api.json:
/// "Verify phone via Firebase Phone Auth on Flutter client ->
///  call POST /api/delivery/auth/verify-otp with Firebase idToken"
abstract class PhoneAuthService {
  Future<void> sendOtp(String phoneE164);
  Future<String> verifyOtpAndGetIdToken(String smsCode);
}

/// Real Firebase Phone Auth implementation.
/// Exchanges the SMS code via [FirebaseAuth.instance.signInWithCredential]
/// and returns the Firebase ID token, which is then sent to
/// POST /api/delivery/auth/verify-otp.
class FirebasePhoneAuthService implements PhoneAuthService {
  String? _verificationId;

  @override
  Future<void> sendOtp(String phoneE164) async {
    final completer = Completer<void>();
    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: phoneE164,
      verificationCompleted: (credential) async {
        try {
          await FirebaseAuth.instance.signInWithCredential(credential);
          completer.complete();
        } catch (e) {
          debugPrint('FIREBASE_ERR: $e');
          completer.completeError(e);
        }
      },
      verificationFailed: (e) {
        debugPrint('FIREBASE_ERR: $e');
        completer.completeError(e);
      },
      codeSent: (verificationId, _) {
        _verificationId = verificationId;
        completer.complete();
      },
      codeAutoRetrievalTimeout: (verificationId) => _verificationId = verificationId,
      timeout: const Duration(seconds: 30),
    );
    return completer.future;
  }

  @override
  Future<String> verifyOtpAndGetIdToken(String smsCode) async {
    final verificationId = _verificationId;
    if (verificationId == null || verificationId.isEmpty) {
      throw const DeliveryApiException(
        statusCode: 400,
        code: 'MISSING_VERIFICATION_ID',
        message: 'OTP was not sent. Request OTP first.',
      );
    }
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      final userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);
      final user = userCredential.user;
      if (user == null) {
        throw const DeliveryApiException(
          statusCode: 401,
          code: 'SIGN_IN_FAILED',
          message: 'Firebase sign-in returned no user.',
        );
      }
      final idToken = await user.getIdToken();
      if (idToken == null || idToken.isEmpty) {
        throw const DeliveryApiException(
          statusCode: 401,
          code: 'MISSING_ID_TOKEN',
          message: 'Firebase ID token is empty.',
        );
      }
      return idToken;
    } catch (e) {
      // 1. Firebase signInWithCredential ke catch block mein:
      debugPrint('FIREBASE_ERR: $e');
      rethrow;
    }
  }
}

/// Default dev/fallback implementation used until Firebase config files
/// (google-services.json / GoogleService-Info.plist) are supplied.
/// Can be overridden via [phoneAuthServiceProvider] with a real FirebaseAuth
/// adapter or a test double.
class DevPhoneAuthService implements PhoneAuthService {
  String _lastPhone = '';

  @override
  Future<void> sendOtp(String phoneE164) async {
    _lastPhone = phoneE164;
  }

  @override
  Future<String> verifyOtpAndGetIdToken(String smsCode) async {
    if (smsCode.length != 6 || smsCode == '000000') {
      throw const DeliveryApiException(
        statusCode: 401,
        code: 'INVALID_OTP',
        message: 'Invalid OTP code entered. Please try again.',
      );
    }
    return 'firebase-dev-idtoken-${_lastPhone.replaceAll('+', '')}-$smsCode';
  }
}

final phoneAuthServiceProvider = Provider<PhoneAuthService>(
  (ref) => FirebasePhoneAuthService(),
);
