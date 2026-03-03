import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ntry_mobile/auth/auth_service.dart';
import 'package:ntry_mobile/database/user_helper.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  void _navigate(BuildContext context, String route) {
    Navigator.of(context).pop(); // Close drawer first
    context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final firstName = authServiceInstance.firstName ?? '';
    final org = authServiceInstance.organization;

    return Scaffold(
      appBar: AppBar(
        title: Text(firstName.isEmpty ? 'Hello...' : 'Hello, $firstName'),
      ),
      endDrawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.group_outlined),
                title: const Text('Manage Users'),
                onTap: () => _navigate(context, '/admin-home/manage-users'),
              ),
              ListTile(
                leading: const Icon(Icons.history),
                title: const Text('Access Log'),
                onTap: () => _navigate(context, '/admin-home/access-log'),
              ),
              ListTile(
                leading: const Icon(Icons.lock_outline),
                title: const Text('Lock Management'),
                onTap: () => _navigate(context, '/admin-home/lock-management'),
              ),
              ListTile(
                leading: const Icon(Icons.location_on_outlined),
                title: const Text('Location Management'),
                onTap: () =>
                    _navigate(context, '/admin-home/location-management'),
              ),
              ListTile(
                leading: const Icon(Icons.account_circle_outlined),
                title: const Text('Profile'),
                onTap: () => _navigate(context, '/profile'),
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
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 32),
            Text(
              'Admin Dashboard',
              style: GoogleFonts.inter(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 40),

            // system status card shown in screenshot
            _buildSystemStatusCard(context),
            const SizedBox(height: 24),

            // alerts
            _buildAlertCard(
              context,
              title: 'Security Alert',
              subtitle: '1 failed access attempt',
              actionLabel: 'Review',
              actionColor: Theme.of(context).colorScheme.error,
              onTap: () => context.push('/admin-home/access-log'),
            ),
            const SizedBox(height: 16),
            _buildAlertCard(
              context,
              title: 'Pending Setup',
              subtitle: '1 user without registered devices',
              actionLabel: 'Setup',
              actionColor: Theme.of(context).colorScheme.primary,
              onTap: () => context.push('/admin-home/manage-users'),
            ),
            const SizedBox(height: 32),

            // grid of dashboard cards
            LayoutBuilder(
              builder: (context, constraints) {
                final cardWidth = (constraints.maxWidth - 16) / 2;
                const cardHeight = 110.0; // unify height for all cards
                return Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    // mirrors drawer entries for consistency
                    SizedBox(
                      width: cardWidth,
                      height: cardHeight,
                      child: org != null
                          ? StreamBuilder(
                              stream: UserHelper().streamUsersByOrg(
                                org,
                                approvalStatus: 'pending',
                              ),
                              builder: (context, badgeSnapshot) {
                                final pendingCount =
                                    badgeSnapshot.data?.docs.length ?? 0;
                                return _dashboardCard(
                                  context,
                                  title: 'Manage Users',
                                  icon: Icons.group_outlined,
                                  route: '/admin-home/manage-users',
                                  badgeCount:
                                      pendingCount > 0 ? pendingCount : null,
                                );
                              },
                            )
                          : _dashboardCard(
                              context,
                              title: 'Manage Users',
                              icon: Icons.group_outlined,
                              route: '/admin-home/manage-users',
                            ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      height: cardHeight,
                      child: _dashboardCard(
                        context,
                        title: 'Access Log',
                        icon: Icons.history,
                        route: '/admin-home/access-log',
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      height: cardHeight,
                      child: _dashboardCard(
                        context,
                        title: 'Lock Management',
                        icon: Icons.lock_outline,
                        route: '/admin-home/lock-management',
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      height: cardHeight,
                      child: _dashboardCard(
                        context,
                        title: 'Location Management',
                        icon: Icons.location_on_outlined,
                        route: '/admin-home/location-management',
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _dashboardCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required String route,
    int? badgeCount,
  }) {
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
            Icon(icon, size: 32, color: colors.primary),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (badgeCount != null) ...[
              const SizedBox(height: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.error,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$badgeCount',
                  style: GoogleFonts.inter(
                    fontSize: 12,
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

  Widget _buildSystemStatusCard(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'System Status',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            'All services operational',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStatusMetric('Users', '4', colors),
              _buildStatusMetric('Locks', '5', colors),
              _buildStatusMetric('Events', '4', colors),
              _buildStatusMetric('Failed', '1', colors),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusMetric(String label, String value, ColorScheme colors) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: colors.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildAlertCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String actionLabel,
    required Color actionColor,
    VoidCallback? onTap,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: actionColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          GestureDetector(
            onTap: onTap,
            child: Text(
              actionLabel,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: actionColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}