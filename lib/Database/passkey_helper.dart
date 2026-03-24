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

  Future<Map<String, dynamic>?> validatePasskey(String passkey) async {
    try {
      final query = await _firestore
          .collection('passkeys')
          .where('passkey', isEqualTo: passkey)
          .limit(1)
          .get();

      if (query.docs.isEmpty) return null;

      final doc = query.docs.first;
      final data = doc.data();

      final Timestamp? expTimestamp = data['expTime'];
      if (expTimestamp == null) return null;

      final DateTime endTime = expTimestamp.toDate();

      final bool revoked = data['revoked'] ?? false;

      if (revoked) return null;

      if (DateTime.now().isAfter(endTime)) return null;

      final result = Map<String, dynamic>.from(data);
      result['docId'] = doc.id;
      return result;
    } catch (e) {
      return null;
    }
  }
}
