import 'dart:math' show max;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ntry_mobile/auth/auth_service.dart';
import 'package:ntry_mobile/database/access_log_helper.dart';
import 'package:ntry_mobile/Database/location_helper.dart';
import 'package:ntry_mobile/Database/lock_helper.dart';
import 'package:ntry_mobile/Database/user_helper.dart';

// ── Screen ─────────────────────────────────────────────────────────────────────

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _approvedStream;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _pendingStream;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _locksStream;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _locationsStream;

  @override
  void initState() {
    super.initState();
    final org = authServiceInstance.organization ?? '';
    _approvedStream =
        UserHelper().streamUsersByOrg(org, approvalStatus: 'approved');
    _pendingStream =
        UserHelper().streamUsersByOrg(org, approvalStatus: 'pending');
    _locksStream = LockHelper().streamByOrg(org);
    _locationsStream = LocationHelper().streamByOrg(org);
  }

  void _navigate(BuildContext context, String route) {
    Navigator.of(context).pop();
    context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final firstName = authServiceInstance.firstName ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text(firstName.isEmpty ? 'Dashboard' : 'Hello, $firstName'),
      ),
      endDrawer: _AdminDrawer(onNavigate: (r) => _navigate(context, r)),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _locksStream,
        builder: (context, locksSnap) {
          final lockIds = (locksSnap.data?.docs ?? [])
              .map((d) => d.id)
              .toList();

          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                Text(
                  'Admin Dashboard',
                  style: GoogleFonts.inter(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _todayLabel(),
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                _LiveStatsRow(
                  approvedStream: _approvedStream,
                  pendingStream: _pendingStream,
                  locksStream: _locksStream,
                  locationsStream: _locationsStream,
                ),
                const SizedBox(height: 16),
                StreamBuilder<QuerySnapshot>(
                  stream: _pendingStream,
                  builder: (ctx, snap) {
                    final count = snap.data?.docs.length ?? 0;
                    if (count == 0) return const SizedBox.shrink();
                    return Column(
                      children: [
                        _PendingAlertCard(
                          count: count,
                          onTap: () =>
                              context.push('/admin-home/manage-users'),
                        ),
                        const SizedBox(height: 16),
                      ],
                    );
                  },
                ),
                if (lockIds.isNotEmpty) ...[
                  _AnalyticsSection(
                    key: ValueKey(lockIds.join(',')),
                    lockIds: lockIds,
                  ),
                  const SizedBox(height: 16),
                ],
                _NavCardsGrid(pendingStream: _pendingStream),
                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
    );
  }
}

String _todayLabel() {
  final now = DateTime.now();
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  const days = [
    'Sunday', 'Monday', 'Tuesday', 'Wednesday',
    'Thursday', 'Friday', 'Saturday',
  ];
  return '${days[now.weekday % 7]}, ${months[now.month - 1]} ${now.day}';
}

// ── Drawer ─────────────────────────────────────────────────────────────────────

class _AdminDrawer extends StatelessWidget {
  final void Function(String route) onNavigate;
  const _AdminDrawer({required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.group_outlined),
              title: const Text('Manage Users'),
              onTap: () => onNavigate('/admin-home/manage-users'),
            ),
            ListTile(
              leading: const Icon(Icons.account_circle_outlined),
              title: const Text('Profile'),
              onTap: () => onNavigate('/profile'),
            ),
            ListTile(
              leading: const Icon(Icons.lock_outline),
              title: const Text('Lock Management'),
              onTap: () => onNavigate('/admin-home/lock-management'),
            ),
            ListTile(
              leading: const Icon(Icons.location_on_outlined),
              title: const Text('Location Management'),
              onTap: () => onNavigate('/admin-home/location-management'),
            ),
            ListTile(
              leading: const Icon(Icons.history_outlined),
              title: const Text('Access Log'),
              onTap: () => onNavigate('/admin-home/access-log'),
            ),
            const Spacer(),
            ListTile(
              leading: Icon(
                Icons.logout,
                color: Theme.of(context).colorScheme.primaryContainer,
              ),
              title: Text(
                'Logout',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primaryContainer,
                ),
              ),
              onTap: () => authServiceInstance.signOut(),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Live Stats Row ─────────────────────────────────────────────────────────────

class _LiveStatsRow extends StatelessWidget {
  final Stream<QuerySnapshot<Map<String, dynamic>>> approvedStream;
  final Stream<QuerySnapshot<Map<String, dynamic>>> pendingStream;
  final Stream<QuerySnapshot<Map<String, dynamic>>> locksStream;
  final Stream<QuerySnapshot<Map<String, dynamic>>> locationsStream;

