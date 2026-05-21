import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/arabic.dart';
import '../../core/constants/app_constants.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/widgets/press_scale.dart';
// import '../../core/widgets/karum_toast.dart';

// ── Auth screen — 4 steps: splash → phone → otp → register ───────────────────

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen>
    with SingleTickerProviderStateMixin {
  // step: splash | phone | otp | register
  String _step = 'splash';

  // phone step
  final _phoneCtrl = TextEditingController();
  bool _phoneLoading = false;
  String? _phoneError;

  // otp step
  late final List<TextEditingController> _otpCtrls;
  late final List<FocusNode> _otpFocus;
  bool _otpLoading = false;
  String? _otpError;
  String? _devOtp;
  int _resendCountdown = 0;
  Timer? _resendTimer;

  // register step
  final _storeNameCtrl = TextEditingController();
  final _ownerNameCtrl = TextEditingController();
  String _selectedCity = Ar.cities.first;
  String _businessType = 'grocery';
  bool _regLoading = false;
  String? _regError;

  // splash animation controller
  late final AnimationController _splashCtrl;
  late final Animation<double> _splashScale;
  late final Animation<double> _splashFade;

  @override
  void initState() {
    super.initState();
    _otpCtrls = List.generate(
        AppConstants.otpDigits, (_) => TextEditingController());
    _otpFocus = List.generate(AppConstants.otpDigits, (_) => FocusNode());

    _splashCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _splashScale = CurvedAnimation(
        parent: _splashCtrl, curve: Curves.elasticOut);
    _splashFade = CurvedAnimation(
        parent: _splashCtrl, curve: const Interval(0.0, 0.5));

    _splashCtrl.forward();

    Future.delayed(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _step = 'phone');
    });
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    for (final c in _otpCtrls) { c.dispose(); }
    for (final f in _otpFocus) { f.dispose(); }
    _storeNameCtrl.dispose();
    _ownerNameCtrl.dispose();
    _resendTimer?.cancel();
    _splashCtrl.dispose();
    super.dispose();
  }

  // ── Navigation helpers ────────────────────────────────────────────────────

  void _goPhone() => setState(() {
        _step = 'phone';
        _phoneError = null;
      });

  void _goOtp() => setState(() {
        _step = 'otp';
        _otpError = null;
        _startResendTimer();
        WidgetsBinding.instance.addPostFrameCallback(
            (_) => _otpFocus[0].requestFocus());
      });

  void _goRegister() => setState(() {
        _step = 'register';
        _regError = null;
      });

  void _startResendTimer() {
    _resendCountdown = AppConstants.otpResendSec;
    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _resendCountdown--);
      if (_resendCountdown <= 0) t.cancel();
    });
  }

  // ── API calls ─────────────────────────────────────────────────────────────

  Future<void> _sendOtp() async {
    final phone = _phoneCtrl.text.trim();
    if (phone.length < 7) {
      setState(() => _phoneError = Ar.networkError);
      return;
    }
    setState(() {
      _phoneLoading = true;
      _phoneError = null;
    });
    try {
      final res = await ApiService.sendOtp(phone);
      _devOtp = res['devCode']?.toString() ?? res['code']?.toString();
      setState(() => _phoneLoading = false);
      _goOtp();
    } catch (e) {
      setState(() {
        _phoneLoading = false;
        _phoneError = _friendly(e);
      });
    }
  }

  Future<void> _verifyOtp() async {
    final code = _otpCtrls.map((c) => c.text).join();
    if (code.length < AppConstants.otpDigits) {
      setState(() => _otpError = Ar.networkError);
      return;
    }
    setState(() {
      _otpLoading = true;
      _otpError = null;
    });
    try {
      await ref.read(authProvider.notifier).loginWithOtp(
            phone: _phoneCtrl.text.trim(),
            code: code,
          );
      // existing user — authProvider state update drives navigation
    } catch (e) {
      final msg = e.toString().toLowerCase();
      if (msg.contains('not found') ||
          msg.contains('register') ||
          msg.contains('404') ||
          msg.contains('new')) {
        setState(() => _otpLoading = false);
        _goRegister();
      } else {
        setState(() {
          _otpLoading = false;
          _otpError = _friendly(e);
        });
      }
    }
  }

  Future<void> _completeRegistration() async {
    final store = _storeNameCtrl.text.trim();
    final owner = _ownerNameCtrl.text.trim();
    if (store.isEmpty || owner.isEmpty) {
      setState(() => _regError = Ar.networkError);
      return;
    }
    setState(() {
      _regLoading = true;
      _regError = null;
    });
    try {
      await ref.read(authProvider.notifier).loginWithOtp(
            phone: _phoneCtrl.text.trim(),
            code: _otpCtrls.map((c) => c.text).join(),
            fullName: owner,
            storeName: store,
          );
    } catch (e) {
      setState(() {
        _regLoading = false;
        _regError = _friendly(e);
      });
    }
  }

  String _friendly(Object e) {
    final s = e.toString();
    if (s.contains('SocketException') ||
        s.contains('Connection refused') ||
        s.contains('ClientException')) {
      return Ar.networkError;
    }
    return Ar.serverError;
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: child,
      ),
      child: switch (_step) {
        'splash' => _SplashPage(
            key: const ValueKey('splash'),
            scaleAnim: _splashScale,
            fadeAnim: _splashFade,
          ),
        'otp' => _OtpPage(
            key: const ValueKey('otp'),
            phone: _phoneCtrl.text.trim(),
            ctrls: _otpCtrls,
            focusNodes: _otpFocus,
            devOtp: _devOtp,
            loading: _otpLoading,
            error: _otpError,
            resendCountdown: _resendCountdown,
            onBack: _goPhone,
            onVerify: _verifyOtp,
            onResend: _sendOtp,
          ),
        'register' => _RegisterPage(
            key: const ValueKey('register'),
            storeCtrl: _storeNameCtrl,
            ownerCtrl: _ownerNameCtrl,
            selectedCity: _selectedCity,
            businessType: _businessType,
            loading: _regLoading,
            error: _regError,
            onBack: _goOtp,
            onCityChanged: (v) => setState(() => _selectedCity = v),
            onTypeChanged: (v) => setState(() => _businessType = v),
            onSubmit: _completeRegistration,
          ),
        _ => _PhonePage(
            key: const ValueKey('phone'),
            ctrl: _phoneCtrl,
            loading: _phoneLoading,
            error: _phoneError,
            onSend: _sendOtp,
          ),
      },
    );
  }
}

