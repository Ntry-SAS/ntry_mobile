import 'package:cloud_firestore/cloud_firestore.dart';

class AccessLog {
  final String id;
  final String lockId;
  final String lockName;
  final String userId;
  final String userName;
  final String accessType; // 'unlock', 'lock', 'failed_attempt', etc.
  final DateTime timestamp;
  final String? details; // Optional details about the access
  final bool success;

  AccessLog({
    required this.id,
    required this.lockId,
    required this.lockName,
    required this.userId,
    required this.userName,
    required this.accessType,
    required this.timestamp,
    required this.success,
    this.details,
  });

  factory AccessLog.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return AccessLog(
      id: doc.id,
      lockId: data['lock_id'] as String,
      lockName: data['lock_name'] as String? ?? 'Unknown',
      userId: data['user_id'] as String,
      userName: data['user_name'] as String? ?? 'Unknown',
      accessType: data['access_type'] as String,
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      success: data['success'] as bool? ?? true,
      details: data['details'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'lock_id': lockId,
        'lock_name': lockName,
        'user_id': userId,
        'user_name': userName,
        'access_type': accessType,
        'timestamp': Timestamp.fromDate(timestamp),
        'success': success,
        if (details != null) 'details': details,
      };
}

class AccessLogHelper {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Log an access event for a specific lock.
  Future<void> logAccess({
    required String lockId,
    required String lockName,
    required String userId,
    required String userName,
    required String accessType,
    required bool success,
    String? details,
  }) =>
      _firestore.collection('access_logs').add({
        'lock_id': lockId,
        'lock_name': lockName,
        'user_id': userId,
        'user_name': userName,
        'access_type': accessType,
        'timestamp': FieldValue.serverTimestamp(),
        'success': success,
        if (details != null) 'details': details,
      });

  /// Stream all access logs for a specific lock, ordered by most recent first.
  /// Limit to [limit] entries (default 100) to avoid overwhelming the UI.
  Stream<QuerySnapshot<Map<String, dynamic>>> streamByLock(
    String lockId, {
    int limit = 100,
  }) =>
      _firestore
          .collection('access_logs')
          .where('lock_id', isEqualTo: lockId)
          .limit(limit)
          .snapshots();

  /// Stream all access logs for an organization (all locks).
  /// Limited to [limit] entries to prevent overwhelming admins.
  /// Defaults to 50 to protect against thousands of daily entries.
  Stream<QuerySnapshot<Map<String, dynamic>>> streamByOrg(
    String org, {
    int limit = 50,
  }) =>
      _firestore
          .collection('access_logs')
          .where('organization', isEqualTo: org)
          .limit(limit)
          .snapshots();

  /// One-time fetch of access logs for a specific lock.
  Future<QuerySnapshot<Map<String, dynamic>>> getByLock(
    String lockId, {
    int limit = 100,
  }) =>
      _firestore
          .collection('access_logs')
          .where('lock_id', isEqualTo: lockId)
          .limit(limit)
          .get();

  /// One-time fetch of access logs for a specific lock within a date range.
  Future<QuerySnapshot<Map<String, dynamic>>> getByLockAndDateRange(
    String lockId, {
    required DateTime startDate,
    required DateTime endDate,
  }) =>
      _firestore
          .collection('access_logs')
          .where('lock_id', isEqualTo: lockId)
          .where('timestamp', isGreaterThanOrEqualTo: startDate)
          .where('timestamp', isLessThanOrEqualTo: endDate)
          .get();

  /// One-time fetch of access logs for a specific lock and user.
  Future<QuerySnapshot<Map<String, dynamic>>> getByLockAndUser(
    String lockId,
    String userId, {
    int limit = 50,
  }) =>
      _firestore
          .collection('access_logs')
          .where('lock_id', isEqualTo: lockId)
          .where('user_id', isEqualTo: userId)
          .limit(limit)
          .get();

  /// Count failed access attempts for a lock in the last [minutes] minutes.
  Future<int> getRecentFailedAttempts(
    String lockId, {
    int minutes = 60,
  }) async {
    final cutoff = DateTime.now().subtract(Duration(minutes: minutes));
    final result = await _firestore
        .collection('access_logs')
        .where('lock_id', isEqualTo: lockId)
        .where('access_type', isEqualTo: 'failed_attempt')
        .where('success', isEqualTo: false)
        .where('timestamp', isGreaterThan: cutoff)
        .count()
        .get();
    return result.count ?? 0;
  }

  /// Add dummy data to the access logs collection for demo/testing purposes.
  Future<void> addDummyData(String lockId, String lockName) async {
    final now = DateTime.now();
    final dummyLogs = [
      {
        'lock_id': lockId,
        'lock_name': lockName,
        'user_id': 'user-1',
        'user_name': 'Eli Manning',
        'access_type': 'unlock',
        'timestamp': Timestamp.fromDate(now.subtract(const Duration(minutes: 5))),
        'success': true,
      },
      {
        'lock_id': lockId,
        'lock_name': lockName,
        'user_id': 'guest-123',
        'user_name': 'Guest - Sarah',
        'access_type': 'guest_access',
        'timestamp': Timestamp.fromDate(now.subtract(const Duration(minutes: 25))),
        'success': true,
        'details': 'Via QR code',
      },
      {
        'lock_id': lockId,
        'lock_name': lockName,
        'user_id': 'user-1',
        'user_name': 'Eli Manning',
        'access_type': 'unlock',
        'timestamp': Timestamp.fromDate(now.subtract(const Duration(hours: 1))),
        'success': true,
      },
      {
        'lock_id': lockId,
        'lock_name': lockName,
        'user_id': 'unknown-device',
        'user_name': 'Unknown Device',
        'access_type': 'failed_attempt',
        'timestamp': Timestamp.fromDate(now.subtract(const Duration(hours: 2))),
        'success': false,
        'details': 'Invalid credentials',
      },
      {
        'lock_id': lockId,
        'lock_name': lockName,
        'user_id': 'user-2',
        'user_name': 'John Resident',
        'access_type': 'unlock',
        'timestamp': Timestamp.fromDate(now.subtract(const Duration(hours: 3))),
        'success': true,
      },
      {
        'lock_id': lockId,
        'lock_name': lockName,
        'user_id': 'guest-456',
        'user_name': 'Guest - Mike',
        'access_type': 'guest_access',
        'timestamp': Timestamp.fromDate(now.subtract(const Duration(hours: 4))),
        'success': true,
      },
      {
        'lock_id': lockId,
        'lock_name': lockName,
        'user_id': 'user-1',
        'user_name': 'Eli Manning',
        'access_type': 'lock',
        'timestamp': Timestamp.fromDate(now.subtract(const Duration(hours: 5))),
        'success': true,
      },
    ];

    for (final log in dummyLogs) {
      await _firestore.collection('access_logs').add(log);
    }
  }
}
