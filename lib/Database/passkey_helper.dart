import 'package:cloud_firestore/cloud_firestore.dart';

class PasskeyHelper {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Returns the lockId (roomId) if passkey exists.
  /// Returns null if it does not exist.
  Future<String?> getLockIdFromPasskey(String passkey) async {
    try {
      print("checking passkey");
      final doc = await _firestore
          .collection('passkeys')
          .doc(passkey)
          .get();

      if (!doc.exists) {
        print("could not find passkey");
        return null;
      }

      final data = doc.data();
      print(data?['lockId'] as String?);
      return data?['lockId'] as String?;
    } catch (e) {
      print('Error checking passkey: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> validatePasskey(String passkey) async {
    try {
      final doc =
          await _firestore.collection('passkeys').doc(passkey).get();

      if (!doc.exists) return null;

      final data = doc.data()!;

      final Timestamp endTimestamp = data['endTime'];
      final DateTime endTime = endTimestamp.toDate();

      final bool revoked = data['revoked'] ?? false;

      if (revoked) return null;

      if (DateTime.now().isAfter(endTime)) return null;

      return data;
    } catch (e) {
      return null;
    }
  }
}