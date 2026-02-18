import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GuestManagement extends StatelessWidget {
  const GuestManagement({super.key});

  @override
  State<GuestManagement>createState() => _GuestManagementSTate();
}

class _GuesManagementState extends State<GuestManagement> 
  with TickerProviderStateMixin {
    late AnimationController _timerController;
    late int _remainingSeconds;

    @override
    void initState() {
      super.initState();
      _remainingSeconds = 6726;
      _timerController = AnimationController (
        duration: Duration(seconds: _remainingSeconds),
        vsync: this,
      ).. forward();

      _timerController.addListener((){
        setState(() {
          _remainingSeconds =
          (_timerController.duation!.inSeconds * _timerController.value)
              .toInt();
        });
      });
    }

    @override
    void dispose () {
      _timerController.dispose();
      super.dispose();
    }

    String _formatTime(int seconds) {
      int hours = seconds ~/3600;
      int minutes = (seconds % 3600) ~/60;
      int secs = seconds % 60;
      return '$hours:${minutes.toString().padLeft(2,'0')} :${secs.toString().padLeft(2,'0')}';
    }

    @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            children: [
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: const Color(0xFF2A2A2A),
                    width: 1,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  color: const Color(0xFF141414),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.access_time,
                      color: Color(0xFF00D4AA),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Time Remaining',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFFF5F5F5),
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _formatTime(_remainingSeconds),
                style: GoogleFonts.inter(
                  fontSize: 32,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF00D4AA),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 48),
              Expanded(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFF2A2A2A),
                        width: 2,
                      ),
                    ),
                    child: _buildQRCodePlaceholder(),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Text(
                'Scan to Enter',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFF5F5F5),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Hold steady in front of the door scanner',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF6B6B6B),
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF141414),
                  border: Border.all(
                    color: const Color(0xFF2A2A2A),
                    width: 1,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInstructionItem('1', 'Approach the door camera'),
                    const SizedBox(height: 12),
                    _buildInstructionItem('2', 'Hold phone screen toward scanner'),
                    const SizedBox(height: 12),
                    _buildInstructionItem('3', 'Wait for unlock confirmation'),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2A2A2A),
                    foregroundColor: const Color(0xFFF5F5F5),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: Text(
                    'Exit',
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
  
  Widget _buildInstructionItem(String number, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          number,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF00D4AA),
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(width:12),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: const Color(0xFFF5F5F5),
              letterSpacing: -0.2,
            ),
          ),
        ),
      ],
    ),
  }

    Widget _buildQRCodePlaceholder(){
      return CustomPaint(
        size: const Size(220, 220),
        painter: _QRCodePainter(),
      );
    }
  }

class _QRCodePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
    ..color = Colors.black
    ..style == PaintingStyle.fill;

    final moduleSize = size.width / 21;

    final random = List.generate(21, (_) => List.generate(21,(_) => false));

    for (int i = 0; i < 7; i++) {
      for (int j = 0; j < 7; j++) {
        if ((i < 2 || i > 4) && (j < 2 || j > 4)) {
          random[i][j] = true;
          random[i][20 - j] = true;
          random[20 - i][j] = true;
        }
      }
    }

    for (int i = 0; i < 21; i++) {
      for (int j = 0; j < 21; j++) {
        if (random[i][j]) {
          canvas.drawRect(
            Rect.fromLTWH(
              i * moduleSize,
              j * moduleSize, 
              moduleSize, moduleSize
              ),
            paint,
          );
        }
      }
    }
  }
  @override 
  bool shouldRepaint(_QRCodePainter oldDelegate) => false;
}
  

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Guest Management", style: TextStyle(color: Colors.white)),
        backgroundColor: Color.fromRGBO(30, 30, 30, 1),
      ),
    );
  }
