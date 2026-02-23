import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ntry_mobile/auth/auth_service.dart';
import 'package:ntry_mobile/theme/app_colors.dart';

const _kUnlockBlue = Color(0xFF4A50E4);
const _kUnlockGreen = Color(0xFF22C55E);
const _kUnlockOrange = Color(0xFFF97316);

class ResidentHomeScreen extends StatefulWidget {
  const ResidentHomeScreen({super.key});

  @override
  State<ResidentHomeScreen> createState() => _ResidentHomeScreenState();
}

class _ResidentHomeScreenState extends State<ResidentHomeScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  late final Future<Map<String, dynamic>?> _userFuture;
  late final Future<Map<String, dynamic>?> _lockFuture;
  bool _isUnlocked = false;
  bool _isLoading = false;
  String? _currentLockId;

  @override
  void initState() {
    super.initState();
    _userFuture = _fetchUser();
    _lockFuture = _fetchLock();
  }

  Future<Map<String, dynamic>?> _fetchUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    return doc.exists ? doc.data() : null;
  }

  Future<Map<String, dynamic>?> _fetchLock() async {
    final userData = await _userFuture;
    final lockId = userData?['lock_id'] as String?;
    if (lockId == null) return null;
    _currentLockId = lockId;
    final doc = await FirebaseFirestore.instance
        .collection('locks')
        .doc(lockId)
        .get();
    return doc.exists ? doc.data() : null;
  }

  void _navigate(String route) {
    Navigator.of(context).pop();
    context.push(route);
  }

  void unlockDoor() async {
    if (_currentLockId == null) return;
    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance
          .collection('locks')
          .doc(_currentLockId)
          .set({
            'unlocked': true,
            'last_unlocked': FieldValue.serverTimestamp(),
            'status': 'unlocked',
          }, SetOptions(merge: true));
      setState(() {
        _isUnlocked = true;
        _isLoading = false;
      });
      Future.delayed(const Duration(seconds: 5), () {
        if (mounted) setState(() => _isUnlocked = false);
        FirebaseFirestore.instance.collection('locks').doc(_currentLockId).set({
          'unlocked': false,
          'status': 'locked',
        }, SetOptions(merge: true));
      });
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to unlock. Please try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _userFuture,
      builder: (context, userSnapshot) {
        final userData = userSnapshot.data;
        final firstName = userData?['first_name'] as String? ?? '';
        final lastName = userData?['last_name'] as String? ?? '';

        return FutureBuilder<Map<String, dynamic>?>(
          future: _lockFuture,
          builder: (context, lockSnapshot) {
            final room = lockSnapshot.data?['room'] as String? ?? '';

            return Scaffold(
              key: _scaffoldKey,
              backgroundColor: AppColors.black,
              endDrawer: _Drawer(onNavigate: _navigate),
              body: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Header(
                      firstName: firstName,
                      lastName: lastName,
                      room: room,
                      onMenuTap: () =>
                          _scaffoldKey.currentState?.openEndDrawer(),
                    ),
                    const Spacer(),
                    const _ProximityBadge(),
                    const SizedBox(height: 28),
                    _UnlockButton(
                      isUnlocked: _isUnlocked,
                      isLoading: _isLoading,
                      onTap:
                          lockSnapshot.connectionState ==
                                  ConnectionState.done &&
                              _currentLockId != null
                          ? unlockDoor
                          : null,
                    ),
                    const SizedBox(height: 36),
                    _UnlockHint(isUnlocked: _isUnlocked),
                    const Spacer(flex: 2),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ── Header ──────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  const _Header({
    required this.firstName,
    required this.lastName,
    required this.room,
    required this.onMenuTap,
  });

  final String firstName;
  final String lastName;
  final String room;
  final VoidCallback onMenuTap;

  @override
  Widget build(BuildContext context) {
    final fullName = [firstName, lastName].where((s) => s.isNotEmpty).join(' ');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                fullName.isEmpty ? '—' : fullName,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (room.isNotEmpty)
                Text(
                  room,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: AppColors.subtle),
                ),
            ],
          ),
          _MenuButton(onTap: onMenuTap),
        ],
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          // color: AppColors.elevated,
          borderRadius: BorderRadius.circular(14),
          // border: Border.all(color: AppColors.border),
        ),
        child: const Icon(Icons.menu_rounded, color: AppColors.white, size: 22),
      ),
    );
  }
}

// ── Proximity Badge ─────────────────────────────────────────────────────────

class _ProximityBadge extends StatelessWidget {
  const _ProximityBadge();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.elevated,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.bluetooth, size: 18, color: AppColors.accent),
            const SizedBox(width: 8),
            Text(
              'Proximity Active',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Unlock Button ───────────────────────────────────────────────────────────

class _UnlockButton extends StatelessWidget {
  const _UnlockButton({
    required this.isUnlocked,
    required this.onTap,
    required this.isLoading,
  });
  final bool isUnlocked;
  final bool isLoading;
  final VoidCallback? onTap;

  bool get _enabled => onTap != null;

  @override
  Widget build(BuildContext context) {
    final glowColor = isLoading
        ? _kUnlockOrange
        : (isUnlocked ? _kUnlockGreen : _kUnlockBlue);

    return Center(
      child: Opacity(
        opacity: _enabled ? 1.0 : 0.4,
        child: GestureDetector(
          onTap: isUnlocked ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOut,
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isLoading
                  ? _kUnlockOrange
                  : (isUnlocked ? _kUnlockGreen : _kUnlockBlue),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.15),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: glowColor.withValues(alpha: 0.55),
                  blurRadius: 50,
                  spreadRadius: 10,
                ),
                BoxShadow(
                  color: glowColor.withValues(alpha: 0.25),
                  blurRadius: 1000,
                  spreadRadius: 30,
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                isLoading
                    ?
                      // loading spinner
                      const SizedBox(
                        width: 48,
                        height: 48,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Icon(
                          (isUnlocked
                              ? Icons.check_circle_rounded
                              : Icons.lock_open_rounded),
                          key: ValueKey(isUnlocked),
                          size: 72,
                          color: Colors.white,
                        ),
                      ),
                const SizedBox(height: 8),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    isLoading
                        ? 'Unlocking'
                        : (isUnlocked ? 'Unlocked' : 'Unlock'),
                    key: ValueKey(isUnlocked),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Hint Text ───────────────────────────────────────────────────────────────

class _UnlockHint extends StatelessWidget {
  const _UnlockHint({required this.isUnlocked});
  final bool isUnlocked;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: Text(
        isUnlocked ? 'Door is unlocked' : 'Walk up to unlock automatically',
        key: ValueKey(isUnlocked),
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: isUnlocked ? _kUnlockGreen : AppColors.subtle,
        ),
      ),
    );
  }
}

// ── Drawer ──────────────────────────────────────────────────────────────────

class _Drawer extends StatelessWidget {
  const _Drawer({required this.onNavigate});
  final void Function(String route) onNavigate;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.person_add_outlined),
              title: const Text('Guest Management'),
              onTap: () => onNavigate('/home/guests'),
            ),
            ListTile(
              leading: const Icon(Icons.history),
              title: const Text('Activity'),
              onTap: () => onNavigate('/home/activity'),
            ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Device Settings'),
              onTap: () => onNavigate('/home/settings'),
            ),
            ListTile(
              leading: const Icon(Icons.account_circle_outlined),
              title: const Text('Profile'),
              onTap: () => onNavigate('/profile'),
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
