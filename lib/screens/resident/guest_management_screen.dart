import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:ntry_mobile/screens/resident/create_guest_pass_screen.dart';
import 'package:ntry_mobile/theme/app_colors.dart';

class GuestManagementScreen extends StatelessWidget {
  final String lockId;

  const GuestManagementScreen({super.key, required this.lockId});

  DateTime _calculateEndTime(String initTimeString) {
    final initTime = DateTime.parse(initTimeString);
    return initTime.add(const Duration(hours: 2));
  }

  @override
  Widget build(BuildContext context) {
    print('lockID: $lockId');

    final guestsStream = FirebaseFirestore.instance
        .collection('locks')
        .doc(lockId)
        .collection('guests')
        .snapshots();

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.accent,
        child: const Icon(Icons.add),
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreateGuestScreen(),
            ),
          );
        },
      ),
      backgroundColor: AppColors.black,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text("Guests"),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: guestsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Text(
                "No guests found",
                style: TextStyle(
                  color: AppColors.subtle,
                  fontSize: 16,
                ),
              ),
            );
          }

          final guests = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: guests.length,
            itemBuilder: (context, index) {
              final data =
                  guests[index].data() as Map<String, dynamic>;

              final name = data['Name'] ?? "N/A";
              final passkey = data['Passkey'] ?? "N/A";
              final initTime = data['InitTime'] ?? "";

              DateTime? endTime;
              if (initTime.isNotEmpty) {
                endTime = _calculateEndTime(initTime);
              }

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.elevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Passkey: $passkey",
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      endTime != null
                          ? "Pass Ends: ${endTime.toLocal()}"
                          : "Invalid time",
                      style: const TextStyle(
                        color: AppColors.subtle,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}