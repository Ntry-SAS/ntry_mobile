import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ntry_mobile/auth/auth_service.dart';
import 'package:ntry_mobile/database/lock_helper.dart';
import 'package:ntry_mobile/screens/admin/admin_shell.dart';
import 'package:ntry_mobile/utils/tablet_utils.dart';
import 'package:ntry_mobile/widgets/access_log_view.dart';

class AccessLogScreen extends StatefulWidget {
  /// Pass a [lockId] to pre-select a specific lock.
  final String? lockId;

  const AccessLogScreen({super.key, this.lockId});

  @override
  State<AccessLogScreen> createState() => _AccessLogScreenState();
}

class _AccessLogScreenState extends State<AccessLogScreen> {
  late final LockHelper _lockHelper;

  // Used by phone layout (one-shot future).
  late final Future<QuerySnapshot<Map<String, dynamic>>> _locksFuture;

  // Used by tablet layout (live stream of all org locks).
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _locksStream;

  String? _selectedLockId;
  String? _selectedLockName;

  @override
  void initState() {
    super.initState();
    _lockHelper = LockHelper();
    _selectedLockId = widget.lockId;

    final org = authServiceInstance.organization ?? '';
    _locksStream = _lockHelper.streamByOrg(org);
    _locksFuture = widget.lockId != null
        ? _lockHelper.getByIds([widget.lockId!])
        : _lockHelper.getByOrg(org);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tablet = isTabletDevice(context);

    if (tablet) {
      return _buildTabletLayout(colors);
    }
    return _buildPhoneLayout(colors);
  }

  // ── Tablet layout: persistent lock list on left ──────────────────────────────

  Widget _buildTabletLayout(ColorScheme colors) {
    return AdminShell(
      title: const Text('Access Log'),
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _locksStream,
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

          // Auto-select first lock if nothing chosen yet.
          if (_selectedLockId == null) {
            _selectedLockId = locks.first.id;
            _selectedLockName =
                locks.first.data()['name'] as String? ?? locks.first.id;
          }

          return Row(
            children: [
              // Lock list rail
              SizedBox(
                width: 280,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                      child: Text(
                        'Locks',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colors.onSurfaceVariant,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: locks.length,
                        itemBuilder: (_, i) {
                          final doc = locks[i];
                          final name =
                              doc.data()['name'] as String? ?? doc.id;
                          final room = doc.data()['room'] as String?;
                          final isSelected = doc.id == _selectedLockId;

                          return ListTile(
                            dense: true,
                            selected: isSelected,
                            selectedTileColor:
                                colors.primaryContainer.withAlpha(80),
                            leading: Icon(
                              Icons.lock_outline,
                              size: 18,
                              color: isSelected
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                            ),
                            title: Text(
                              name,
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: isSelected
                                    ? colors.onSurface
                                    : colors.onSurfaceVariant,
                              ),
                            ),
                            subtitle: room != null
                                ? Text(
                                    'Room $room',
                                    style:
                                        GoogleFonts.inter(fontSize: 12),
                                  )
                                : null,
                            onTap: () => setState(() {
                              _selectedLockId = doc.id;
                              _selectedLockName = name;
                            }),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              VerticalDivider(
                  width: 1, thickness: 1, color: colors.outline),
              // Log view
              Expanded(
                child: _selectedLockId != null
                    ? AccessLogView(lockId: _selectedLockId!)
                    : const Center(
                        child: Text('Select a lock to view logs')),
              ),
            ],
          );
        },
      ),
    );
  }

  // ── Phone layout: existing bottom-sheet picker ───────────────────────────────

  Widget _buildPhoneLayout(ColorScheme colors) {
    return AdminShell(
      title: const Text('Access Log'),
      child: FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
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
            _selectedLockName =
                locks.first.data()['name'] as String? ?? locks.first.id;
          }

          return Column(
            children: [
              if (widget.lockId == null) ...[
                _LockPicker(
                  locks: locks,
                  selectedId: _selectedLockId,
                  selectedName: _selectedLockName,
                  onSelected: (id, name) => setState(() {
                    _selectedLockId = id;
                    _selectedLockName = name;
                  }),
                ),
                Divider(height: 1, color: colors.outlineVariant),
              ],
              Expanded(
                child: _selectedLockId != null
                    ? AccessLogView(lockId: _selectedLockId!)
                    : const Center(
                        child: Text('Select a lock to view logs')),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ── Lock Picker (phone only) ───────────────────────────────────────────────────

class _LockPicker extends StatelessWidget {
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> locks;
  final String? selectedId;
  final String? selectedName;
  final void Function(String id, String name) onSelected;

  const _LockPicker({
    required this.locks,
    required this.selectedId,
    required this.selectedName,
    required this.onSelected,
  });

  void _showSheet(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _LockPickerSheet(
        locks: locks,
        selectedId: selectedId,
        colors: colors,
        onSelected: (id, name) {
          onSelected(id, name);
          Navigator.of(ctx).pop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => _showSheet(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(Icons.lock_outline, size: 18, color: colors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                selectedName ?? 'Select a lock',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: colors.onSurface,
                ),
              ),
            ),
            Icon(Icons.unfold_more, size: 18, color: colors.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

// ── Lock picker sheet with search ─────────────────────────────────────────────

class _LockPickerSheet extends StatefulWidget {
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> locks;
  final String? selectedId;
  final ColorScheme colors;
  final void Function(String id, String name) onSelected;

  const _LockPickerSheet({
    required this.locks,
    required this.selectedId,
    required this.colors,
    required this.onSelected,
  });

  @override
  State<_LockPickerSheet> createState() => _LockPickerSheetState();
}

class _LockPickerSheetState extends State<_LockPickerSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final filtered = _query.isEmpty
        ? widget.locks
        : widget.locks.where((doc) {
            final data = doc.data();
            final name = (data['name'] as String? ?? '').toLowerCase();
            final room = (data['room'] as String? ?? '').toLowerCase();
            return name.contains(_query) || room.contains(_query);
          }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.35,
      maxChildSize: 0.9,
      expand: false,
      builder: (_, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colors.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select Lock',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _searchController,
                    autofocus: false,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search by name or room…',
                      hintStyle: GoogleFonts.inter(fontSize: 14),
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () => _searchController.clear(),
                            )
                          : null,
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: colors.outline),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        'No locks match "$_query".',
                        style: GoogleFonts.inter(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: scrollController,
                      itemCount: filtered.length,
                      itemBuilder: (_, i) {
                        final data = filtered[i].data();
                        final id = filtered[i].id;
                        final name = data['name'] as String? ?? id;
                        final room = data['room'] as String?;
                        final isSelected = id == widget.selectedId;

                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isSelected
                                ? colors.primaryContainer
                                : colors.surfaceContainerHighest,
                            child: Icon(
                              Icons.lock_outline,
                              size: 18,
                              color: isSelected
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                          title: Text(
                            name,
                            style: GoogleFonts.inter(
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                          subtitle:
                              room != null ? Text('Room $room') : null,
                          trailing: isSelected
                              ? Icon(Icons.check, color: colors.primary)
                              : null,
                          onTap: () => widget.onSelected(id, name),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
