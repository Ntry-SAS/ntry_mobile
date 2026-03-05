import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:ntry_mobile/database/access_log_helper.dart';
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

  Future<QuerySnapshot<Map<String, dynamic>>> getByIds(List<String> lockIds) {
    if (lockIds.isEmpty) {
      return _firestore
          .collection('locks')
          .where(FieldPath.documentId, whereIn: ['__none__'])
          .get();
    }

    return _firestore
        .collection('locks')
        .where(FieldPath.documentId, whereIn: lockIds)
        .get();
  }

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
  Future<void> relock(String lockId) =>
      _firestore.collection('locks').doc(lockId).set(
        {
          'unlocked': false,
          'status': 'locked',
        },
        SetOptions(merge: true),
      );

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
      return maxDuration;
    } catch (e) {
      return null;
    }
  }

  /// Log an unlock event to the access log.
  /// This should be called whenever a lock is successfully unlocked.
  Future<void> logUnlock({
    required String lockId,
    required String lockName,
    required String userId,
    required String userName,
    String? details,
  }) async {
    final accessLogHelper = AccessLogHelper();
    await accessLogHelper.logAccess(
      lockId: lockId,
      lockName: lockName,
      userId: userId,
      userName: userName,
      accessType: 'unlock',
      success: true,
      details: details,
    );
  }

  /// Log a lock event to the access log.
  /// This should be called whenever a lock is successfully locked.
  Future<void> logLock({
    required String lockId,
    required String lockName,
    required String userId,
    required String userName,
  }) async {
    final accessLogHelper = AccessLogHelper();
    await accessLogHelper.logAccess(
      lockId: lockId,
      lockName: lockName,
      userId: userId,
      userName: userName,
      accessType: 'lock',
      success: true,
    );
  }

  /// Log a failed access attempt.
  /// This should be called when an unauthorized access attempt is made.
  Future<void> logFailedAttempt({
    required String lockId,
    required String lockName,
    required String userId,
    required String userName,
    String? details,
  }) async {
    final accessLogHelper = AccessLogHelper();
    await accessLogHelper.logAccess(
      lockId: lockId,
      lockName: lockName,
      userId: userId,
      userName: userName,
      accessType: 'failed_attempt',
      success: false,
      details: details,
    );
  }

  /// Log a guest access event.
  /// This should be called when a guest successfully accesses the lock.
  Future<void> logGuestAccess({
    required String lockId,
    required String lockName,
    required String guestId,
    required String guestName,
    String? details,
  }) async {
    final accessLogHelper = AccessLogHelper();
    await accessLogHelper.logAccess(
      lockId: lockId,
      lockName: lockName,
      userId: guestId,
      userName: guestName,
      accessType: 'guest_access',
      success: true,
      details: details,
    );
  }
}
