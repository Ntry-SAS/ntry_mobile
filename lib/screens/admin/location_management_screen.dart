import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:ntry_mobile/screens/admin/add_location_screen.dart';
import 'package:ntry_mobile/screens/admin/location_detail_screen.dart';

class LocationManagementScreen extends StatefulWidget {
  const LocationManagementScreen({super.key});

  @override
  State<LocationManagementScreen> createState() =>
      LocationManagementScreenState();
}

class LocationManagementScreenState extends State<LocationManagementScreen> {
  String? _adminOrg;
  bool _loadingOrg = true;

  Future<void> _fetchAdminOrg() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _loadingOrg = false);
      return;
    }
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();
    if (doc.exists) {
      final data = doc.data() as Map<String, dynamic>;
      setState(() {
        _adminOrg = data['organization'] as String?;
        _loadingOrg = false;
      });
    } else {
      setState(() => _loadingOrg = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchAdminOrg();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Location Management'), elevation: 2),
      body: _loadingOrg
          ? const Center(child: CircularProgressIndicator())
          : _adminOrg == null
          ? const Center(child: Text('Organization not found.'))
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('locations')
                  .where('organization', isEqualTo: _adminOrg)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return const Center(child: Text('Error loading locations.'));
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(child: Text('No locations found.'));
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    return _LocationCard(docId: doc.id, data: data);
                  },
                );
              },
            ),
      floatingActionButton: _adminOrg == null
          ? null
          : FloatingActionButton(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        AddLocationScreen(organization: _adminOrg!),
                  ),
                );
              },
              backgroundColor: colors.primary,
              child: Icon(Icons.add, color: colors.onPrimary),
            ),
    );
  }
}

// ── Location Card ──────────────────────────────────────────────────────────────

class _LocationCard extends StatelessWidget {
  final String docId;
  final Map<String, dynamic> data;
  const _LocationCard({required this.docId, required this.data});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final name = data['name'] as String? ?? 'Unnamed Location';
    final guestPassEnabled = data['guestPassEnabled'] as bool? ?? false;

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: colors.primaryContainer,
        child: Icon(Icons.location_on, color: colors.primary),
      ),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(guestPassEnabled ? 'Guest pass enabled' : 'No guest pass'),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LocationDetailScreen(
              locationId: docId,
              initialData: data,
            ),
          ),
        );
      },
    );
  }
}
