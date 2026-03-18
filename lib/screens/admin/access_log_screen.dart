import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ntry_mobile/auth/auth_service.dart';
import 'package:ntry_mobile/database/access_log_helper.dart';
import 'package:ntry_mobile/database/lock_helper.dart';

class AccessLogScreen extends StatefulWidget {
  final String? lockId;

  const AccessLogScreen({super.key, this.lockId});

  @override
  State<AccessLogScreen> createState() => _AccessLogScreenState();
}

class _AccessLogScreenState extends State<AccessLogScreen> {
  late final LockHelper _lockHelper;
  late final AccessLogHelper _accessLogHelper;
  late Future<QuerySnapshot<Map<String, dynamic>>> _locksFuture;
  String? _selectedLockId;

  @override
  void initState() {
    super.initState();
    _lockHelper = LockHelper();
    _accessLogHelper = AccessLogHelper();
    _selectedLockId = widget.lockId;
    _locksFuture = _fetchLocks();
  }

  Future<QuerySnapshot<Map<String, dynamic>>> _fetchLocks() async {
    if (widget.lockId != null) {
      return _lockHelper.getByIds([widget.lockId!]);
    }
    final org = authServiceInstance.organization ?? '';
    return _lockHelper.getByOrg(org);
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final dateToCheck = DateTime(dateTime.year, dateTime.month, dateTime.day);

    final monthName = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ][dateTime.month];

    final hour = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';
    final time = '$hour:${dateTime.minute.toString().padLeft(2, '0')} $period';

    if (dateToCheck == today) {
      return 'Today, $time';
    } else if (dateToCheck == yesterday) {
      return 'Yesterday, $time';
    } else {
      return '$monthName ${dateTime.day}, $time';
    }
  }

  Color _getAccessTypeColor(
    String method,
    String status,
    ColorScheme colors,
  ) {
    if (status == 'failed') return colors.error;
    switch (method) {
      case 'manual':
        return colors.primary;
      case 'BLE':
        return colors.primary;
      case 'QR':
        return colors.tertiary;
      case 'admin_override':
        return colors.secondary;
      default:
        return colors.onSurfaceVariant;
    }
  }

  String _getAccessTypeLabel(String method) {
    switch (method) {
      case 'manual':
        return 'Manual';
      case 'BLE':
        return 'BLE';
      case 'QR':
        return 'QR';
      case 'admin_override':
        return 'Admin Override';
      default:
        return method.replaceAll('_', ' ');
    }
  }

  IconData _getAccessTypeIcon(String method, String status) {
    if (status == 'failed') return Icons.lock_clock;
    switch (method) {
      case 'manual':
        return Icons.lock_open;
      case 'BLE':
        return Icons.bluetooth;
      case 'QR':
        return Icons.qr_code;
      case 'admin_override':
        return Icons.admin_panel_settings;
      default:
        return Icons.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Access Log'),
      ),
      body: FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
        future: _locksFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error loading locks: ${snapshot.error}'),
            );
          }

          final locks = snapshot.data?.docs ?? [];
          if (locks.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock_outline, size: 64, color: colors.outline),
                  const SizedBox(height: 16),
                  Text(
                    'No locks found',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            );
          }

          if (_selectedLockId == null && locks.isNotEmpty) {
            _selectedLockId = locks.first.id;
          }

          final isLockSpecific = widget.lockId != null;

          return Column(
            children: [
              if (!isLockSpecific) ...[
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: _selectedLockId,
                    onChanged: (value) => setState(() {
                      _selectedLockId = value;
                    }),
                    items: locks
                        .map(
                          (lock) => DropdownMenuItem<String>(
                            value: lock.id,
                            child: Text(lock['name'] ?? 'Unknown Lock'),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const Divider(height: 1),
              ],

              // Access log stream
              Expanded(
                child: _selectedLockId != null
                    ? _buildAccessLogStream(_selectedLockId!, colors)
                    : const Center(child: Text('Select a lock to view logs')),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAccessLogStream(String lockId, ColorScheme colors) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _accessLogHelper.streamByLock(lockId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('Error loading logs: ${snapshot.error}'),
          );
        }

        var logs = snapshot.data?.docs ?? [];
        // Sort by timestamp descending on client side
        logs = List.from(logs)
          ..sort((a, b) {
            final timeA = (a['timestamp'] as Timestamp?)?.toDate() ?? DateTime.fromMicrosecondsSinceEpoch(0);
            final timeB = (b['timestamp'] as Timestamp?)?.toDate() ?? DateTime.fromMicrosecondsSinceEpoch(0);
            return timeB.compareTo(timeA); // descending
          });

        if (logs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.history_outlined,
                  size: 64,
                  color: colors.outline,
                ),
                const SizedBox(height: 16),
                Text(
                  'No access logs yet',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          itemCount: logs.length,
          itemBuilder: (context, index) {
            final log = logs[index];
            final accessLog = AccessLog.fromFirestore(log);

            return _buildLogTile(
              accessLog,
              colors,
            );
          },
        );
      },
    );
  }

  Widget _buildLogTile(AccessLog log, ColorScheme colors) {
    final color = _getAccessTypeColor(log.method, log.status, colors);
    final label = _getAccessTypeLabel(log.method);
    final icon = _getAccessTypeIcon(log.method, log.status);
    final formattedTime = _formatDateTime(log.timestamp);

    final statusLabel = switch (log.status) {
      'executed' => 'Granted',
      'failed' => 'Denied',
      'pending' => 'Pending',
      _ => log.status,
    };
    final statusColor = switch (log.status) {
      'executed' => colors.primary,
      'failed' => colors.error,
      _ => colors.outline,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.outline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),

              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          log.visitorName ?? 'Resident',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          label,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          formattedTime,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          statusLabel,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                    if (log.details != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        log.details!,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: colors.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}