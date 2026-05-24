import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../theme.dart';
import '../providers/api_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  String _step = 'phone';
  String _phone = '';
  final List<String> _otp = ['', '', '', '', '', ''];
  int _resendIn = 0;
  Timer? _resendTimer;
  final _phoneController = TextEditingController();
  final List<TextEditingController> _otpControllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _otpFocusNodes = List.generate(6, (_) => FocusNode());
  String? _devCode;
  bool _apiLoading = false;

  @override
  void dispose() {
    _resendTimer?.cancel();
    _phoneController.dispose();
    for (final c in _otpControllers) c.dispose();
    for (final f in _otpFocusNodes) f.dispose();
    super.dispose();
  }

  bool get _validPhone => _normalizedPhone(_phone) != null;
  bool get _otpComplete => _otp.every((d) => d.length == 1);

  String? _normalizedPhone(String input) {
    var digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('00964')) {
      digits = digits.substring(5);
    } else if (digits.startsWith('964')) {
      digits = digits.substring(3);
    } else if (digits.startsWith('0')) {
      digits = digits.substring(1);
    }

    if (digits.length != 10 || !digits.startsWith('7')) return null;
    return '0$digits';
  }

  Future<void> _sendOtp() async {
    if (!_validPhone || _apiLoading) return;
    setState(() => _apiLoading = true);
    final fullPhone = _normalizedPhone(_phone);
    if (fullPhone == null) {
      if (mounted) {
        setState(() => _apiLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('رقم الهاتف غير صحيح', style: AppTheme.cairo(fontSize: 13, color: Colors.white))),
        );
      }
      return;
    }
    final code = await ref.read(authProvider.notifier).sendOtp(fullPhone);
    if (!mounted) return;
    if (code == null) {
      setState(() => _apiLoading = false);
      final err = ref.read(authProvider).error ?? 'فشل إرسال الرمز';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err, style: AppTheme.cairo(fontSize: 13, color: Colors.white))),
      );
      return;
    }
    setState(() {
      _apiLoading = false;
      _step = 'otp';
      _resendIn = 45;
      _devCode = code;
    });
    _startResendTimer();
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_resendIn <= 0) {
        t.cancel();
      } else {
        setState(() => _resendIn--);
      }
    });
  }

  Future<void> _verify() async {
    if (!_otpComplete || _apiLoading) return;
    setState(() => _apiLoading = true);
    final code = _otp.join();
    final fullPhone = _normalizedPhone(_phone);
    if (fullPhone == null) {
      if (mounted) {
        setState(() => _apiLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('رقم الهاتف غير صحيح', style: AppTheme.cairo(fontSize: 13, color: Colors.white))),
        );
      }
      return;
    }
    final ok = await ref.read(authProvider.notifier).verifyOtp(fullPhone, code);
    if (!mounted) return;
    setState(() => _apiLoading = false);
    if (ok) {
      final auth = ref.read(authProvider);
      if (auth.requiresOnboarding) {
        context.go('/register?phone=$fullPhone');
        return;
      }
      final user = auth.user;
      final missingProfile =
          (user == null) ||
          user.fullName.trim().isEmpty ||
          user.shopName.trim().isEmpty ||
          user.shopName.trim() == 'متجر جديد';
      if (missingProfile) {
        context.go('/register?phone=$fullPhone');
      } else {
        context.go('/home');
      }
    } else {
      final err = ref.read(authProvider).error ?? 'رمز التحقق غير صحيح';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err, style: AppTheme.cairo(fontSize: 13, color: Colors.white))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Column(
        children: [
          // Hero gradient area
          SizedBox(
            height: 258,
            child: Stack(
              children: [
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFB85A2C), Color(0xFF7A3818)],
                    ),
                  ),
                ),
                Positioned(
                  right: -40, top: -30,
                  child: Container(
                    width: 200, height: 200,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.06),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Positioned(
                  left: -30, bottom: -50,
                  child: Container(
                    width: 140, height: 140,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.06),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_step == 'otp')
                          GestureDetector(
                            onTap: () => setState(() => _step = 'phone'),
                            child: Container(
                              width: 36, height: 36,
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.arrow_forward, color: Colors.white, size: 17),
                            ),
                          ),
                        SizedBox(height: _step == 'otp' ? 8 : 36),
                        Row(
                          children: [
                            Container(
                              width: 64, height: 64,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Center(
                                child: Text(
                                  'ك',
                                  style: AppTheme.cairo(
                                    fontSize: 34, fontWeight: FontWeight.w900,
                                    color: Colors.white, letterSpacing: -2,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'كارم',
                                    style: AppTheme.cairo(
                                      fontSize: 30, fontWeight: FontWeight.w900,
                                      color: Colors.white, letterSpacing: -0.6, height: 1,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'KARUM · WHOLESALE',
                                    style: AppTheme.mono(
                                      fontSize: 11, color: Colors.white.withOpacity(0.8),
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'الجملة في جيبك — أرخص الأسعار للبقالات في العراق، توصيل خلال ٢٤ ساعة.',
                          style: AppTheme.cairo(
                            fontSize: 14, color: Colors.white.withOpacity(0.85),
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Bottom form sheet
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: AppTheme.bg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: _step == 'phone' ? _buildPhoneStep() : _buildOtpStep(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'أهلاً بك في كارم',
          style: AppTheme.cairo(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.3, height: 1.3),
        ),
        const SizedBox(height: 6),
        Text(
          'أدخل رقم هاتفك وسنرسل لك رمز التحقق. لا حاجة لكلمة مرور.',
          style: AppTheme.cairo(fontSize: 12, color: AppTheme.ink3, height: 1.6),
        ),
        const SizedBox(height: 24),
        Text(
          'رقم الهاتف',
          style: AppTheme.cairo(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.ink3, letterSpacing: 0.3),
        ),
        const SizedBox(height: 8),
        Container(
          height: 54,
          decoration: BoxDecoration(
            color: AppTheme.surface,
            border: Border.all(color: _phone.isNotEmpty ? AppTheme.ink : AppTheme.line, width: 1.5),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 0, 0),
                child: Row(
                  children: [
                    const Text('🇮🇶', style: TextStyle(fontSize: 22)),
                    const SizedBox(width: 6),
                    Text(
                      '+٩٦٤',
                      style: AppTheme.mono(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1, height: 30, color: AppTheme.line,
                margin: const EdgeInsets.symmetric(horizontal: 10),
              ),
              Expanded(
                child: TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.start,
                  style: AppTheme.mono(fontSize: 18, fontWeight: FontWeight.w700),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: '770 123 4567',
                    hintStyle: AppTheme.mono(fontSize: 16, color: AppTheme.ink4),
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (v) => setState(() => _phone = v),
                ),
              ),
              if (_validPhone) ...[
                const Icon(Icons.check_circle, size: 18, color: AppTheme.green),
                const SizedBox(width: 12),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.info_outline, size: 11, color: AppTheme.ink3),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                'سيُستخدم رقمك لتسجيل الدخول والتواصل من قِبل الموزّع.',
                style: AppTheme.cairo(fontSize: 10.5, color: AppTheme.ink3),
              ),
            ),
          ],
        ),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: (_validPhone && !_apiLoading) ? _sendOtp : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: _validPhone ? AppTheme.ink : AppTheme.surface3,
              foregroundColor: _validPhone ? Colors.white : AppTheme.ink4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
              elevation: 0,
            ),
            child: _apiLoading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'إرسال رمز التحقق',
                  style: AppTheme.cairo(
                    fontSize: 14, fontWeight: FontWeight.w800,
                    color: _validPhone ? Colors.white : AppTheme.ink4,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_back,
                  size: 14,
                  color: _validPhone ? Colors.white : AppTheme.ink4,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: AppTheme.cairo(fontSize: 10.5, color: AppTheme.ink3),
              children: const [
                TextSpan(text: 'بالمتابعة، أنت توافق على '),
                TextSpan(
                  text: 'الشروط',
                  style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.ink2),
                ),
                TextSpan(text: ' و'),
                TextSpan(
                  text: 'سياسة الخصوصية',
                  style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.ink2),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOtpStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'أدخل رمز التحقق',
          style: AppTheme.cairo(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.3, height: 1.3),
        ),
        const SizedBox(height: 6),
        RichText(
          text: TextSpan(
            style: AppTheme.cairo(fontSize: 12, color: AppTheme.ink3, height: 1.6),
            children: [
              const TextSpan(text: 'أرسلنا رمزاً مكوّناً من ٦ أرقام إلى '),
              TextSpan(
                text: '+964 $_phone',
                style: AppTheme.mono(
                  fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.ink,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        // OTP boxes (6 digits)
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(6, (i) => [
              _OtpBox(
                controller: _otpControllers[i],
                focusNode: _otpFocusNodes[i],
                filled: _otp[i].isNotEmpty,
                onChanged: (v) {
                  setState(() => _otp[i] = v);
                  if (v.isNotEmpty && i < 5) {
                    _otpFocusNodes[i + 1].requestFocus();
                  }
                },
                onBackspace: () {
                  if (_otp[i].isEmpty && i > 0) {
                    _otpFocusNodes[i - 1].requestFocus();
                    setState(() => _otp[i - 1] = '');
                    _otpControllers[i - 1].clear();
                  }
                },
              ),
              if (i < 5) const SizedBox(width: 8),
            ]).expand((w) => w).toList(),
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: _resendIn > 0
              ? RichText(
                  text: TextSpan(
                    style: AppTheme.cairo(fontSize: 11.5, color: AppTheme.ink3),
                    children: [
                      const TextSpan(text: 'إعادة الإرسال خلال '),
                      TextSpan(
                        text: arnFormat(_resendIn),
                        style: AppTheme.cairo(fontSize: 11.5, color: AppTheme.ink, fontWeight: FontWeight.w700),
                      ),
                      const TextSpan(text: ' ثانية'),
                    ],
                  ),
                )
              : GestureDetector(
                  onTap: () {
                    setState(() => _resendIn = 45);
                    _sendOtp();
                  },
                  child: Text(
                    'إعادة إرسال الرمز',
                    style: AppTheme.cairo(fontSize: 12, color: AppTheme.brand, fontWeight: FontWeight.w800),
                  ),
                ),
        ),
        const Spacer(),
        if (_devCode != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
              color: AppTheme.surface2,
              border: Border.all(color: AppTheme.line),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 13, color: AppTheme.ink3),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'رمز التطوير: $_devCode',
                    style: AppTheme.mono(fontSize: 12, color: AppTheme.ink3),
                  ),
                ),
              ],
            ),
          ),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: (_otpComplete && !_apiLoading) ? _verify : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: _otpComplete ? AppTheme.brand : AppTheme.surface3,
              foregroundColor: _otpComplete ? Colors.white : AppTheme.ink4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
              elevation: 0,
            ),
            child: _apiLoading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check, size: 16),
                const SizedBox(width: 8),
                Text(
                  'تأكيد وتسجيل الدخول',
                  style: AppTheme.cairo(
                    fontSize: 14, fontWeight: FontWeight.w800,
                    color: _otpComplete ? Colors.white : AppTheme.ink4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _OtpBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool filled;
  final ValueChanged<String> onChanged;
  final VoidCallback onBackspace;

  const _OtpBox({
    required this.controller,
    required this.focusNode,
    required this.filled,
    required this.onChanged,
    required this.onBackspace,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46, height: 56,
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border.all(
          color: filled ? AppTheme.ink : AppTheme.line,
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: KeyboardListener(
        focusNode: FocusNode(),
        onKeyEvent: (event) {
          if (event.logicalKey == LogicalKeyboardKey.backspace) {
            onBackspace();
          }
        },
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 1,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: AppTheme.mono(
            fontSize: 24, fontWeight: FontWeight.w800, color: AppTheme.ink,
          ),
          decoration: const InputDecoration(
            border: InputBorder.none,
            counterText: '',
            contentPadding: EdgeInsets.zero,
          ),
          onChanged: (v) {
            onChanged(v);
          },
        ),
      ),
    );
  }

}
