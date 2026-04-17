import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ntry_mobile/auth/auth_service.dart';
import 'package:ntry_mobile/database/lock_helper.dart';
import 'package:ntry_mobile/screens/admin/add_lock_screen.dart';
import 'package:ntry_mobile/screens/admin/lock_detail_screen.dart';

class LockManagementScreen extends StatefulWidget {
  const LockManagementScreen({super.key});

  @override
  State<LockManagementScreen> createState() => _LockManagementScreenState();
}

class _LockManagementScreenState extends State<LockManagementScreen> {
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
    final colors = Theme.of(context).colorScheme;
    final org = authServiceInstance.organization;

    return Scaffold(
      appBar: AppBar(title: const Text('Lock Management'), elevation: 2),
      body: org == null
          ? const Center(child: Text('Organization not found.'))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: TextField(
                    controller: _searchController,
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
                ),
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: LockHelper().streamByOrg(org),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            'Error: ${snapshot.error}',
                            style: const TextStyle(color: Colors.red),
                          ),
                        );
                      }

                      final allDocs = snapshot.data?.docs ?? [];
                      final docs = _query.isEmpty
                          ? allDocs
                          : allDocs.where((doc) {
                              final name = (doc['name'] as String? ?? '')
                                  .toLowerCase();
                              final room = (doc['room'] as String? ?? '')
                                  .toLowerCase();
                              return name.contains(_query) ||
                                  room.contains(_query);
                            }).toList();

                      if (allDocs.isEmpty) {
                        return const Center(
                          child: Text(
                            'No locks found for this organization.',
                          ),
                        );
                      }
                      if (docs.isEmpty) {
                        return Center(
                          child: Text(
                            'No locks match "$_query".',
                            style: GoogleFonts.inter(
                              color:
                                  Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: docs.length,
                        separatorBuilder: (_, _) => const Divider(),
                        itemBuilder: (context, index) =>
                            _LockTile(doc: docs[index]),
                      );
                    },
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddLockScreen()),
          );
        },
        backgroundColor: colors.primary,
        child: Icon(Icons.add, color: colors.onPrimary),
      ),
    );
  }
}

// ── Lock Tile ─────────────────────────────────────────────────────────────────

class _LockTile extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;

  const _LockTile({required this.doc});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final data = doc.data();

    final name = data['name'] as String? ?? 'Unnamed Lock';
    final room = data['room'] as String? ?? 'No Room';

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: colors.primaryContainer,
        child: Icon(Icons.lock, color: colors.primary),
      ),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text('Room: $room'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Access Log',
            icon: const Icon(Icons.history),
            onPressed: () =>
                context.push('/admin-home/access-log?lockId=${doc.id}'),
          ),
        ],
      ),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LockDetailScreen(
              lockId: doc.id,
              initialData: data,
            ),
          ),
        );
      },
    );
  }
}
