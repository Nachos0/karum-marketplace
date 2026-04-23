import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'auth_service.dart';
import 'registration_screen.dart';

class ArabicToEnglishFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    const arabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    const english = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    String t = newValue.text;
    for (int i = 0; i < arabic.length; i++) {
      t = t.replaceAll(arabic[i], english[i]);
    }
    t = t.replaceAll(RegExp(r'[^0-9]'), '');
    return newValue.copyWith(
      text: t,
      selection: newValue.selection,
    );
  }
}

class OtpScreen extends ConsumerStatefulWidget {
  final String phoneNumber;
  final String? devCode; // only shown in MVP / dev mode

  const OtpScreen({super.key, required this.phoneNumber, this.devCode});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  static const int _otpLength = 6;
  static const int _countdownSecs = 60;

  final List<TextEditingController> _controllers =
      List.generate(_otpLength, (_) => TextEditingController());
  final List<FocusNode> _focusNodes =
      List.generate(_otpLength, (_) => FocusNode());

  int _secondsLeft = _countdownSecs;
  Timer? _timer;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startTimer();
    // Auto-fill dev code in debug mode
    if (widget.devCode != null && widget.devCode!.length == _otpLength) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (var i = 0; i < _otpLength; i++) {
          _controllers[i].text = widget.devCode![i];
        }
      });
    }
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = _countdownSecs);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft <= 0) {
        t.cancel();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    for (final c in _controllers) c.dispose();
    for (final f in _focusNodes) f.dispose();
    _timer?.cancel();
    super.dispose();
  }

  String get _otpValue =>
      _controllers.map((c) => c.text).join();

  Future<void> _verify() async {
    final code = _otpValue;
    if (code.length < _otpLength) {
      setState(() => _error = 'أدخل الرمز المكوّن من 6 أرقام');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final isNewUser = await ref.read(authProvider.notifier).verifyOtpCheckNew(
            widget.phoneNumber,
            code,
          );
      if (!mounted) return;
      if (isNewUser) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => RegistrationScreen(phoneNumber: widget.phoneNumber),
        ));
      } else {
        context.go('/home');
      }
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        // Clear boxes on failure
        for (final c in _controllers) c.clear();
        _focusNodes[0].requestFocus();
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    if (_secondsLeft > 0) return;
    setState(() { _loading = true; _error = null; });
    try {
      final devCode = await ref
          .read(authProvider.notifier)
          .sendOtp(widget.phoneNumber);
      _startTimer();
      // Re-fill dev code if present
      if (devCode != null && devCode.length == _otpLength) {
        for (var i = 0; i < _otpLength; i++) {
          _controllers[i].text = devCode[i];
        }
      }
    } catch (e) {
      setState(() => _error = 'فشل إعادة الإرسال');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // Build a single OTP digit box
  Widget _buildDigitBox(int index) {
    return SizedBox(
      width: 46,
      height: 56,
      child: TextFormField(
        controller: _controllers[index],
        focusNode: _focusNodes[index],
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        maxLength: 1,
        inputFormatters: [ArabicToEnglishFormatter()],
        style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold),
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: Colors.white.withOpacity(0.08),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
                const BorderSide(color: Color(0xFFB87333), width: 2),
          ),
          contentPadding: EdgeInsets.zero,
        ),
        onChanged: (val) {
          if (val.isNotEmpty && index < _otpLength - 1) {
            _focusNodes[index + 1].requestFocus();
          }
          if (val.isEmpty && index > 0) {
            _focusNodes[index - 1].requestFocus();
          }
          // Auto-verify when all filled
          if (_otpValue.length == _otpLength) _verify();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maskedPhone = widget.phoneNumber.replaceRange(5, 9, '****');

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white60),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),

              // ── Header ──────────────────────────────────────────────────
              const Text('التحقق من الهاتف',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Text(
                'أدخل الرمز المرسل إلى\n$maskedPhone',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white60, fontSize: 14, height: 1.6),
              ),

              // ── Dev hint ────────────────────────────────────────────────
              if (widget.devCode != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '🔧 وضع التطوير — الرمز: ${widget.devCode}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.amber,
                        fontWeight: FontWeight.bold,
                        fontSize: 13),
                  ),
                ),
              ],

              const SizedBox(height: 40),

              // ── OTP boxes (RTL: index 5 → 0) ────────────────────────
              Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(
                      _otpLength, (i) => _buildDigitBox(i)),
                ),
              ),

              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(_error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Color(0xFFFF6B6B), fontSize: 13)),
              ],

              const SizedBox(height: 32),

              // ── Verify button ────────────────────────────────────────
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _loading ? null : _verify,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFB87333),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5))
                      : const Text('تأكيد الرمز',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.bold)),
                ),
              ),

              const SizedBox(height: 24),

              // ── Resend countdown ─────────────────────────────────────
              GestureDetector(
                onTap: _resend,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _secondsLeft > 0
                      ? Text(
                          'إعادة الإرسال خلال $_secondsLeft ثانية',
                          key: ValueKey(_secondsLeft),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 13),
                        )
                      : const Text(
                          'إعادة إرسال الرمز',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Color(0xFFB87333),
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              decoration: TextDecoration.underline),
                        ),
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
