import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ntry_mobile/Database/passkey_helper.dart';

class GuestCodeScreen extends StatefulWidget {
  const GuestCodeScreen({super.key});

  @override
  State<GuestCodeScreen> createState() => _GuestCodeScreenState();
}

class _GuestCodeScreenState extends State<GuestCodeScreen> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _isError = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final text = _controller.text;
    if (_isError && text.isNotEmpty) setState(() => _isError = false);
    setState(() {}); // refresh visual boxes
    if (text.length == 6 && !_isLoading) _submit(text);
  }

  Future<void> _submit(String code) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    _focusNode.unfocus();

    final result = await PasskeyHelper().getLockIdExpiryAndCoordinates(code);
    if (!mounted) return;

    if (result != null) {
      context.push('/guest-qr', extra: {
        'code': code,
        'expiresAt': result.expiresAt,
        'latitude': result.latitude,
        'longitude': result.longitude,
      });
    } else {
      HapticFeedback.mediumImpact();
      setState(() {
        _isError = true;
        _isLoading = false;
      });
      _controller.clear();
      _focusNode.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final code = _controller.text;

    return Scaffold(
      // Prevent the keyboard from resizing the layout — the boxes sit above it.
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          onPressed: () => context.go('/login'),
        ),
      ),
      body: GestureDetector(
        onTap: () => _focusNode.requestFocus(),
        behavior: HitTestBehavior.translucent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Single hidden TextField — one focus node so keyboard never bounces
              // between boxes as digits are entered. Opacity(0) hides the cursor
              // that would otherwise bleed through the zero-size bounds.
              Opacity(
                opacity: 0,
                child: SizedBox(
                  width: 0,
                  height: 0,
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration.collapsed(hintText: ''),
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                ),
              ),
              const SizedBox(height: 48),
              Text(
                'Guest Access',
                style: GoogleFonts.inter(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Enter the 6-digit code from your host',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: colors.onSurface.withAlpha(120),
                ),
              ),
              const SizedBox(height: 48),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (i) {
                  final isFilled = i < code.length;
                  // Highlight the next empty box as the active input position.
                  final isActive = i == code.length && !_isLoading;
                  final borderColor = _isError
                      ? colors.error
                      : (isActive ? colors.primary : colors.outline);
                  final borderWidth = (isActive || _isError) ? 2.0 : 1.0;
                  final radius = BorderRadius.circular(12);

                  return SizedBox(
                    width: 48,
                    height: 58,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: radius,
                        color: colors.surfaceContainerHighest,
                        border: Border.all(
                          color: borderColor,
                          width: borderWidth,
                        ),
                      ),
                      child: Center(
                        child: isFilled
                            ? Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _isError
                                      ? colors.error
                                      : colors.primary,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  );
                }),
              ),
              AnimatedOpacity(
                opacity: _isError ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    'Invalid code. Please try again.',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: colors.error,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
