import 'package:cloud_firestore/cloud_firestore.dart';

class PasskeyHelper {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Returns the lockId (roomId) if passkey exists.
  /// Returns null if it does not exist.
  Future<String?> getLockIdFromPasskey(String passkey) async {
    try {
      // print("checking passkey");

      final query = await _firestore
          .collection('passkeys')
          .where('passkey', isEqualTo: passkey)
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        // print("could not find passkey");
        return null;
      }

      final data = query.docs.first.data();
      // print(data['lockId']);

      return data['lockId'] as String?;
    } catch (e) {
      // print('Error checking passkey: $e');
      return null;
    }
  }

  Future<void> revokeGuestPass(String passId) async {
    await _firestore
      .collection('passkeys')
      .doc(passId)
      .update({
        'revoked': true,
      });
  }

  /// Returns the lockId and expiresAt (if exists) if passkey exists.
  Future<({String lockId, DateTime? expiresAt})?> getLockIdAndExpiry(
      String passkey) async {
    try {
      final query = await _firestore
          .collection('passkeys')
          .where('passkey', isEqualTo: passkey)
          .limit(1)
          .get();

      if (query.docs.isEmpty) return null;

      final data = query.docs.first.data();
      final lockId = data['lockId'] as String?;
      if (lockId == null) return null;

      // expiresAt is optional — old passes that predate this field return null,
      // and the QR screen will treat them as non-expiring.
      final raw = data['expiresAt'];
      final expiresAt = raw is Timestamp ? raw.toDate() : null;

      return (lockId: lockId, expiresAt: expiresAt);
    } catch (e) {
      return null;
    }
  }
}
