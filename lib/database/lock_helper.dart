import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:ntry_mobile/providers/user_provider.dart';

class LockHelper {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseDatabase _rtdb = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: 'https://ntry-3b9b6-default-rtdb.firebaseio.com/',
  );

  /// Stream a single lock document in real time.
  Stream<DocumentSnapshot<Map<String, dynamic>>> stream(String lockId) =>
      _firestore.collection('locks').doc(lockId).snapshots();

  /// One-time fetch of all locks belonging to [org].
  Future<QuerySnapshot<Map<String, dynamic>>> getByOrg(String org) => _firestore
      .collection('locks')
      .where('organization', isEqualTo: org)
      .get();

  /// Create a new lock document and return its reference.
  Future<DocumentReference<Map<String, dynamic>>> create(
    Map<String, dynamic> data,
  ) => _firestore.collection('locks').add(data);

  /// Update fields on an existing lock document.
  Future<void> update(String lockId, Map<String, dynamic> data) =>
      _firestore.collection('locks').doc(lockId).update(data);

  /// Set the lock to the unlocked state.
  Future<void> unlock(String lockId) =>
      _firestore.collection('locks').doc(lockId).set({
        'unlocked': true,
        'last_unlocked': FieldValue.serverTimestamp(),
        'status': 'unlocked',
      }, SetOptions(merge: true));

  /// Writes a pending unlock entry to the Realtime Database so the M5Stack
  /// can listen for it in real time.
  /// Path: pending_unlocks/{lockId}/{userId}
  Future<void> addUnlockToPending(String lockId, String userId) async {
    final userName = userProviderInstance.displayName;
    await _rtdb.ref('pending_unlocks/$lockId').set({
      'requested_at': ServerValue.timestamp,
      // 'user_id': userId,
      'user_name': userName,
      'lock_id': lockId,
    });
  }


  /// Set the lock back to the locked state.
  Future<void> relock(String lockId) => _firestore
      .collection('locks')
      .doc(lockId)
      .set({'unlocked': false, 'status': 'locked'}, SetOptions(merge: true));

  Future<int?> getGuestPassMaxDuration(String lockId) async {
    final firestore = FirebaseFirestore.instance;
    try {
      final lockDoc = await firestore.collection('locks').doc(lockId).get();

      if (!lockDoc.exists) return null;

      final lockData = lockDoc.data();
      final locationId = lockData?['locationId'] as String?;

      if (locationId == null || locationId.isEmpty) return null;

      final locationDoc = await firestore
          .collection('locations')
          .doc(locationId)
          .get();

      if (!locationDoc.exists) return null;

      final locationData = locationDoc.data();
      final maxDuration = locationData?['guestPassMaxDurationHours'] as int?;
      // print("maxDuration: $maxDuration");
      return maxDuration;
    } catch (e) {
      return null;
    }
  }

  // Future<Map<String, dynamic>?> findGuestByPasskey(String passkey) async {
    // try {
      // print("Searching for passkey: $passkey");

      //   try {
      //     final query = await FirebaseFirestore.instance
      //       .collectionGroup('guests')
      //       .where('passkey', isEqualTo: passkey)
      //       .limit(1)
      //       .get();
      //   } catch (e) {
      //     print("Error: $e");
      //   }

        // if (query.docs.isEmpty) {
        //   print("could not find lock");
        //   return null;
        // }

        // final doc = query.docs.first;

        // print("Found guest in lock: ${doc.reference.parent.parent?.id}");

        // return {
        //   'lockId': doc.reference.parent.parent?.id,
        //   'guestId': doc.id,
        //   'data': doc.data(),
        // };


      // print("Docs found: ${query.docs.length}");
    // } catch (e) {
    //   return null;
    // }
//     try {
//   print("Before query");

//   final query = await FirebaseFirestore.instance
//       .collectionGroup('guests')
//       .where('passkey', isEqualTo: passkey)
//       .limit(1)
//       .get();

//   print("After query");
//   print("Docs found: ${query.docs.length}");
// } catch (e) {
//   print("ERROR: $e");
// }
  
//   }
}
