import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ntry_mobile/theme/app_colors.dart';

class LockDetailScreen extends StatefulWidget {
  final String lockId;
  final Map<String, dynamic> initialData;

  const LockDetailScreen({
    super.key,
    required this.lockId,
    required this.initialData,
  });

  @override
  State<LockDetailScreen> createState() => _LockDetailScreenState();
}

class _LockDetailScreenState extends State<LockDetailScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _roomController;
  late final TextEditingController _locationController;
  late final TextEditingController _deviceIdController;

  bool _saving = false;
  bool _isDirty = false;

  late Future<List<_AccessUser>> _usersFuture;

  @override
  void initState() {
    super.initState();
    final d = widget.initialData;
    _nameController = TextEditingController(text: d['name'] as String? ?? '');
    _roomController = TextEditingController(text: d['room'] as String? ?? '');
    _locationController =
        TextEditingController(text: d['location'] as String? ?? '');
    _deviceIdController =
        TextEditingController(text: d['deviceId'] as String? ?? '');

    for (final c in [
      _nameController,
      _roomController,
      _locationController,
      _deviceIdController,
    ]) {
      c.addListener(_onFieldChanged);
    }

    _usersFuture = _fetchUsers();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roomController.dispose();
    _locationController.dispose();
    _deviceIdController.dispose();
    super.dispose();
  }

  void _onFieldChanged() {
    final d = widget.initialData;
    final dirty = _nameController.text != (d['name'] as String? ?? '') ||
        _roomController.text != (d['room'] as String? ?? '') ||
        _locationController.text != (d['location'] as String? ?? '') ||
        _deviceIdController.text != (d['deviceId'] as String? ?? '');

    if (dirty != _isDirty) setState(() => _isDirty = dirty);
  }

  Future<List<_AccessUser>> _fetchUsers() async {
    final snap = await FirebaseFirestore.instance
        .collection('users')
        .where('lock_id', isEqualTo: widget.lockId)
        .where('approvalStatus', isEqualTo: 'approved')
        .get();

    return snap.docs.map((doc) {
      final data = doc.data();
      return _AccessUser(
        uid: doc.id,
        firstName: data['first_name'] as String? ?? '',
        lastName: data['last_name'] as String? ?? '',
        email: data['email'] as String? ?? '',
        role: data['role'] as String? ?? 'resident',
      );
    }).toList();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    try {
      await FirebaseFirestore.instance
          .collection('locks')
          .doc(widget.lockId)
          .update({
        'name': _nameController.text.trim(),
        'room': _roomController.text.trim(),
        'location': _locationController.text.trim(),
        'deviceId': _deviceIdController.text.trim(),
      });

      if (mounted) {
        setState(() => _isDirty = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lock updated successfully.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lock Details')),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('locks')
            .doc(widget.lockId)
            .snapshots(),
        builder: (context, snapshot) {
          final liveData = snapshot.data?.data() as Map<String, dynamic>?;

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Status Hero ───────────────────────────────────
                      _StatusCard(data: liveData ?? widget.initialData),
                      const SizedBox(height: 24),

                      // ── Edit Details ──────────────────────────────────
                      _SectionLabel('Lock Details'),
                      const SizedBox(height: 12),
                      Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            _EditField(
                              controller: _nameController,
                              label: 'Lock Name',
                              icon: Icons.label_outline,
                            ),
                            const SizedBox(height: 12),
                            _EditField(
                              controller: _roomController,
                              label: 'Room',
                              icon: Icons.door_front_door_outlined,
                            ),
                            const SizedBox(height: 12),
                            _EditField(
                              controller: _locationController,
                              label: 'Building / Area',
                              icon: Icons.apartment_outlined,
                            ),
                            const SizedBox(height: 12),
                            _EditField(
                              controller: _deviceIdController,
                              label: 'Device ID',
                              icon: Icons.developer_board_outlined,
                            ),
                          ],
                        ),
                      ),

                      // ── Save Button ───────────────────────────────────
                      AnimatedSize(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOut,
                        child: _isDirty
                            ? Padding(
                                padding: const EdgeInsets.only(top: 16),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: _saving ? null : _save,
                                    child: _saving
                                        ? const SizedBox(
                                            height: 20,
                                            width: 20,
                                            child: CircularProgressIndicator(
                                                strokeWidth: 2),
                                          )
                                        : const Text('Save Changes'),
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),

                      const SizedBox(height: 28),

                      // ── Access List ───────────────────────────────────
                      _SectionLabel('Has Access'),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),

              // Users list as sliver so it scrolls naturally
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: FutureBuilder<List<_AccessUser>>(
                  future: _usersFuture,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const SliverToBoxAdapter(
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final users = snap.data ?? [];
                    if (users.isEmpty) {
                      return SliverToBoxAdapter(
                        child: _EmptyAccess(),
                      );
                    }
                    return SliverList.separated(
                      itemCount: users.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: 8),
                      itemBuilder: (context, index) =>
                          _AccessUserTile(user: users[index]),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ── Status Card ───────────────────────────────────────────────────────────────

class _StatusCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _StatusCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final status = data['status'] as String? ?? 'locked';
    final isLockedDown = data['isLockedDown'] as bool? ?? false;
    final lastEvent = data['lastEvent'] as Timestamp?;

    final isUnlocked = status == 'unlocked';

    final statusColor = isLockedDown
        ? colors.error
        : isUnlocked
            ? AppColors.accent
            : colors.onSurfaceVariant;

    final statusLabel = isLockedDown
        ? 'Locked Down'
        : isUnlocked
            ? 'Unlocked'
            : 'Locked';

    final statusIcon = isLockedDown
        ? Icons.lock_clock_outlined
        : isUnlocked
            ? Icons.lock_open_outlined
            : Icons.lock_outline;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: statusColor.withAlpha(80),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          // ── Icon ──────────────────────────────────────────────────
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: statusColor.withAlpha(25),
              shape: BoxShape.circle,
            ),
            child: Icon(statusIcon, color: statusColor, size: 28),
          ),
          const SizedBox(width: 16),

          // ── Labels ────────────────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withAlpha(25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    statusLabel,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Last event
                Row(
                  children: [
                    Icon(
                      Icons.history_outlined,
                      size: 13,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      lastEvent != null
                          ? 'Last opened ${_formatRelative(lastEvent.toDate())}'
                          : 'Never opened',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),

                // Lockdown warning
                if (isLockedDown) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 13,
                        color: colors.error,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Lockdown is active',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: colors.error,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Edit Field ────────────────────────────────────────────────────────────────

class _EditField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;

  const _EditField({
    required this.controller,
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      ),
      textCapitalization: TextCapitalization.words,
      validator: (v) =>
          (v == null || v.trim().isEmpty) ? 'Required' : null,
    );
  }
}

// ── Access User Tile ──────────────────────────────────────────────────────────

class _AccessUserTile extends StatelessWidget {
  final _AccessUser user;
  const _AccessUserTile({required this.user});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final initials = _initials(user.firstName, user.lastName);
    final isAdmin = user.role == 'admin';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          // Avatar
          CircleAvatar(
            radius: 20,
            backgroundColor: colors.primaryContainer.withAlpha(60),
            child: Text(
              initials,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colors.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Name + email
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${user.firstName} ${user.lastName}'.trim(),
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user.email,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),

          // Role chip
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: isAdmin
                  ? colors.primaryContainer.withAlpha(50)
                  : AppColors.elevated,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isAdmin ? colors.primary.withAlpha(60) : AppColors.border,
              ),
            ),
            child: Text(
              isAdmin ? 'Admin' : 'Resident',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isAdmin ? colors.primary : colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Empty Access ──────────────────────────────────────────────────────────────

class _EmptyAccess extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(Icons.group_off_outlined,
              size: 32, color: colors.onSurfaceVariant),
          const SizedBox(height: 8),
          Text(
            'No users assigned to this lock.',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Section Label ─────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.primary,
        letterSpacing: 1.0,
      ),
    );
  }
}

