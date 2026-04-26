import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_colors.dart';
import '../../constants/app_strings.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/api_service.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  String _step = 'splash';
  final _phoneCtrl = TextEditingController();
  final List<TextEditingController> _otpCtrls = List.generate(6, (_) => TextEditingController());
  final _businessNameCtrl = TextEditingController();
  String? _devOtp;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _step = 'login');
    });
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    for (final c in _otpCtrls) c.dispose();
    _businessNameCtrl.dispose();
    super.dispose();
  }

  String get _lang => ref.read(languageProvider);

  @override
  Widget build(BuildContext context) {
    return switch (_step) {
      'splash' => _splash(),
      'otp' => _otpScreen(),
      'register' => _registerScreen(),
      _ => _loginScreen(),
    };
  }

  // ── Splash ─────────────────────────────────────────────────────────────────
  Widget _splash() => Scaffold(
    body: Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.primaryPale, Colors.white, AppColors.accentPale]),
      ),
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.6, end: 1),
                duration: const Duration(milliseconds: 700),
                curve: Curves.elasticOut,
                builder: (_, v, child) => Transform.scale(scale: v, child: child),
                child: Container(
                  width: 90, height: 90,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.5), blurRadius: 32, offset: const Offset(0, 8))],
                  ),
                  child: const Center(child: Text('🏪', style: TextStyle(fontSize: 40))),
                ),
              ),
              const SizedBox(height: 16),
              Text(AppStrings.t(_lang, 'appName'), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: AppColors.text, letterSpacing: -1)),
              const SizedBox(height: 6),
              Text(AppStrings.t(_lang, 'tagline'), style: const TextStyle(fontSize: 16, color: AppColors.textSec)),
              const SizedBox(height: 32),
              SizedBox(
                width: 80, height: 4,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 1800),
                  builder: (_, v, __) => LinearProgressIndicator(
                    value: v,
                    backgroundColor: AppColors.border,
                    valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  // ── Login ──────────────────────────────────────────────────────────────────
  Widget _loginScreen() {
    final lang = _lang;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 200,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [AppColors.primaryPale, AppColors.accentPale]),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Container(width: 72, height: 72, decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.5), blurRadius: 24)]), child: const Center(child: Text('🏪', style: TextStyle(fontSize: 34)))),
                  const SizedBox(height: 10),
                  Text(AppStrings.t(lang, 'appName'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.text, letterSpacing: -0.5)),
                  const SizedBox(height: 4),
                  Text(AppStrings.t(lang, 'tagline'), style: const TextStyle(fontSize: 13, color: AppColors.textSec)),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(AppStrings.t(lang, 'welcomeBack'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.text)),
                    const SizedBox(height: 6),
                    Text(lang == 'ar' ? 'سجّل الدخول للمتابعة' : 'Sign in to continue ordering', style: const TextStyle(fontSize: 14, color: AppColors.textSec)),
                    const SizedBox(height: 28),
                    _label(AppStrings.t(lang, 'phone')),
                    const SizedBox(height: 6),
                    TextFormField(controller: _phoneCtrl, keyboardType: TextInputType.phone, textDirection: TextDirection.ltr, decoration: const InputDecoration(hintText: '+964 7XX XXX XXXX', hintStyle: TextStyle(color: AppColors.textTer))),
                    if (_error != null) ...[const SizedBox(height: 10), Text(_error!, style: const TextStyle(color: AppColors.error, fontSize: 13), textAlign: TextAlign.center)],
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _loading ? null : _sendOtp,
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, elevation: 8, shadowColor: AppColors.primary.withOpacity(0.4)),
                      child: _loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(AppStrings.t(lang, 'login')),
                    ),
                    const SizedBox(height: 16),
                    Row(children: [const Expanded(child: Divider(color: AppColors.border)), Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text(lang == 'ar' ? 'أو' : 'or', style: const TextStyle(color: AppColors.textSec, fontSize: 13))), const Expanded(child: Divider(color: AppColors.border))]),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: () => setState(() { _step = 'otp'; }),
                      style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.border, width: 1.5), padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                      child: Text(AppStrings.t(lang, 'signup'), style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 15)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── OTP ────────────────────────────────────────────────────────────────────
  Widget _otpScreen() {
    final lang = _lang;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GestureDetector(
                onTap: () => setState(() => _step = 'login'),
                child: Align(alignment: lang == 'ar' ? Alignment.centerRight : Alignment.centerLeft, child: Container(width: 40, height: 40, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.border)), child: const Icon(CupertinoIcons.chevron_back, size: 18, color: AppColors.text))),
              ),
              const SizedBox(height: 28),
              Text(AppStrings.t(lang, 'verificationCode'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.text)),
              const SizedBox(height: 8),
              Text('${AppStrings.t(lang, 'otpSentTo')} ${_phoneCtrl.text}', style: const TextStyle(fontSize: 15, color: AppColors.textSec)),
              if (_devOtp != null) ...[
                const SizedBox(height: 12),
                Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppColors.accentPale, borderRadius: BorderRadius.circular(12)), child: Text('Dev OTP: $_devOtp', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.accentDark), textAlign: TextAlign.center)),
              ],
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(6, (i) {
                  return Container(
                    width: 46, height: 60, margin: const EdgeInsets.symmetric(horizontal: 4),
                    child: TextFormField(
                      controller: _otpCtrls[i],
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 1,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                      decoration: InputDecoration(
                        counterText: '',
                        filled: true,
                        fillColor: _otpCtrls[i].text.isNotEmpty ? AppColors.primaryPale : Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.border, width: 1.5)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.primary, width: 2)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: _otpCtrls[i].text.isNotEmpty ? AppColors.primary : AppColors.border, width: 1.5)),
                      ),
                      onChanged: (v) {
                        setState(() {});
                        if (v.isNotEmpty && i < 5) FocusScope.of(context).nextFocus();
                      },
                    ),
                  );
                }),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _loading ? null : _verifyOtp,
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, elevation: 8, shadowColor: AppColors.primary.withOpacity(0.4)),
                child: _loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(AppStrings.t(lang, 'continueBtn')),
              ),
              const SizedBox(height: 12),
              TextButton(onPressed: _sendOtp, child: Text(AppStrings.t(lang, 'resendCode'), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600))),
              if (_error != null) ...[const SizedBox(height: 8), Text(_error!, style: const TextStyle(color: AppColors.error, fontSize: 13), textAlign: TextAlign.center)],
            ],
          ),
        ),
      ),
    );
  }

  // ── Register ───────────────────────────────────────────────────────────────
  Widget _registerScreen() {
    final lang = _lang;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GestureDetector(
                onTap: () => setState(() => _step = 'otp'),
                child: Align(alignment: lang == 'ar' ? Alignment.centerRight : Alignment.centerLeft, child: Container(width: 40, height: 40, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.border)), child: const Icon(CupertinoIcons.chevron_back, size: 18, color: AppColors.text))),
              ),
              const SizedBox(height: 28),
              Text(AppStrings.t(lang, 'businessDetails'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.text)),
              const SizedBox(height: 6),
              Text(lang == 'ar' ? 'أخبرنا عن شركتك لنبدأ' : 'Tell us about your business to get started', style: const TextStyle(fontSize: 14, color: AppColors.textSec)),
              const SizedBox(height: 28),
              _label(AppStrings.t(lang, 'businessName')),
              const SizedBox(height: 6),
              TextFormField(controller: _businessNameCtrl, decoration: InputDecoration(hintText: lang == 'ar' ? 'سوبرماركت الأمل' : 'Al Amal Supermarket', hintStyle: const TextStyle(color: AppColors.textTer))),
              const SizedBox(height: 16),
              _label(AppStrings.t(lang, 'businessType')),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: 'supermarket',
                decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border))),
                items: [
                  DropdownMenuItem(value: 'supermarket', child: Text(AppStrings.t(lang, 'supermarket'))),
                  DropdownMenuItem(value: 'grocery', child: Text(AppStrings.t(lang, 'groceryStore'))),
                  DropdownMenuItem(value: 'wholesale', child: Text(AppStrings.t(lang, 'wholesaleShop'))),
                ],
                onChanged: (_) {},
              ),
              const SizedBox(height: 16),
              _label(AppStrings.t(lang, 'crNumber')),
              const SizedBox(height: 6),
              TextFormField(decoration: InputDecoration(hintText: lang == 'ar' ? 'رقم السجل التجاري' : 'CR Number', hintStyle: const TextStyle(color: AppColors.textTer))),
              const SizedBox(height: 16),
              _label(AppStrings.t(lang, 'location')),
              const SizedBox(height: 6),
              TextFormField(decoration: InputDecoration(hintText: lang == 'ar' ? 'البصرة، العراق' : 'Basra, Iraq', hintStyle: const TextStyle(color: AppColors.textTer))),
              const SizedBox(height: 28),
              ElevatedButton(
                onPressed: _loading ? null : _completeRegistration,
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, elevation: 8, shadowColor: AppColors.primary.withOpacity(0.4)),
                child: _loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(AppStrings.t(lang, 'startOrdering')),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSec));

  String _friendlyError(Object e) {
    final msg = e.toString();
    if (msg.contains('SocketException') || msg.contains('Connection refused') || msg.contains('ClientException')) {
      return _lang == 'ar' ? 'تعذّر الاتصال بالخادم. تأكد من تشغيل الباك-إند.' : 'Cannot reach server. Make sure the backend is running.';
    }
    return msg.replaceAll('Exception: ', '');
  }

  Future<void> _sendOtp() async {
    final phone = _phoneCtrl.text.trim();
    if (phone.length < 8) {
      setState(() => _error = _lang == 'ar' ? 'أدخل رقم هاتف صحيح' : 'Enter a valid phone number');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final res = await ApiService.sendOtp(phone);
      _devOtp = res['devCode']?.toString() ?? res['code']?.toString();
      setState(() { _loading = false; _step = 'otp'; });
    } catch (e) {
      setState(() { _loading = false; _error = _friendlyError(e); });
    }
  }

  Future<void> _verifyOtp() async {
    final code = _otpCtrls.map((c) => c.text).join();
    if (code.length < 6) {
      setState(() => _error = _lang == 'ar' ? 'أدخل رمز التحقق كاملاً' : 'Enter the complete OTP');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      // Try verify — if user exists login directly, if new go to register
      await ref.read(authProvider.notifier).loginWithOtp(
        phone: _phoneCtrl.text.trim(),
        code: code,
      );
      // loginWithOtp success = existing user, auth state updates → app navigates away
    } catch (e) {
      final msg = e.toString();
      // "not found" / "register" / "new user" → go to register screen
      if (msg.contains('not found') || msg.contains('register') || msg.contains('404') || msg.contains('new')) {
        setState(() { _loading = false; _step = 'register'; });
      } else {
        setState(() { _loading = false; _error = _friendlyError(e); });
      }
    }
  }

  Future<void> _completeRegistration() async {
    final name = _businessNameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = _lang == 'ar' ? 'أدخل اسم الشركة' : 'Enter your business name');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(authProvider.notifier).loginWithOtp(
        phone: _phoneCtrl.text.trim(),
        code: _otpCtrls.map((c) => c.text).join(),
        fullName: name,
        storeName: name,
      );
    } catch (e) {
      setState(() { _loading = false; _error = _friendlyError(e); });
    }
  }
}
