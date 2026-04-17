import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:saver_gallery/saver_gallery.dart';
import 'package:share_plus/share_plus.dart';
import 'package:ntry_mobile/database/guest_helper.dart';
import 'package:ntry_mobile/screens/resident/create_guest_pass_screen.dart';
import 'package:ntry_mobile/theme/app_colors.dart';
import 'package:intl/intl.dart';
import 'package:ntry_mobile/auth/biometrics.dart';
import 'package:ntry_mobile/auth/settings_service.dart';

class GuestManagementScreen extends StatefulWidget {
  final String lockId;

  const GuestManagementScreen({super.key, required this.lockId});

  @override
  State<GuestManagementScreen> createState() => _GuestManagementScreenState();
}

class _GuestManagementScreenState extends State<GuestManagementScreen> {
  String? _sharingGuestId;
  String? _savingGuestId;

  DateTime? _resolveExpiry(Map<String, dynamic> data) {
    final expiresAt = data['expiresAt'];
    if (expiresAt is Timestamp) return expiresAt.toDate();
    if (expiresAt is String && expiresAt.isNotEmpty) {
      return DateTime.tryParse(expiresAt);
    }

    final initTime = data['initTime'] as String?;
    if (initTime == null || initTime.isEmpty) return null;

    final start = DateTime.tryParse(initTime);
    if (start == null) return null;

    final durationRaw = data['duration'];
    final durationHours = switch (durationRaw) {
      int value => value,
      String value => int.tryParse(value) ?? 2,
      _ => 2,
    };
    return start.add(Duration(hours: durationHours));
  }

  String _formatExpiry(DateTime? expiry) {
    if (expiry == null) return 'Unknown expiry';
    return DateFormat('MMM d, h:mm a').format(expiry.toLocal());
  }

  Future<void> _handleCreateGuestPass() async {
    final bool gateEnabled = await SettingsService.isBiometricGateEnabled();

    if (!mounted) return;

    if (!gateEnabled) {
      await _navigateToCreateGuestPass();
      return;
    }

    final bool authenticated = await Biometrics.authenticate(
      reason: 'Authenticate to create a guest pass',
    );

    if (!mounted) return;

    if (authenticated) {
      await _navigateToCreateGuestPass();
    }
  }

