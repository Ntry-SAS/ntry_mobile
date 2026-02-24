import 'package:cloud_firestore/cloud_firestore.dart';

class LockHelper {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Stream a single lock document in real time.
  Stream<DocumentSnapshot<Map<String, dynamic>>> stream(String lockId) =>
      _firestore.collection('locks').doc(lockId).snapshots();

  /// One-time fetch of all locks belonging to [org].
  Future<QuerySnapshot<Map<String, dynamic>>> getByOrg(String org) =>
      _firestore
          .collection('locks')
          .where('organization', isEqualTo: org)
          .get();

  /// Create a new lock document and return its reference.
  Future<DocumentReference<Map<String, dynamic>>> create(
    Map<String, dynamic> data,
  ) =>
      _firestore.collection('locks').add(data);

  /// Update fields on an existing lock document.
  Future<void> update(String lockId, Map<String, dynamic> data) =>
      _firestore.collection('locks').doc(lockId).update(data);

  /// Set the lock to the unlocked state.
  Future<void> unlock(String lockId) =>
      _firestore.collection('locks').doc(lockId).set(
        {
          'unlocked': true,
          'last_unlocked': FieldValue.serverTimestamp(),
          'status': 'unlocked',
        },
        SetOptions(merge: true),
      );

  /// Set the lock back to the locked state.
  Future<void> relock(String lockId) =>
      _firestore.collection('locks').doc(lockId).set(
        {
          'unlocked': false,
          'status': 'locked',
        },
        SetOptions(merge: true),
      );
}
