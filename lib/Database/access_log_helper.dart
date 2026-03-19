import 'package:cloud_firestore/cloud_firestore.dart';

class AccessLog {
  final String id;
  final String lockId;
  final String userId;
  final String? visitorName;
  final String method; // BLE, manual, QR, admin_override
  final String status; // granted, denied
  final String? deniedReason; // expired, revoked, not_found, lockdown
  final DateTime timestamp;
  final String? details; // Optional details about the access

  AccessLog({
    required this.id,
    required this.lockId,
    required this.userId,
    required this.method,
    required this.status,
    required this.timestamp,
    this.visitorName,
    this.deniedReason,
    this.details,
  });

  factory AccessLog.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return AccessLog(
      id: doc.id,
      lockId: data['lock_id'] as String,
      userId: data['user_id'] as String,
      visitorName: data['visitor_name'] as String?,
      method: data['method'] as String? ?? 'manual',
      status: data['status'] as String? ?? 'granted',
      deniedReason: data['denied_reason'] as String?,
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      details: data['details'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'lock_id': lockId,
        'user_id': userId,
        'visitor_name': visitorName,
        'method': method,
        'status': status,
        'denied_reason': deniedReason,
        'timestamp': Timestamp.fromDate(timestamp),
        if (details != null) 'details': details,
      };
}

class AccessLogHelper {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Log an access event for a specific lock.
  Future<void> logAccess({
    required String lockId,
    required String userId,
    required String method,
    required String status,
    String? visitorName,
    String? deniedReason,
    String? details,
  }) =>
      _firestore.collection('access_logs').add({
        'lock_id': lockId,
        'user_id': userId,
        'visitor_name': visitorName,
        'method': method,
        'status': status,
        'denied_reason': deniedReason,
        'timestamp': FieldValue.serverTimestamp(),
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
      .where('status', isEqualTo: 'denied')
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
        'user_id': 'user-1',
        'visitor_name': null,
        'method': 'manual',
        'status': 'granted',
        'denied_reason': null,
        'timestamp': Timestamp.fromDate(now.subtract(const Duration(minutes: 5))),
      },
      {
        'lock_id': lockId,
        'user_id': 'guest-123',
        'visitor_name': 'Guest - Sarah',
        'method': 'QR',
        'status': 'granted',
        'denied_reason': null,
        'timestamp': Timestamp.fromDate(now.subtract(const Duration(minutes: 25))),
        'details': 'Via QR code',
      },
      {
        'lock_id': lockId,
        'user_id': 'user-1',
        'visitor_name': null,
        'method': 'BLE',
        'status': 'granted',
        'denied_reason': null,
        'timestamp': Timestamp.fromDate(now.subtract(const Duration(hours: 1))),
      },
      {
        'lock_id': lockId,
        'user_id': 'unknown-device',
        'visitor_name': null,
        'method': 'BLE',
        'status': 'denied',
        'denied_reason': 'not_found',
        'timestamp': Timestamp.fromDate(now.subtract(const Duration(hours: 2))),
        'details': 'Invalid credentials',
      },
      {
        'lock_id': lockId,
        'user_id': 'user-2',
        'visitor_name': null,
        'method': 'manual',
        'status': 'granted',
        'denied_reason': null,
        'timestamp': Timestamp.fromDate(now.subtract(const Duration(hours: 3))),
      },
      {
        'lock_id': lockId,
        'user_id': 'guest-456',
        'visitor_name': 'Guest - Mike',
        'method': 'QR',
        'status': 'granted',
        'denied_reason': null,
        'timestamp': Timestamp.fromDate(now.subtract(const Duration(hours: 4))),
      },
      {
        'lock_id': lockId,
        'user_id': 'user-1',
        'visitor_name': null,
        'method': 'admin_override',
        'status': 'denied',
        'denied_reason': 'lockdown',
        'timestamp': Timestamp.fromDate(now.subtract(const Duration(hours: 5))),
      },
    ];

    for (final log in dummyLogs) {
      await _firestore.collection('access_logs').add(log);
    }
  }
}