  Future<void> _navigateToCreateGuestPass() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateGuestPassScreen(lockId: widget.lockId),
      ),
    );
  }

  // Waits up to 8 s for the Cloud Function to write the signed token, then
  // returns it. Falls back to fallbackPassId only if the token never arrives.
  Future<String> _getQrData(String guestId, String fallbackPassId) async {
    try {
      return await FirebaseFirestore.instance
          .collection('passkeys')
          .doc(guestId)
          .snapshots()
          .where((snap) => snap.data()?['token'] != null)
          .map((snap) => snap.data()!['token'] as String)
          .first
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      return fallbackPassId;
    }
  }

  Future<Uint8List?> _renderShareImage({
    required String qrData,
    required String guestName,
    required String expiryText,
  }) async {
    const double cardWidth = 360;
    const double padding = 24.0;
    const double qrSize = cardWidth - padding * 2;
    const double spacing = 12.0;

    final titlePainter = TextPainter(
      text: const TextSpan(
        text: 'Ntry Guest Pass',
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: Color(0xFF111827),
        ),
      ),
      textDirection: ui.TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: qrSize);

    final namePainter = TextPainter(
      text: TextSpan(
        text: guestName,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Color(0xFF111827),
        ),
      ),
      textDirection: ui.TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: qrSize);

    final expiryPainter = TextPainter(
      text: TextSpan(
        text: 'Expires: $expiryText',
        style: const TextStyle(fontSize: 14, color: Color(0xFF4B5563)),
      ),
      textDirection: ui.TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: qrSize);

    final cardHeight = padding +
        titlePainter.height +
        spacing +
        qrSize +
        spacing +
        namePainter.height +
        6 +
        expiryPainter.height +
        padding;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // White card background
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, cardWidth, cardHeight),
        const Radius.circular(20),
      ),
      Paint()..color = Colors.white,
    );

    // Title (centred)
    titlePainter.paint(
      canvas,
      Offset(padding + (qrSize - titlePainter.width) / 2, padding),
    );

    // QR border box
    final qrTop = padding + titlePainter.height + spacing;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(padding, qrTop, qrSize, qrSize),
        const Radius.circular(12),
      ),
      Paint()
        ..color = const Color(0xFFE5E7EB)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // QR code (drawn inside the border with a small inset)
    const qrInset = 12.0;
    final qrPainter = QrPainter(
      data: qrData,
      version: QrVersions.auto,
      gapless: true,
      // ignore: deprecated_member_use
      color: const Color(0xFF000000),
      // ignore: deprecated_member_use
      emptyColor: Colors.white,
    );
    canvas.save();
    canvas.translate(padding + qrInset, qrTop + qrInset);
    qrPainter.paint(canvas, Size(qrSize - qrInset * 2, qrSize - qrInset * 2));
    canvas.restore();

    // Guest name (centred)
    final nameTop = qrTop + qrSize + spacing;
    namePainter.paint(
      canvas,
      Offset(padding + (qrSize - namePainter.width) / 2, nameTop),
    );

    // Expiry (centred)
    final expiryTop = nameTop + namePainter.height + 6;
    expiryPainter.paint(
      canvas,
      Offset(padding + (qrSize - expiryPainter.width) / 2, expiryTop),
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(cardWidth.toInt(), cardHeight.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  Future<void> _shareGuestPass({
    required String guestId,
    required String passId,
    required String guestName,
    required DateTime? expiry,
  }) async {
    if (_sharingGuestId != null) return;
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _sharingGuestId = guestId);

    try {
      final expiryText = _formatExpiry(expiry);
      final qrData = await _getQrData(guestId, passId);
      final pngBytes = await _renderShareImage(
        qrData: qrData,
        guestName: guestName,
        expiryText: expiryText,
      );

      if (pngBytes == null || !mounted) {
        if (mounted) {
          messenger.showSnackBar(
            const SnackBar(content: Text('Could not generate QR image.')),
          );
        }
        return;
      }

      final text = 'Guest pass for $guestName\nExpires: $expiryText';

      await Share.shareXFiles(
        [
          XFile.fromData(
            pngBytes,
            mimeType: 'image/png',
            name: 'guest-pass-$passId.png',
          ),
        ],
        text: text,
        subject: 'Ntry Guest Pass',
      );
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Failed to open share sheet.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sharingGuestId = null);
    }
  }

  Future<void> _saveGuestPassToCameraRoll({
    required String guestId,
    required String passId,
    required String guestName,
    required DateTime? expiry,
  }) async {
    if (_savingGuestId != null) return;
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _savingGuestId = guestId);

    try {
      final expiryText = _formatExpiry(expiry);
      final qrData = await _getQrData(guestId, passId);
      final pngBytes = await _renderShareImage(
        qrData: qrData,
        guestName: guestName,
        expiryText: expiryText,
      );

      if (!mounted) return;
      if (pngBytes == null) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Could not generate QR image.')),
        );
        return;
      }

      final result = await SaverGallery.saveImage(
        pngBytes,
        quality: 100,
        fileName: 'ntry-guest-pass-$passId',
        skipIfExists: false,
      );

      final isSuccess = result.isSuccess;

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            isSuccess
                ? 'Guest QR saved to camera roll.'
                : 'Could not save to camera roll.',
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Failed to save QR image.')),
        );
      }
    } finally {
      if (mounted) setState(() => _savingGuestId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.accent,
        onPressed: _handleCreateGuestPass,
        child: const Icon(Icons.add),
      ),
      backgroundColor: AppColors.black,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text('Guests'),
      ),
      body: StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
        stream: GuestHelper().streamGuests(widget.lockId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Text(
                'No guests found',
                style: TextStyle(color: AppColors.subtle, fontSize: 16),
              ),
            );
          }

          final guests = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: guests.length,
            itemBuilder: (context, index) {
              final data = guests[index].data();
              final guestId = guests[index].id;

              final name =
                  (data['visitorName'] as String?) ??
                  (data['name'] as String?) ??
                  'Guest';

              final passId = data['passkey'] as String? ?? guestId;

              final endTime = _resolveExpiry(data);
              final isSharingThisCard = _sharingGuestId == guestId;
              final isSavingThisCard = _savingGuestId == guestId;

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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            style: const TextStyle(
                              color: AppColors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: isSavingThisCard
                              ? null
                              : () => _saveGuestPassToCameraRoll(
                                  guestId: guestId,
                                  passId: passId,
                                  guestName: name,
                                  expiry: endTime,
                                ),
                          tooltip: 'Save QR to camera roll',
                          icon: isSavingThisCard
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.download_outlined),
                          color: AppColors.white,
                        ),
                        IconButton(
                          onPressed: isSharingThisCard
                              ? null
                              : () => _shareGuestPass(
                                  guestId: guestId,
                                  passId: passId,
                                  guestName: name,
                                  expiry: endTime,
                                ),
                          tooltip: 'Share QR pass',
                          icon: isSharingThisCard
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.share_outlined),
                          color: AppColors.white,
                        ),
                        IconButton(
                          onPressed: isSharingThisCard
                              ? null
                              : () async {
                                  await GuestHelper().revokeGuestPass(
                                    guests[index].id,
                                  );
                                },
                          tooltip: 'revoke pass',
                          icon: isSharingThisCard
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.block),
                          color: AppColors.white,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pass Pin: $passId',
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      endTime != null
                          ? 'Pass Ends: ${DateFormat('MMM d, h:mm a').format(endTime.toLocal())}'
                          : 'Invalid time',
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