// ── Splash page ───────────────────────────────────────────────────────────────

class _SplashPage extends StatelessWidget {
  final Animation<double> scaleAnim;
  final Animation<double> fadeAnim;

  const _SplashPage({
    super.key,
    required this.scaleAnim,
    required this.fadeAnim,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ink,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedBuilder(
                animation: scaleAnim,
                builder: (context, child) => Transform.scale(
                  scale: scaleAnim.value,
                  child: child,
                ),
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: AppColors.brand,
                    borderRadius: AppRadius.allCardXl,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.brand.withValues(alpha: 0.45),
                        blurRadius: 40,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const Text('🏪',
                      style: TextStyle(fontSize: 44)),
                ),
              ),
              SizedBox(height: AppSpacing.lg),
              AnimatedBuilder(
                animation: fadeAnim,
                builder: (context, child) => Opacity(
                  opacity: fadeAnim.value,
                  child: child,
                ),
                child: Column(
                  children: [
                    Text(
                      Ar.appName,
                      style: AppTypography.displayXl
                          .copyWith(color: Colors.white),
                    ),
                    SizedBox(height: AppSpacing.xs),
                    Text(
                      Ar.wholesale,
                      style: AppTypography.monoEyebrow,
                    ),
                  ],
                ),
              ),
              SizedBox(height: AppSpacing.xl * 2),
              SizedBox(
                width: 48,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 1800),
                  builder: (ctx, v, _) => LinearProgressIndicator(
                    value: v,
                    backgroundColor:
                        Colors.white.withValues(alpha: 0.12),
                    color: AppColors.brand,
                    borderRadius: AppRadius.allPill,
                    minHeight: 3,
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

// ── Phone page ────────────────────────────────────────────────────────────────

class _PhonePage extends StatelessWidget {
  final TextEditingController ctrl;
  final bool loading;
  final String? error;
  final VoidCallback onSend;

  const _PhonePage({
    super.key,
    required this.ctrl,
    required this.loading,
    required this.error,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Brand header
            Container(
              padding: EdgeInsets.symmetric(
                  vertical: AppSpacing.xl * 1.5,
                  horizontal: AppSpacing.xl),
              color: AppColors.ink,
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.brand,
                      borderRadius: AppRadius.allChip,
                    ),
                    alignment: Alignment.center,
                    child: const Text('🏪',
                        style: TextStyle(fontSize: 30)),
                  ),
                  SizedBox(height: AppSpacing.md),
                  Text(
                    Ar.appName,
                    style: AppTypography.displayLg
                        .copyWith(color: Colors.white),
                  ),
                  SizedBox(height: AppSpacing.xs),
                  Text(
                    Ar.wholesale,
                    style: AppTypography.monoEyebrow,
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: AppSpacing.lg),
                    Text(Ar.loginWelcome,
                        style: AppTypography.displayLg),
                    SizedBox(height: AppSpacing.xs),
                    Text(Ar.loginSub,
                        style: AppTypography.body
                            .copyWith(color: AppColors.ink3)),
                    SizedBox(height: AppSpacing.xl),

                    // Phone field
                    Text(Ar.phoneLabel,
                        style: AppTypography.h2),
                    SizedBox(height: AppSpacing.sm),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.allChip,
                        border: Border.all(
                          color: error != null
                              ? AppColors.coral
                              : AppColors.line,
                        ),
                      ),
                      child: Row(
                        children: [
                          Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: AppSpacing.md12),
                            child: Text(
                              Ar.phonePrefix,
                              style: AppTypography.mono(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink3),
                            ),
                          ),
                          Container(
                              width: 1,
                              height: 24,
                              color: AppColors.line),
                          Expanded(
                            child: TextField(
                              controller: ctrl,
                              keyboardType: TextInputType.phone,
                              textDirection: TextDirection.ltr,
                              style: AppTypography.mono(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600),
                              decoration: InputDecoration(
                                hintText: Ar.phonePlaceholder,
                                hintStyle: AppTypography.mono(
                                    fontSize: 15,
                                    color: AppColors.ink4),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md12,
                                    vertical: AppSpacing.md12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: AppSpacing.xs),
                    Text(Ar.phoneHint,
                        style: AppTypography.bodySm
                            .copyWith(color: AppColors.ink3)),

                    if (error != null) ...[
                      SizedBox(height: AppSpacing.sm),
                      _ErrorBanner(error!),
                    ],

                    SizedBox(height: AppSpacing.xl),

                    // CTA
                    PressScale(
                      onTap: loading ? null : onSend,
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          color: AppColors.brand,
                          borderRadius: AppRadius.allBtn,
                        ),
                        alignment: Alignment.center,
                        child: loading
                            ? const _Spinner()
                            : Text(Ar.sendOtp,
                                style: AppTypography.btnPrimary
                                    .copyWith(color: Colors.white)),
                      ),
                    ),

                    SizedBox(height: AppSpacing.lg),

                    // Terms
                    _TermsNote(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── OTP page ──────────────────────────────────────────────────────────────────

class _OtpPage extends StatelessWidget {
  final String phone;
  final List<TextEditingController> ctrls;
  final List<FocusNode> focusNodes;
  final String? devOtp;
  final bool loading;
  final String? error;
  final int resendCountdown;
  final VoidCallback onBack;
  final VoidCallback onVerify;
  final VoidCallback onResend;

  const _OtpPage({
    super.key,
    required this.phone,
    required this.ctrls,
    required this.focusNodes,
    required this.devOtp,
    required this.loading,
    required this.error,
    required this.resendCountdown,
    required this.onBack,
    required this.onVerify,
    required this.onResend,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        leading: PressScale(
          onTap: onBack,
          child: const Icon(Icons.arrow_forward_ios_rounded,
              color: AppColors.ink, size: 18),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(Ar.otpTitle, style: AppTypography.displayLg),
              SizedBox(height: AppSpacing.xs),
              Text(
                '${Ar.otpSentTo} $phone',
                style: AppTypography.body
                    .copyWith(color: AppColors.ink3),
              ),

              // Dev OTP hint (only in dev builds)
              if (devOtp != null) ...[
                SizedBox(height: AppSpacing.sm),
                Container(
                  padding: EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.amberSoft,
                    borderRadius: AppRadius.allChip,
                  ),
                  child: Text(
                    'Dev: $devOtp',
                    style: AppTypography.mono(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.amber),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],

              SizedBox(height: AppSpacing.xl),

              // OTP boxes
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(AppConstants.otpDigits, (i) {
                  return Container(
                    width: 64,
                    height: 72,
                    margin: EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm),
                    child: TextField(
                      controller: ctrls[i],
                      focusNode: focusNodes[i],
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 1,
                      style: AppTypography.mono(
                          fontSize: 28, fontWeight: FontWeight.w800),
                      decoration: InputDecoration(
                        counterText: '',
                        filled: true,
                        fillColor: ctrls[i].text.isNotEmpty
                            ? AppColors.brandSoft
                            : AppColors.surface,
                        border: OutlineInputBorder(
                          borderRadius: AppRadius.allChip,
                          borderSide:
                              const BorderSide(color: AppColors.line),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: AppRadius.allChip,
                          borderSide: const BorderSide(
                              color: AppColors.brand, width: 2),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: AppRadius.allChip,
                          borderSide: BorderSide(
                            color: ctrls[i].text.isNotEmpty
                                ? AppColors.brand
                                : AppColors.line,
                            width: 1.5,
                          ),
                        ),
                      ),
                      onChanged: (v) {
                        if (v.isNotEmpty &&
                            i < AppConstants.otpDigits - 1) {
                          focusNodes[i + 1].requestFocus();
                        } else if (v.isEmpty && i > 0) {
                          focusNodes[i - 1].requestFocus();
                        }
                      },
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                    ),
                  );
                }),
              ),

              if (error != null) ...[
                SizedBox(height: AppSpacing.md),
                _ErrorBanner(error!),
              ],

              SizedBox(height: AppSpacing.xl),

              // Verify CTA
              PressScale(
                onTap: loading ? null : onVerify,
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.brand,
                    borderRadius: AppRadius.allBtn,
                  ),
                  alignment: Alignment.center,
                  child: loading
                      ? const _Spinner()
                      : Text(Ar.confirmLogin,
                          style: AppTypography.btnPrimary
                              .copyWith(color: Colors.white)),
                ),
              ),

              SizedBox(height: AppSpacing.lg),

              // Resend
              Center(
                child: resendCountdown > 0
                    ? Text(
                        '${Ar.resendIn} ${MoneyFormatter.arn(resendCountdown)} ${Ar.secondUnit}',
                        style: AppTypography.bodySm
                            .copyWith(color: AppColors.ink3),
                      )
                    : PressScale(
                        onTap: onResend,
                        child: Text(
                          Ar.resendCode,
                          style: AppTypography.bodySm
                              .copyWith(color: AppColors.brand),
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

// ── Register page ─────────────────────────────────────────────────────────────

class _RegisterPage extends StatelessWidget {
  final TextEditingController storeCtrl;
  final TextEditingController ownerCtrl;
  final String selectedCity;
  final String businessType;
  final bool loading;
  final String? error;
  final VoidCallback onBack;
  final ValueChanged<String> onCityChanged;
  final ValueChanged<String> onTypeChanged;
  final VoidCallback onSubmit;

  const _RegisterPage({
    super.key,
    required this.storeCtrl,
    required this.ownerCtrl,
    required this.selectedCity,
    required this.businessType,
    required this.loading,
    required this.error,
    required this.onBack,
    required this.onCityChanged,
    required this.onTypeChanged,
    required this.onSubmit,
  });

  static const _types = {
    'grocery': Ar.typeGrocery,
    'supermarket': Ar.typeSuper,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        leading: PressScale(
          onTap: onBack,
          child: const Icon(Icons.arrow_forward_ios_rounded,
              color: AppColors.ink, size: 18),
        ),
        title: Text(Ar.registerStep,
            style: AppTypography.mono(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.ink3)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(Ar.registerTitle,
                        style: AppTypography.displayLg),
                    SizedBox(height: AppSpacing.xs),
                    Text(Ar.registerHelper,
                        style: AppTypography.body
                            .copyWith(color: AppColors.ink3)),
                    SizedBox(height: AppSpacing.xl),

                    // Store name
                    _FieldLabel(Ar.shopNameLabel),
                    SizedBox(height: AppSpacing.sm),
                    _InputBox(
                      controller: storeCtrl,
                      hint: Ar.shopNameHint,
                    ),
                    SizedBox(height: AppSpacing.lg),

                    // Owner name
                    _FieldLabel(Ar.ownerNameLabel),
                    SizedBox(height: AppSpacing.sm),
                    _InputBox(
                      controller: ownerCtrl,
                      hint: Ar.ownerNameHint,
                    ),
                    SizedBox(height: AppSpacing.lg),

                    // Business type
                    _FieldLabel(Ar.businessTypeLabel),
                    SizedBox(height: AppSpacing.sm),
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.md12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.allChip,
                        border:
                            Border.all(color: AppColors.line),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: businessType,
                          isExpanded: true,
                          style: AppTypography.body,
                          items: _types.entries
                              .map((e) => DropdownMenuItem(
                                    value: e.key,
                                    child: Text(e.value),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) onTypeChanged(v);
                          },
                        ),
                      ),
                    ),
                    SizedBox(height: AppSpacing.lg),

                    // Governorate
                    _FieldLabel(Ar.governorateLabel),
                    SizedBox(height: AppSpacing.sm),
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.md12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.allChip,
                        border:
                            Border.all(color: AppColors.line),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedCity,
                          isExpanded: true,
                          style: AppTypography.body,
                          items: Ar.cities
                              .map((c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(c),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) onCityChanged(v);
                          },
                        ),
                      ),
                    ),

                    if (error != null) ...[
                      SizedBox(height: AppSpacing.md),
                      _ErrorBanner(error!),
                    ],

                    SizedBox(height: AppSpacing.xl),
                    _TermsNote(),
                    SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
            ),

            // Submit bar
            Container(
              padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl, vertical: AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surface,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.ink.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: PressScale(
                  onTap: loading ? null : onSubmit,
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.brand,
                      borderRadius: AppRadius.allBtn,
                    ),
                    alignment: Alignment.center,
                    child: loading
                        ? const _Spinner()
                        : Text(Ar.createAccount,
                            style: AppTypography.btnPrimary
                                .copyWith(color: Colors.white)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Shared helpers ────────────────────────────────────────────────────────────

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) =>
      Text(text, style: AppTypography.h2);
}

class _InputBox extends StatelessWidget {
  final TextEditingController controller;
  final String hint;

  const _InputBox({required this.controller, required this.hint});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.allChip,
        border: Border.all(color: AppColors.line),
      ),
      child: TextField(
        controller: controller,
        textDirection: TextDirection.rtl,
        style: AppTypography.body,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle:
              AppTypography.body.copyWith(color: AppColors.ink4),
          border: InputBorder.none,
          contentPadding: EdgeInsets.all(AppSpacing.md12),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner(this.message);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.redSoft,
        borderRadius: AppRadius.allChip,
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded,
              size: 16, color: AppColors.red),
          SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(message,
                style: AppTypography.bodySm
                    .copyWith(color: AppColors.red)),
          ),
        ],
      ),
    );
  }
}

class _TermsNote extends StatelessWidget {
  const _TermsNote();

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: AppTypography.bodySm.copyWith(color: AppColors.ink3),
        children: [
          TextSpan(text: '${Ar.termsConsent} '),
          TextSpan(
            text: Ar.terms,
            style: AppTypography.bodySm
                .copyWith(color: AppColors.brand),
          ),
          TextSpan(text: ' ${Ar.andPrivacy}'),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) => const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
            strokeWidth: 2.5, color: Colors.white),
      );
}
