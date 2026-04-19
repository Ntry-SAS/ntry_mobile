import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ntry_mobile/auth/auth_service.dart';
import 'package:ntry_mobile/utils/tablet_utils.dart';

class AdminShell extends StatelessWidget {
  final Widget title;
  final Widget child;
  final List<Widget>? actions;

  const AdminShell({
    super.key,
    required this.title,
    required this.child,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    if (isTabletDevice(context)) {
      return _TabletScaffold(title: title, actions: actions, child: child);
    }
    return _PhoneScaffold(title: title, actions: actions, child: child);
  }
}

// ── Phone layout ───────────────────────────────────────────────────────────────

class _PhoneScaffold extends StatelessWidget {
  final Widget title;
  final Widget child;
  final List<Widget>? actions;

  const _PhoneScaffold({
    required this.title,
    required this.child,
    this.actions,
  });

  void _navigate(BuildContext context, String route) {
    Navigator.of(context).pop();
    context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: title, actions: actions),
      endDrawer: _AdminDrawer(onNavigate: (r) => _navigate(context, r)),
      body: child,
    );
  }
}

// ── Tablet layout ──────────────────────────────────────────────────────────────

class _TabletScaffold extends StatelessWidget {
  final Widget title;
  final Widget child;
  final List<Widget>? actions;

  const _TabletScaffold({
    required this.title,
    required this.child,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: title,
        automaticallyImplyLeading: false,
        actions: actions,
      ),
      body: Row(
        children: [
          const _AdminSidebar(),
          VerticalDivider(width: 1, thickness: 1, color: colors.outline),
          Expanded(child: child),
        ],
      ),
    );
  }
}

// ── Sidebar ────────────────────────────────────────────────────────────────────

class _NavItem {
  final IconData icon;
  final String label;
  final String route;
  const _NavItem({
    required this.icon,
    required this.label,
    required this.route,
  });
}

const List<_NavItem> _navItems = [
  _NavItem(
    icon: Icons.dashboard_outlined,
    label: 'Dashboard',
    route: '/admin-home',
  ),
  _NavItem(
    icon: Icons.group_outlined,
    label: 'Manage Users',
    route: '/admin-home/manage-users',
  ),
  _NavItem(
    icon: Icons.lock_outline,
    label: 'Locks',
    route: '/admin-home/lock-management',
  ),
  _NavItem(
    icon: Icons.location_on_outlined,
    label: 'Locations',
    route: '/admin-home/location-management',
  ),
  _NavItem(
    icon: Icons.history_outlined,
    label: 'Access Log',
    route: '/admin-home/access-log',
  ),
];

class _AdminSidebar extends StatelessWidget {
  const _AdminSidebar();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final currentPath = GoRouterState.of(context).uri.path;

    return SizedBox(
      width: kSidebarWidth,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            SizedBox(
              height: 64,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Icon(Icons.security, color: colors.primary, size: 22),
                    const SizedBox(width: 10),
                    Text(
                      'Ntry Admin',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: colors.outlineVariant),
            const SizedBox(height: 6),
            // Nav items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: _navItems.map((item) {
                  final isSelected = item.route == '/admin-home'
                      ? currentPath == '/admin-home'
                      : currentPath.startsWith(item.route);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 2),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colors.primaryContainer
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ListTile(
                      dense: true,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 12),
                      leading: Icon(
                        item.icon,
                        size: 20,
                        color: isSelected
                            ? colors.onPrimaryContainer
                            : colors.onSurfaceVariant,
                      ),
                      title: Text(
                        item.label,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: isSelected
                              ? colors.onPrimaryContainer
                              : colors.onSurface,
                        ),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      onTap: isSelected ? null : () => context.go(item.route),
                    ),
                  );
                }).toList(),
              ),
            ),
            Divider(height: 1, color: colors.outlineVariant),
            // Logout
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 12),
              child: ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                leading: Icon(Icons.logout, size: 20, color: colors.error),
                title: Text(
                  'Logout',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: colors.error,
                  ),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                onTap: () => authServiceInstance.signOut(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Drawer (phone only) ────────────────────────────────────────────────────────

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
