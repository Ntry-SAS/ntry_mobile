import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:ntry_mobile/screens/admin/add_lock_screen.dart';

class LockManagementScreen extends StatefulWidget {
  const LockManagementScreen({super.key});

  @override
  State<LockManagementScreen> createState() => _LockManagementScreenState();
}

class _LockManagementScreenState extends State<LockManagementScreen> {
  late Future<List<String>> _locksFuture;
  String? _adminOrg;

  @override
  void initState() {
    super.initState();
    _locksFuture = _initData();
  }

  /// Combined method to fetch the user's organization then fetch the locks.
  Future<List<String>> _initData() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw Exception("User not logged in");

    // 1. Fetch User Org
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();

    if (!userDoc.exists) throw Exception("User profile not found");

    final userData = userDoc.data() as Map<String, dynamic>;
    _adminOrg = userData['organization'] as String?;

    if (_adminOrg == null) return [];

    // 2. Fetch Locks based on that Org
    final lockQuery = await FirebaseFirestore.instance
        .collection('locks')
        .where('organization', isEqualTo: _adminOrg)
        .get();

    return lockQuery.docs.map((doc) => doc.id).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Lock Management'), elevation: 2),
      body: FutureBuilder<List<String>>(
        future: _locksFuture,
        builder: (context, snapshot) {
          // State 1: Loading
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // State 2: Error
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error: ${snapshot.error}',
                style: const TextStyle(color: Colors.red),
              ),
            );
          }

          // State 3: Success but Empty
          final locks = snapshot.data ?? [];
          if (locks.isEmpty) {
            return const Center(
              child: Text('No locks found for this organization.'),
            );
          }

          // State 4: Data Ready
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: locks.length,
            separatorBuilder: (context, index) => const Divider(),
            itemBuilder: (context, index) {
              final lockId = locks[index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  child: Icon(Icons.lock, color: colors.primary),
                ),
                title: Text('Lock ID: $lockId'),
                subtitle: Text('Org: $_adminOrg'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  // Navigate to lock details
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddLockScreen()),
          );
        },
        backgroundColor: colors.primary,
        child: Icon(Icons.add, color: colors.onPrimary),
      ),
    );
  }
}