  const _LiveStatsRow({
    required this.approvedStream,
    required this.pendingStream,
    required this.locksStream,
    required this.locationsStream,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outline),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StreamStat(
            label: 'Users',
            stream: approvedStream,
            icon: Icons.people_outline,
          ),
          _VertDivider(),
          _StreamStat(
            label: 'Pending',
            stream: pendingStream,
            icon: Icons.pending_outlined,
            isAlert: true,
          ),
          _VertDivider(),
          _StreamStat(
            label: 'Locks',
            stream: locksStream,
            icon: Icons.lock_outline,
          ),
          _VertDivider(),
          _StreamStat(
            label: 'Locations',
            stream: locationsStream,
            icon: Icons.location_on_outlined,
          ),
        ],
      ),
    );
  }
}

class _VertDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      width: 1,
      color: Theme.of(context).colorScheme.outlineVariant,
    );
  }
}

class _StreamStat extends StatelessWidget {
  final String label;
  final Stream<QuerySnapshot<Map<String, dynamic>>> stream;
  final IconData icon;
  final bool isAlert;

  const _StreamStat({
    required this.label,
    required this.stream,
    required this.icon,
    this.isAlert = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (ctx, snap) {
        final count = snap.data?.docs.length ?? 0;
        final color =
            isAlert && count > 0 ? colors.error : colors.primary;
        return Column(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(height: 4),
            Text(
              '$count',
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        );
      },
    );
  }
}

// ── Pending Alert ──────────────────────────────────────────────────────────────

class _PendingAlertCard extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const _PendingAlertCard({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.errorContainer,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(
                Icons.notifications_outlined,
                color: colors.onErrorContainer,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '$count user${count == 1 ? '' : 's'} awaiting approval',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: colors.onErrorContainer,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 14,
                color: colors.onErrorContainer,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Analytics Section ──────────────────────────────────────────────────────────

class _AnalyticsSection extends StatefulWidget {
  final List<String> lockIds;
  const _AnalyticsSection({required this.lockIds, super.key});

  @override
  State<_AnalyticsSection> createState() => _AnalyticsSectionState();
}

class _AnalyticsSectionState extends State<_AnalyticsSection> {
  late Future<List<AccessLog>> _future;

  @override
  void initState() {
    super.initState();
    _future = AccessLogHelper().getRecentByLockIds(widget.lockIds);
  }

  @override
  void didUpdateWidget(_AnalyticsSection old) {
    super.didUpdateWidget(old);
    if (old.lockIds.join(',') != widget.lockIds.join(',')) {
      setState(() {
        _future =
            AccessLogHelper().getRecentByLockIds(widget.lockIds);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<AccessLog>>(
      future: _future,
      builder: (context, snap) {
        final logs = snap.data;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ActivityChart(logs: logs),
            if (logs != null && logs.isNotEmpty) ...[
              const SizedBox(height: 16),
              _RecentActivitySection(logs: logs),
            ],
          ],
        );
      },
    );
  }
}

// ── Activity Chart ─────────────────────────────────────────────────────────────

const _bleBlue      = Color(0xFF4A9EFF);
const _guestAmber   = Color(0xFFFFAB40);
const _manualPink   = Color.fromARGB(255, 224, 96, 152);
const _overridePurple = Color.fromARGB(255, 111, 86, 224);

class _ActivityChart extends StatelessWidget {
  final List<AccessLog>? logs;
  const _ActivityChart({required this.logs});

  String _dayKey(DateTime dt) {
    final l = dt.toLocal();
    return '${l.year}-${l.month.toString().padLeft(2, '0')}-${l.day.toString().padLeft(2, '0')}';
  }

  // Never abbreviate to "Yest" — use the weekday name for every non-today bar.
  String _barLabel(int daysBack) {
    if (daysBack == 0) return 'Today';
    final dt = DateTime.now().subtract(Duration(days: daysBack));
    const names = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    return names[dt.weekday % 7];
  }

  String _methodKey(String method) => switch (method.toLowerCase()) {
        'ble' || 'bluetooth' => 'ble',
        'guest'              => 'guest',
        'manual'             => 'manual',
        'admin_override'     => 'override',
        _                    => 'other',
      };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    // Build per-day, per-method counts.
    final Map<String, Map<String, int>> dayCounts = {};
    if (logs != null) {
      for (final log in logs!) {
        final day = _dayKey(log.timestamp);
        final mk  = _methodKey(log.method);
        (dayCounts[day] ??= {})[mk] = ((dayCounts[day]?[mk]) ?? 0) + 1;
      }
    }

    final now = DateTime.now();
    int maxTotal = 0;

    final bars = List.generate(7, (i) {
      final daysBack = 6 - i;
      final base = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: daysBack));
      final methods = dayCounts[_dayKey(base)] ?? {};

      final ble      = methods['ble']      ?? 0;
      final guest    = methods['guest']    ?? 0;
      final manual   = methods['manual']   ?? 0;
      final override = methods['override'] ?? 0;
      final other    = methods['other']    ?? 0;
      final total    = ble + guest + manual + override + other;
      if (total > maxTotal) maxTotal = total;

      final stackItems = <BarChartRodStackItem>[];
      var cursor = 0.0;
      void addStack(int count, Color color) {
        if (count <= 0) return;
        stackItems.add(
          BarChartRodStackItem(cursor, cursor + count, color),
        );
        cursor += count;
      }
      addStack(ble,      _bleBlue);
      addStack(guest,    _guestAmber);
      addStack(manual,   _manualPink);
      addStack(override, _overridePurple);
      addStack(other,    colors.onSurfaceVariant.withAlpha(120));

      return BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: total.toDouble(),
            color: stackItems.isEmpty
                ? colors.outline.withAlpha(0)
                : null,
            rodStackItems: stackItems.isNotEmpty ? stackItems : null,
            width: 24,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(5)),
          ),
        ],
      );
    });

    final hasData = maxTotal > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Access Activity',
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              'Last 7 days',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 12),
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.outline),
          ),
          child: logs == null
              ? const SizedBox(
                  height: 160,
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
              : !hasData
                  ? SizedBox(
                      height: 160,
                      child: Center(
                        child: Text(
                          'No activity in the last 7 days',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        SizedBox(
                          height: 148,
                          child: BarChart(
                            BarChartData(
                              barGroups: bars,
                              maxY: max(5, maxTotal * 1.3),
                              gridData: FlGridData(
                                show: true,
                                drawVerticalLine: false,
                                getDrawingHorizontalLine: (_) => FlLine(
                                  color: colors.outlineVariant,
                                  strokeWidth: 0.8,
                                ),
                              ),
                              borderData: FlBorderData(show: false),
                              titlesData: FlTitlesData(
                                show: true,
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 28,
                                    getTitlesWidget: (value, meta) =>
                                        SideTitleWidget(
                                      axisSide: meta.axisSide,
                                      child: Text(
                                        _barLabel(6 - value.toInt()),
                                        style: GoogleFonts.inter(
                                          fontSize: 11,
                                          fontWeight: value.toInt() == 6
                                              ? FontWeight.w700
                                              : FontWeight.w400,
                                          color: value.toInt() == 6
                                              ? colors.primary
                                              : colors.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                leftTitles: const AxisTitles(
                                  sideTitles:
                                      SideTitles(showTitles: false),
                                ),
                                topTitles: const AxisTitles(
                                  sideTitles:
                                      SideTitles(showTitles: false),
                                ),
                                rightTitles: const AxisTitles(
                                  sideTitles:
                                      SideTitles(showTitles: false),
                                ),
                              ),
                              barTouchData: BarTouchData(
                                touchTooltipData: BarTouchTooltipData(
                                  getTooltipColor: (_) =>
                                      colors.inverseSurface,
                                  getTooltipItem: (group, gi, rod, ri) {
                                    final n = rod.toY.round();
                                    return BarTooltipItem(
                                      '$n ${n == 1 ? 'access' : 'accesses'}',
                                      GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: colors.onInverseSurface,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeOut,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _ChartLegend(subtleColor: colors.onSurfaceVariant),
                      ],
                    ),
        ),
      ],
    );
  }
}

class _ChartLegend extends StatelessWidget {
  final Color subtleColor;
  const _ChartLegend({required this.subtleColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _dot('BLE',      _bleBlue,       subtleColor),
        const SizedBox(width: 14),
        _dot('Guest',    _guestAmber,    subtleColor),
        const SizedBox(width: 14),
        _dot('Manual',   _manualPink,    subtleColor),
        const SizedBox(width: 14),
        _dot('Override', _overridePurple, subtleColor),
      ],
    );
  }

  Widget _dot(String label, Color color, Color textColor) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: GoogleFonts.inter(fontSize: 11, color: textColor),
        ),
      ],
    );
  }
}

// ── Recent Activity ────────────────────────────────────────────────────────────

class _RecentActivitySection extends StatelessWidget {
  final List<AccessLog> logs;
  const _RecentActivitySection({required this.logs});

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final recent = logs.take(4).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Activity',
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            GestureDetector(
              onTap: () => context.push('/admin-home/access-log'),
              child: Text(
                'View all',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: colors.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.outline),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: recent.length,
            separatorBuilder: (_, sep) => Divider(
              height: 1,
              indent: 56,
              color: colors.outlineVariant,
            ),
            itemBuilder: (ctx, i) {
              final log = recent[i];
              final method = log.method.toLowerCase();
              final failed =
                  log.status == 'failed' || log.status == 'denied';

              final color = failed
                  ? colors.error
                  : method == 'ble' || method == 'bluetooth'
                      ? const Color(0xFF4A9EFF)
                      : method == 'guest'
                          ? const Color(0xFFFFAB40)
                          : colors.onSurfaceVariant;
              final icon = failed
                  ? Icons.lock_outline
                  : method == 'ble' || method == 'bluetooth'
                      ? Icons.bluetooth
                      : method == 'guest'
                          ? Icons.qr_code_scanner
                          : Icons.lock_open;

              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: color.withAlpha(25),
                        shape: BoxShape.circle,
                      ),
                      child:
                          Icon(icon, size: 16, color: color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            log.visitorName ?? 'Resident',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            failed ? 'Denied' : 'Granted',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: failed
                                  ? colors.error
                                  : colors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      _relativeTime(log.timestamp),
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ── Nav Cards Grid ─────────────────────────────────────────────────────────────

class _NavCardsGrid extends StatelessWidget {
  final Stream<QuerySnapshot<Map<String, dynamic>>> pendingStream;
  const _NavCardsGrid({required this.pendingStream});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: pendingStream,
      builder: (ctx, snap) {
        final pendingCount = snap.data?.docs.length ?? 0;
        return LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = (constraints.maxWidth - 16) / 2;
            const cardHeight = 96.0;
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                SizedBox(
                  width: cardWidth,
                  height: cardHeight,
                  child: _NavCard(
                    title: 'Manage Users',
                    icon: Icons.group_outlined,
                    route: '/admin-home/manage-users',
                    badgeCount:
                        pendingCount > 0 ? pendingCount : null,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  height: cardHeight,
                  child: const _NavCard(
                    title: 'Lock Management',
                    icon: Icons.lock_outline,
                    route: '/admin-home/lock-management',
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  height: cardHeight,
                  child: const _NavCard(
                    title: 'Locations',
                    icon: Icons.location_on_outlined,
                    route: '/admin-home/location-management',
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  height: cardHeight,
                  child: const _NavCard(
                    title: 'Access Log',
                    icon: Icons.history_outlined,
                    route: '/admin-home/access-log',
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _NavCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final String route;
  final int? badgeCount;

  const _NavCard({
    required this.title,
    required this.icon,
    required this.route,
    this.badgeCount,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => context.push(route),
      child: Ink(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.outline),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 28, color: colors.primary),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (badgeCount != null) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: colors.error,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$badgeCount',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: colors.onError,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
