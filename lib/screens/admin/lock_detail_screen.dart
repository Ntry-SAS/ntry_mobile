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
  late final TextEditingController _deviceIdController;
  TextEditingController? _locationFieldController;

  // Tracked separately for dirty detection (controllers handle the rest)
  late String _origName;
  late String _origRoom;
  late String _origLocation;
  late String _origDeviceId;

  String _locationText = '';
  bool get _isNewLocation {
    if (_locationText.isEmpty) return false;
    return !_locations.any(
      (l) => l.name.toLowerCase() == _locationText.toLowerCase(),
    );
  }

  List<_LocationOption> _locations = [];
  bool _loadingLocations = true;
  String? _org;

  bool _saving = false;
  bool _isDirty = false;

  late Future<List<_AccessUser>> _usersFuture;

  @override
  void initState() {
    super.initState();
    final d = widget.initialData;
    _origName = d['name'] as String? ?? '';
    _origRoom = d['room'] as String? ?? '';
    _origLocation = d['location'] as String? ?? '';
    _origDeviceId = d['deviceId'] as String? ?? '';
    _org = d['organization'] as String?;
    _locationText = _origLocation;

    _nameController = TextEditingController(text: _origName);
    _roomController = TextEditingController(text: _origRoom);
    _deviceIdController = TextEditingController(text: _origDeviceId);

    for (final c in [_nameController, _roomController, _deviceIdController]) {
      c.addListener(_updateDirty);
    }

    _loadLocations();
    _usersFuture = _fetchUsers();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roomController.dispose();
    _deviceIdController.dispose();
    super.dispose();
  }

  Future<void> _loadLocations() async {
    if (_org == null) {
      setState(() => _loadingLocations = false);
      return;
    }
    final snap = await FirebaseFirestore.instance
        .collection('locations')
        .where('organization', isEqualTo: _org)
        .get();

    final locs = snap.docs.map((d) {
      final data = d.data();
      return _LocationOption(id: d.id, name: data['name'] as String? ?? d.id);
    }).toList()..sort((a, b) => a.name.compareTo(b.name));

    if (mounted) {
      setState(() {
        _locations = locs;
        _loadingLocations = false;
      });
    }
  }

  void _updateDirty() {
    final dirty =
        _nameController.text != _origName ||
        _roomController.text != _origRoom ||
        _locationText != _origLocation ||
        _deviceIdController.text != _origDeviceId;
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

  void _refreshUsers() {
    setState(() => _usersFuture = _fetchUsers());
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final locationText =
        (_locationFieldController?.text.trim() ?? '').isNotEmpty
        ? _locationFieldController!.text.trim()
        : _locationText;
    if (locationText.isEmpty) return;

    setState(() => _saving = true);

    try {
      // Resolve or create location
      final existingLoc = _locations.firstWhere(
        (l) => l.name.toLowerCase() == locationText.toLowerCase(),
        orElse: () => const _LocationOption(id: '', name: ''),
      );

      final String locationId;
      if (existingLoc.id.isNotEmpty) {
        locationId = existingLoc.id;
      } else {
        final ref = await FirebaseFirestore.instance
            .collection('locations')
            .add({
              'name': locationText,
              'organization': _org,
              'guestPassEnabled': true,
              'guestPassMaxDurationHours': 24,
              'autoRelockSeconds': 5,
              'createdAt': FieldValue.serverTimestamp(),
            });
        locationId = ref.id;
        _locations.add(_LocationOption(id: locationId, name: locationText));
      }

      await FirebaseFirestore.instance
          .collection('locks')
          .doc(widget.lockId)
          .update({
            'name': _nameController.text.trim(),
            'room': _roomController.text.trim(),
            'location': locationText,
            'locationId': locationId,
            'deviceId': _deviceIdController.text.trim(),
          });

      if (mounted) {
        // Update originals so dirty check resets cleanly
        _origName = _nameController.text.trim();
        _origRoom = _roomController.text.trim();
        _origLocation = locationText;
        _origDeviceId = _deviceIdController.text.trim();
        _locationText = locationText;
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
    final colors = Theme.of(context).colorScheme;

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
                      // ── Status Hero ─────────────────────────────────────
                      _StatusCard(data: liveData ?? widget.initialData),
                      const SizedBox(height: 24),

                      // ── Edit Details ─────────────────────────────────────
                      _SectionLabel('Lock Details'),
                      const SizedBox(height: 12),
                      Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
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

                            // ── Location autocomplete ───────────────────────
                            if (_loadingLocations)
                              const Center(child: CircularProgressIndicator())
                            else
                              Autocomplete<_LocationOption>(
                                initialValue: TextEditingValue(
                                  text: _origLocation,
                                ),
                                optionsBuilder: (textEditingValue) {
                                  if (textEditingValue.text.isEmpty) {
                                    return _locations;
                                  }
                                  final q = textEditingValue.text.toLowerCase();
                                  return _locations.where(
                                    (l) => l.name.toLowerCase().contains(q),
                                  );
                                },
                                displayStringForOption: (o) => o.name,
                                onSelected: (option) {
                                  setState(() => _locationText = option.name);
                                  _updateDirty();
                                },
                                fieldViewBuilder:
                                    (
                                      context,
                                      controller,
                                      focusNode,
                                      onSubmitted,
                                    ) {
                                      _locationFieldController = controller;
                                      return TextFormField(
                                        controller: controller,
                                        focusNode: focusNode,
                                        decoration: const InputDecoration(
                                          labelText: 'Building / Area',
                                          prefixIcon: Icon(
                                            Icons.apartment_outlined,
                                          ),
                                        ),
                                        textCapitalization:
                                            TextCapitalization.words,
                                        onChanged: (v) {
                                          setState(
                                            () => _locationText = v.trim(),
                                          );
                                          _updateDirty();
                                        },
                                        validator: (v) =>
                                            (v == null || v.trim().isEmpty)
                                            ? 'Required'
                                            : null,
                                      );
                                    },
                                optionsViewBuilder: (context, onSelected, options) {
                                  return Align(
                                    alignment: Alignment.topLeft,
                                    child: Material(
                                      elevation: 4,
                                      borderRadius: BorderRadius.circular(12),
                                      color: colors.surfaceContainerHighest,
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxHeight: 200,
                                        ),
                                        child: ListView.builder(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 4,
                                          ),
                                          shrinkWrap: true,
                                          itemCount: options.length,
                                          itemBuilder: (context, index) {
                                            final option = options.elementAt(
                                              index,
                                            );
                                            return InkWell(
                                              onTap: () => onSelected(option),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 16,
                                                      vertical: 12,
                                                    ),
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      Icons.apartment_outlined,
                                                      size: 16,
                                                      color: colors
                                                          .onSurfaceVariant,
                                                    ),
                                                    const SizedBox(width: 12),
                                                    Text(
                                                      option.name,
                                                      style: GoogleFonts.inter(
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),

                            if (_isNewLocation) ...[
                              const SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.info_outline,
                                    size: 14,
                                    color: colors.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'This will be created as a new location with default settings.',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],

                            const SizedBox(height: 12),
                            _EditField(
                              controller: _deviceIdController,
                              label: 'Device ID',
                              icon: Icons.developer_board_outlined,
                            ),
                          ],
                        ),
                      ),

                      // ── Save Button ─────────────────────────────────────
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
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Text('Save Changes'),
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),

                      const SizedBox(height: 28),

                      // ── Access List ─────────────────────────────────────
                      _SectionLabel('Has Access'),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),

              // Users as sliver so the whole page scrolls together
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
                      return SliverToBoxAdapter(child: _EmptyAccess());
                    }
                    return SliverList.separated(
                      itemCount: users.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) => _AccessUserTile(
                        user: users[index],
                        onRevoked: _refreshUsers,
                      ),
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
    // `last_unlocked` is the canonical field written by the device on unlock.
    final lastUnlocked = data['last_unlocked'] as Timestamp?;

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
        border: Border.all(color: statusColor.withAlpha(80), width: 1.5),
      ),
      child: Row(
        children: [
          // ── Lock icon ────────────────────────────────────────────────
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

          // ── Status + last event ──────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                Row(
                  children: [
                    Icon(
                      Icons.history_outlined,
                      size: 13,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      lastUnlocked != null
                          ? 'Last opened ${_formatRelative(lastUnlocked.toDate())}'
                          : 'Never opened',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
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
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      textCapitalization: TextCapitalization.words,
      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
    );
  }
}

// ── Access User Tile ──────────────────────────────────────────────────────────

class _AccessUserTile extends StatelessWidget {
  final _AccessUser user;
  final VoidCallback onRevoked;

  const _AccessUserTile({required this.user, required this.onRevoked});

  Future<void> _revokeAccess(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Revoke Access'),
        content: Text(
          'Remove access for ${user.firstName} ${user.lastName}?\n'
          'They will no longer be able to open this lock.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: const Text('Revoke'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update(
        {'lock_id': FieldValue.delete()},
      );
      onRevoked();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final initials = _initials(user.firstName, user.lastName);
    final isAdmin = user.role == 'admin';

    return Container(
      padding: const EdgeInsets.only(left: 14, top: 10, bottom: 10, right: 4),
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
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: isAdmin
                  ? colors.primaryContainer.withAlpha(50)
                  : AppColors.elevated,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isAdmin
                    ? colors.primary.withAlpha(60)
                    : AppColors.border,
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

          // Three-dot menu
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'revoke') _revokeAccess(context);
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'revoke',
                child: Row(
                  children: [
                    Icon(
                      Icons.remove_circle_outline,
                      size: 18,
                      color: colors.error,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Revoke Access',
                      style: GoogleFonts.inter(
                        color: colors.error,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            icon: Icon(
              Icons.more_vert,
              size: 20,
              color: colors.onSurfaceVariant,
            ),
            padding: EdgeInsets.zero,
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
          Icon(
            Icons.group_off_outlined,
            size: 32,
            color: colors.onSurfaceVariant,
          ),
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

// ── Data Models ───────────────────────────────────────────────────────────────

class _LocationOption {
  final String id;
  final String name;
  const _LocationOption({required this.id, required this.name});
}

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
  final combined = '$f$l'.trim();
  return combined.isNotEmpty ? combined : '?';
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
  if (diff.inDays < 7) return '${diff.inDays} days ago';

  const months = [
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
    'Dec',
  ];
  final local = dt.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour >= 12 ? 'PM' : 'AM';
  return '${months[local.month - 1]} ${local.day} at $hour:$minute $period';
}
