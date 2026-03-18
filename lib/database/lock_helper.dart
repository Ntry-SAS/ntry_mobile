import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ntry_mobile/database/access_log_helper.dart';

class LockHelper {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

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

  /// Logs the unlock attempt immediately, then enqueues the command for the
  /// M5Stack. Returns the logId so the caller can listen for status updates.
  /// The log entry is created first (status: "pending") so there is always
  /// an audit record. If the pendingCommand write fails the log is updated
  /// to "failed" before rethrowing.
  Future<String> addUnlockToPending(
    String lockId,
    String userId,
    String lockName,
    String userName,
  ) async {
    final logRef = await _firestore.collection('access_logs').add({
      'lock_id': lockId,
      'lock_name': lockName,
      'user_id': userId,
      'user_name': userName,
      'access_type': 'unlock',
      'timestamp': FieldValue.serverTimestamp(),
      'status': 'pending',
    });

    try {
      await _firestore
          .collection('locks')
          .doc(lockId)
          .collection('pendingCommands')
          .add({
            'command': 'unlock',
            'requestedBy': userId,
            'type': 'resident',
            'requestedAt': FieldValue.serverTimestamp(),
            'status': 'pending',
            'logId': logRef.id,
          });
    } catch (e) {
      await logRef.update({'status': 'failed'});
      rethrow;
    }

    return logRef.id;
  }

  /// Stream a single access log document — used to observe M5Stack execution.
  Stream<DocumentSnapshot<Map<String, dynamic>>> streamLog(String logId) =>
      _firestore.collection('access_logs').doc(logId).snapshots();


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
      details: details,
    );
  }
}