// ── Data Model ────────────────────────────────────────────────────────────────

class _AccessUser {
  final String uid;
  final String firstName;
  final String lastName;
  final String email;
  final String role;

  const _AccessUser({
    required this.uid,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.role,
  });
}

// ── Helpers ───────────────────────────────────────────────────────────────────

String _initials(String first, String last) {
  final f = first.isNotEmpty ? first[0].toUpperCase() : '';
  final l = last.isNotEmpty ? last[0].toUpperCase() : '';
  return '$f$l'.trim().isNotEmpty ? '$f$l' : '?';
}

String _formatRelative(DateTime dt) {
  final now = DateTime.now();
  final diff = now.difference(dt.toLocal());

  if (diff.inSeconds < 60) return 'just now';
  if (diff.inMinutes < 60) {
    final m = diff.inMinutes;
    return '$m ${m == 1 ? 'minute' : 'minutes'} ago';
  }
  if (diff.inHours < 24) {
    final h = diff.inHours;
    return '$h ${h == 1 ? 'hour' : 'hours'} ago';
  }
  if (diff.inDays == 1) return 'yesterday';
  if (diff.inDays < 7) {
    final d = diff.inDays;
    return '$d days ago';
  }

  final months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final local = dt.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour >= 12 ? 'PM' : 'AM';
  return '${months[local.month - 1]} ${local.day} at $hour:$minute $period';
}
