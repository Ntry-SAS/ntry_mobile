import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class Biometrics {
  static final LocalAuthentication _auth = LocalAuthentication();

  /// Prompts biometric authentication with PIN fallback.
  static Future<bool> authenticate({
    String reason = 'Please authenticate to continue',
  }) async {
    try {
      // Check if device supports authentication
      final bool isSupported = await _auth.isDeviceSupported();
      final bool canCheckBiometrics = await _auth.canCheckBiometrics;

      if (!isSupported && !canCheckBiometrics) {
        return false;
      }

      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: false, // Allows device PIN fallback
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );
    } on PlatformException {
      return false;
    }
  }
}