import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ntry_mobile/auth/auth_service.dart';
import 'package:ntry_mobile/database/lock_helper.dart';
import 'package:ntry_mobile/widgets/access_log_view.dart';

class AccessLogScreen extends StatefulWidget {
  /// Pass a [lockId] to skip the lock picker and show logs for a specific lock.
  final String? lockId;

  const AccessLogScreen({super.key, this.lockId});

  @override
  State<AccessLogScreen> createState() => _AccessLogScreenState();
}

class _AccessLogScreenState extends State<AccessLogScreen> {
  late final LockHelper _lockHelper;
  late final Future<QuerySnapshot<Map<String, dynamic>>> _locksFuture;
  String? _selectedLockId;
  String? _selectedLockName;

  @override
  void initState() {
    super.initState();
    _lockHelper = LockHelper();
    _selectedLockId = widget.lockId;
    _locksFuture = widget.lockId != null
        ? _lockHelper.getByIds([widget.lockId!])
        : _lockHelper.getByOrg(authServiceInstance.organization ?? '');
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Access Log')),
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

          // Auto-select first lock if nothing is chosen yet.
          if (_selectedLockId == null && locks.isNotEmpty) {
            _selectedLockId = locks.first.id;
            _selectedLockName =
                locks.first.data()['name'] as String? ?? locks.first.id;
          }

          return Column(
            children: [
              // Lock picker — only shown when the screen wasn't opened for a
              // specific lock (e.g., from LockManagement → history icon).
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
                    : const Center(child: Text('Select a lock to view logs')),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ── Lock Picker ───────────────────────────────────────────────────────────────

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
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.5,
          minChildSize: 0.3,
          maxChildSize: 0.85,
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
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Text(
                    'Select Lock',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: locks.length,
                    itemBuilder: (_, i) {
                      final data = locks[i].data();
                      final id = locks[i].id;
                      final name = data['name'] as String? ?? id;
                      final room = data['room'] as String?;
                      final isSelected = id == selectedId;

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
                        subtitle: room != null ? Text('Room $room') : null,
                        trailing: isSelected
                            ? Icon(Icons.check, color: colors.primary)
                            : null,
                        onTap: () {
                          onSelected(id, name);
                          Navigator.of(ctx).pop();
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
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
