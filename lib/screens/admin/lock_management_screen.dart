import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ntry_mobile/auth/auth_service.dart';
import 'package:ntry_mobile/database/lock_helper.dart';
import 'package:ntry_mobile/screens/admin/add_lock_screen.dart';
import 'package:ntry_mobile/screens/admin/lock_detail_screen.dart';

class LockManagementScreen extends StatelessWidget {
  const LockManagementScreen({super.key});

    Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Lock Management'), elevation: 2),
      body: StreamBuilder<QuerySnapshot>(
        stream: LockHelper().streamByOrg(authServiceInstance.organization ?? ''),
        builder: (context, snapshot){
          if(snapshot.connectionState == ConnectionState.waiting){
            return const Center(child: CircularProgressIndicator());
          }
          if(snapshot.hasError){
            return Center(
              child: Text(
                'Error loading locks: ${snapshot.error}',
                style: TextStyle(color: colors.error),
                textAlign: TextAlign.center,
              ),
            );
          }
          final docs = snapshot.data?.docs ?? [];
          if(docs.isEmpty){
            return const Center(
              child: Text('No locks found for  this organization'),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const Divider(),
            itemBuilder: (context, index) => _LockTile(doc: docs[index]),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: (){
          Navigator.push(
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
  final QueryDocumentSnapshot doc;

  const _LockTile({required this.doc});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final data = doc.data() as Map<String, dynamic>;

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
            onPressed: () => context.push('/admin-home/access-log?lockId=${doc.id}'),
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
