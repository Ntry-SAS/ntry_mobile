import 'package:cloud_firestore/cloud_firestore.dart';

class DBHelper {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> createGuest({
    required String lockId,
    required String name,
    required String initTime,
    required String passkey,
  }) async {
      await _firestore
          .collection('locks')
          .doc(lockId)
          .collection('guests')
          .add({
        'name': name,
        'initTime': initTime,
        'passkey': passkey,
      });
  }
}