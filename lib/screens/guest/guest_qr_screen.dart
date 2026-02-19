import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ntry_mobile/theme/app_colors.dart';

class GuestQRScreen extends StatefulWidget {
  const GuestQRScreen({super.key});

  @override
  State<GuestQRScreen> createState() => _GuestQRScreenState();
}

class _GuestQRScreenState extends State<GuestQRScreen> {
  // QR sessions are valid for 1 hour.
  static const _totalSeconds = 7;

  int _remainingSeconds = _totalSeconds;
  bool _isExpired = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), _onTick);
  }

  void _onTick(Timer timer) {
    if (!mounted) return;
    setState(() {
      if (_remainingSeconds > 0) {
        _remainingSeconds--;
      } else {
        _isExpired = true;
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatTime(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            children: [
              const SizedBox(height: 32),

              // ── Timer ──────────────────────────────────────────────
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: colors.outline),
                  borderRadius: BorderRadius.circular(12),
                  color: colors.surface,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isExpired ? Icons.timer_off : Icons.access_time,
                      color: _isExpired ? colors.error : colors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isExpired ? 'Code Expired' : 'Time Remaining',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: colors.onSurface,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _isExpired ? '0:00:00' : _formatTime(_remainingSeconds),
                style: GoogleFonts.inter(
                  fontSize: 32,
                  fontWeight: FontWeight.w600,
                  color: _isExpired ? colors.error : colors.primary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 48),

              // ── QR Code ────────────────────────────────────────────
              Expanded(
                child: Center(
                  child: _isExpired
                      ? _buildExpiredState(colors)
                      : _buildQRContainer(colors),
                ),
              ),
              const SizedBox(height: 32),

              // ── Instructions / Expired CTA ─────────────────────────
              if (!_isExpired) ...[
                Text(
                  'Scan to Enter',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Hold steady in front of the door scanner',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: colors.onSurfaceVariant,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border.all(color: colors.outline),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInstructionItem('1', 'Approach the door camera', colors),
                      const SizedBox(height: 12),
                      _buildInstructionItem('2', 'Hold phone screen toward scanner', colors),
                      const SizedBox(height: 12),
                      _buildInstructionItem('3', 'Wait for unlock confirmation', colors),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),

              // ── Exit / Get New Code Button ─────────────────────────
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isExpired ? colors.primary : colors.outline,
                    foregroundColor: _isExpired ? colors.onPrimary : colors.onSurface,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => context.go('/guest-code'),
                  child: Text(
                    _isExpired ? 'Get a New Code' : 'Exit',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQRContainer(ColorScheme colors) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white, // literal white needed for QR contrast
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outline, width: 2),
      ),
      child: CustomPaint(
        size: const Size(220, 220),
        painter: _QRCodePainter(),
      ),
    );
  }

  Widget _buildExpiredState(ColorScheme colors) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outline),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_clock, size: 64, color: colors.error),
          const SizedBox(height: 16),
          Text(
            'Access Expired',
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: colors.onSurface,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your guest session has timed out.\nRequest a new code from your host.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: colors.onSurfaceVariant,
              letterSpacing: -0.2,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionItem(String number, String text, ColorScheme colors) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          number,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: colors.primary,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: colors.onSurface,
              letterSpacing: -0.2,
            ),
          ),
        ),
      ],
    );
  }
}

// ── QR Code Placeholder Painter ────────────────────────────────────────
// Renders a static finder-pattern-only visual until real QR generation
// is integrated via a backend-generated token.
class _QRCodePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.black
      ..style = PaintingStyle.fill;

    final moduleSize = size.width / 21;
    final modules = List.generate(21, (_) => List.filled(21, false));

    // Draw the three finder patterns (top-left, top-right, bottom-left).
    for (int i = 0; i < 7; i++) {
      for (int j = 0; j < 7; j++) {
        if ((i < 2 || i > 4) && (j < 2 || j > 4)) {
          modules[i][j] = true;
          modules[i][20 - j] = true;
          modules[20 - i][j] = true;
        }
      }
    }

    for (int i = 0; i < 21; i++) {
      for (int j = 0; j < 21; j++) {
        if (modules[i][j]) {
          canvas.drawRect(
            Rect.fromLTWH(
              i * moduleSize,
              j * moduleSize,
              moduleSize,
              moduleSize,
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
