import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/models/local_cart_item.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/karum_widgets.dart';

const _basraZones = [
  'البصرة القديمة', 'العشار', 'المعقل', 'الأصمعي', 'الجزائر',
  'الزبير', 'أبو الخصيب', 'القرنة', 'شط العرب', 'الهارثة',
  'البريهة', 'الدير', 'الفاو', 'المدينة', 'سيحان',
];

class CheckoutScreen extends ConsumerStatefulWidget {
  final CartGroup group;
  const CheckoutScreen({super.key, required this.group});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> with TickerProviderStateMixin {
  int _step = 0;

  String? _selectedZone;
  final _addressCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  DateTime? _scheduledDate;
  String _paymentMethod = 'COD';

  bool _placing = false;
  bool _success = false;
  int _pointsEarned = 0;

  // Step transition animation
  late final AnimationController _stepCtrl;
  late final Animation<double> _stepProgress;

  // Step line animation controllers
  final List<AnimationController> _lineCtrl = [];

  // Success animations
  late final AnimationController _successCtrl;
  late final AnimationController _checkCtrl;
  late final AnimationController _pointsFloatCtrl;
  late final AnimationController _shakeCtrl;
  bool _shaking = false;

  @override
  void initState() {
    super.initState();

    _stepCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _stepProgress = CurvedAnimation(parent: _stepCtrl, curve: Curves.easeInOut);

    for (var i = 0; i < 2; i++) {
      _lineCtrl.add(AnimationController(vsync: this, duration: const Duration(milliseconds: 500)));
    }

    _successCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _checkCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _pointsFloatCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _shakeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    _stepCtrl.dispose();
    for (final c in _lineCtrl) c.dispose();
    _successCtrl.dispose();
    _checkCtrl.dispose();
    _pointsFloatCtrl.dispose();
    _shakeCtrl.dispose();
    super.dispose();
  }

  void _advanceStep() {
    if (_step < 2) {
      _lineCtrl[_step].forward();
      setState(() => _step++);
    }
  }

  Future<void> _placeOrder() async {
    setState(() => _placing = true);
    HapticFeedback.mediumImpact();
    try {
      final body = {
        'merchantId': widget.group.merchantId,
        'items': widget.group.items.map((i) => {
          'productId': i.product.id,
          'quantity': i.quantity,
        }).toList(),
        'paymentMethod': _paymentMethod,
        'deliveryAddress': _addressCtrl.text.trim(),
        'notes': _notesCtrl.text.trim(),
        if (_scheduledDate != null) 'scheduledDeliveryDate': _scheduledDate!.toIso8601String(),
        'useWalletBalance': false,
      };
      final res = await ApiService.placeOrder(body);
      final pts = (res['data']?['pointsEarned'] as int?) ?? 0;

      ref.read(cartProvider.notifier).clearMerchant(widget.group.merchantId);
      // Invalidate providers so they reload
      ref.invalidate(activeOrderProvider);
      ref.invalidate(orderStatsProvider);
      ref.invalidate(pointsProvider);
      ref.invalidate(retailerProfileProvider);

      setState(() { _pointsEarned = pts; _success = true; _placing = false; });
      HapticFeedback.lightImpact();

      // Trigger success animations
      _successCtrl.forward();
      Future.delayed(const Duration(milliseconds: 300), () => _checkCtrl.forward());
      if (pts > 0) {
        Future.delayed(const Duration(milliseconds: 800), () => _pointsFloatCtrl.forward());
      }

      // Auto navigate after 2.5s
      Future.delayed(const Duration(milliseconds: 2500), () {
        if (mounted && _success) Navigator.of(context).pop();
      });
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      if (msg == 'session_expired') {
        await ref.read(authProvider.notifier).logout();
        return;
      }
      setState(() => _placing = false);
      HapticFeedback.heavyImpact();
      _shakeCtrl.forward(from: 0);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg), backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_success) return _buildSuccessScreen();

    final creditAsync = ref.watch(_checkoutCreditProvider);
    final walletAsync = ref.watch(_checkoutWalletProvider);

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          backgroundColor: AppColors.bg, elevation: 0,
          leading: IconButton(
            icon: Icon(_step > 0 ? Icons.arrow_back_ios_new : Icons.close, color: AppColors.text, size: 18),
            onPressed: _handleBack,
          ),
          title: Text(
            ['مراجعة الطلب', 'التوصيل والدفع', 'تأكيد الطلب'][_step],
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.text),
          ),
          centerTitle: true,
        ),
        body: Column(
          children: [
            _AnimatedStepIndicator(step: _step, lineControllers: _lineCtrl),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(begin: const Offset(0.05, 0), end: Offset.zero)
                        .animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey(_step),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: _step == 0
                        ? _buildStep1()
                        : _step == 1
                            ? _buildStep2(creditAsync, walletAsync)
                            : _buildStep3(creditAsync, walletAsync),
                  ),
                ),
              ),
            ),
            _buildBottomBar(creditAsync, walletAsync),
          ],
        ),
      ),
    );
  }

  // ── Success Screen ─────────────────────────────────────────────────────────
  Widget _buildSuccessScreen() {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: Scaffold(
        backgroundColor: AppColors.primary,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Animated checkmark
              ScaleTransition(
                scale: CurvedAnimation(parent: _checkCtrl, curve: Curves.easeOutBack),
                child: Container(
                  width: 100, height: 100,
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                  child: const Icon(Icons.check, size: 60, color: Colors.white),
                ),
              ),
              const SizedBox(height: 32),
              FadeTransition(
                opacity: CurvedAnimation(parent: _successCtrl, curve: const Interval(0.3, 1.0)),
                child: Column(
                  children: [
                    const Text('تم إرسال طلبك! 🎉',
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white)),
                    const SizedBox(height: 12),
                    Text('سيتواصل معك التاجر قريباً',
                      style: TextStyle(fontSize: 16, color: Colors.white.withOpacity(0.85))),
                    if (_pointsEarned > 0) ...[
                      const SizedBox(height: 24),
                      SlideTransition(
                        position: Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero)
                            .animate(CurvedAnimation(parent: _pointsFloatCtrl, curve: Curves.easeOut)),
                        child: FadeTransition(
                          opacity: _pointsFloatCtrl,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: Colors.white.withOpacity(0.3)),
                            ),
                            child: Text('+$_pointsEarned نقطة ⭐',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 48),
              FadeTransition(
                opacity: CurvedAnimation(parent: _successCtrl, curve: const Interval(0.6, 1.0)),
                child: Text('اضغط في أي مكان للمتابعة',
                  style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.6))),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Step 1: Review ─────────────────────────────────────────────────────────
  Widget _buildStep1() {
    final g = widget.group;
    // Calculate savings from tier pricing
    double baseTotal = 0;
    for (final item in g.items) {
      baseTotal += item.product.effectivePrice * item.quantity;
    }
    final actualTotal = g.total;
    final savings = baseTotal - actualTotal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Merchant card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.07), blurRadius: 12, offset: const Offset(0, 3))],
          ),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                child: Center(child: Text(
                  g.merchantName.isNotEmpty ? g.merchantName[0].toUpperCase() : 'م',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18),
                )),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(g.merchantName,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: AppColors.primaryPale, borderRadius: BorderRadius.circular(10)),
                child: const Text('موثق', style: TextStyle(fontSize: 10, color: AppColors.primary, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Items
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.07), blurRadius: 12, offset: const Offset(0, 3))],
          ),
          child: Column(
            children: [
              ...g.items.asMap().entries.map((e) => _AnimatedItemRow(item: e.value, index: e.key)),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Savings highlight
        if (savings > 0)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.success.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                const Text('🎉', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Text('وفرت ${fmtIQD(savings)} بالشراء بالجملة',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.success)),
              ],
            ),
          ),
        if (savings > 0) const SizedBox(height: 12),

        // Subtotal
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primaryPale,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('المجموع الفرعي', style: TextStyle(color: AppColors.textSec, fontSize: 13)),
                Text(fmtIQD(g.total), style: const TextStyle(color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('التوصيل', style: TextStyle(color: AppColors.textSec, fontSize: 13)),
                const Text('مجاناً', style: TextStyle(color: AppColors.success, fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
              const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider(height: 1, color: AppColors.border)),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('الإجمالي', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text)),
                Text(fmtIQD(g.total), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.primary)),
              ]),
            ],
          ),
        ),
      ],
    );
  }

  // ── Step 2: Delivery + Payment ─────────────────────────────────────────────
  Widget _buildStep2(AsyncValue creditAsync, AsyncValue walletAsync) {
    double availableCredit = 0;
    double walletBalance = 0;
    creditAsync.whenData((c) => availableCredit = ((c as Map)['availableCreditIQD'] ?? 0).toDouble());
    walletAsync.whenData((w) => walletBalance = ((w as Map)['balanceIQD'] ?? 0).toDouble());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Zone as pill selector
        const _SectionLabel('منطقة التوصيل'),
        SizedBox(
          height: 44,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _basraZones.length,
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => setState(() => _selectedZone = _basraZones[i]),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: _selectedZone == _basraZones[i] ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: _selectedZone == _basraZones[i] ? AppColors.primary : AppColors.border),
                ),
                child: Text(_basraZones[i], style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600,
                  color: _selectedZone == _basraZones[i] ? Colors.white : AppColors.textSec,
                )),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Address
        const _SectionLabel('عنوان التوصيل'),
        const SizedBox(height: 6),
        TextField(
          controller: _addressCtrl,
          decoration: _inputDecor('قرب مسجد… / خلف محل…'),
          maxLines: 2,
        ),
        const SizedBox(height: 16),

        // Date selector (next 7 days as horizontal pills)
        const _SectionLabel('موعد التوصيل المفضل'),
        const SizedBox(height: 6),
        SizedBox(
          height: 68,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: 8,
            itemBuilder: (_, i) {
              if (i == 0) {
                final selected = _scheduledDate == null;
                return GestureDetector(
                  onTap: () => setState(() => _scheduledDate = null),
                  child: _DatePill(label: 'أسرع', sub: 'وقت', selected: selected),
                );
              }
              final date = DateTime.now().add(Duration(days: i));
              final selected = _scheduledDate != null &&
                  _scheduledDate!.year == date.year &&
                  _scheduledDate!.month == date.month &&
                  _scheduledDate!.day == date.day;
              final dayNames = ['', 'الاث', 'الث', 'الأر', 'الخ', 'الج', 'الس', 'الأح'];
              final dayName = i == 1 ? 'غداً' : dayNames[date.weekday % 7];
              return GestureDetector(
                onTap: () => setState(() => _scheduledDate = date),
                child: _DatePill(label: dayName, sub: '${date.day}/${date.month}', selected: selected),
              );
            },
          ),
        ),
        const SizedBox(height: 16),

        // Notes
        const _SectionLabel('ملاحظات إضافية (اختياري)'),
        const SizedBox(height: 6),
        TextField(controller: _notesCtrl, decoration: _inputDecor('أي ملاحظات للتاجر…')),
        const SizedBox(height: 20),

        // Payment method cards
        const _SectionLabel('طريقة الدفع'),
        const SizedBox(height: 8),
        _PaymentCard(
          icon: '💵', label: 'الدفع عند الاستلام',
          subtitle: 'ادفع كاش عند وصول الطلب',
          value: 'COD', selected: _paymentMethod == 'COD',
          onTap: () => setState(() => _paymentMethod = 'COD'),
        ),
        if (availableCredit > 0) ...[
          const SizedBox(height: 8),
          _PaymentCard(
            icon: '⏰', label: 'الدفع الآجل',
            subtitle: 'المتاح: ${fmtIQD(availableCredit)}',
            value: 'Credit', selected: _paymentMethod == 'Credit',
            onTap: () => setState(() => _paymentMethod = 'Credit'),
          ),
        ],
        if (walletBalance > 0) ...[
          const SizedBox(height: 8),
          _PaymentCard(
            icon: '⭐', label: 'رصيد كارم',
            subtitle: 'الرصيد: ${fmtIQD(walletBalance)}',
            value: 'Wallet', selected: _paymentMethod == 'Wallet',
            onTap: () => setState(() => _paymentMethod = 'Wallet'),
          ),
        ],
      ],
    );
  }

  InputDecoration _inputDecor(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textTer),
    filled: true, fillColor: AppColors.surface,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  );

  // ── Step 3: Confirm ────────────────────────────────────────────────────────
  Widget _buildStep3(AsyncValue creditAsync, AsyncValue walletAsync) {
    final g = widget.group;
    final paymentLabel = {'COD': 'الدفع عند الاستلام', 'Credit': 'الدفع الآجل', 'Wallet': 'رصيد كارم'}[_paymentMethod]!;
    final pointsWillEarn = (g.total / 500).floor();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Glassmorphism summary card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.primary.withOpacity(0.15)),
            boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 6))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                    child: Center(child: Text(g.merchantName.isNotEmpty ? g.merchantName[0].toUpperCase() : 'م',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
                  ),
                  const SizedBox(width: 10),
                  Text(g.merchantName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text)),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 12),
              _ConfirmRow('المنتجات', '${g.items.length} منتج'),
              if (_selectedZone != null) _ConfirmRow('المنطقة', _selectedZone!),
              _ConfirmRow('طريقة الدفع', paymentLabel),
              if (_scheduledDate != null)
                _ConfirmRow('الموعد', '${_scheduledDate!.day}/${_scheduledDate!.month}/${_scheduledDate!.year}')
              else
                const _ConfirmRow('الموعد', 'أسرع وقت ممكن'),
              const SizedBox(height: 10),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('المجموع الفرعي', style: TextStyle(fontSize: 13, color: AppColors.textSec)),
                Text(fmtIQD(g.total), style: const TextStyle(fontSize: 13, color: AppColors.text, fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('التوصيل', style: TextStyle(fontSize: 13, color: AppColors.textSec)),
                const Text('مجاناً', style: TextStyle(fontSize: 13, color: AppColors.success, fontWeight: FontWeight.w600)),
              ]),
              const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider(height: 1, color: AppColors.border)),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('الإجمالي', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text)),
                Text(fmtIQD(g.total), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.primary)),
              ]),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Points preview
        if (pointsWillEarn > 0)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.amber.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.amber.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Text('⭐', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Text('ستربح $pointsWillEarn نقطة من هذا الطلب',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.gold)),
              ],
            ),
          ),

        const SizedBox(height: 12),
        const Center(
          child: Text('بتأكيد الطلب توافق على شروط كارم',
            style: TextStyle(fontSize: 11, color: AppColors.textTer)),
        ),
      ],
    );
  }

  // ── Bottom bar ─────────────────────────────────────────────────────────────
  Widget _buildBottomBar(AsyncValue creditAsync, AsyncValue walletAsync) {
    if (_step == 2) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        child: AnimatedBuilder(
          animation: _shakeCtrl,
          builder: (_, child) {
            final shake = math.sin(_shakeCtrl.value * math.pi * 4) * 8;
            return Transform.translate(offset: Offset(shake, 0), child: child);
          },
          child: GestureDetector(
            onTap: _placing ? null : _placeOrder,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 17),
              decoration: BoxDecoration(
                color: _placing ? AppColors.primaryLight : AppColors.primary,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.35), blurRadius: 16, offset: const Offset(0, 6))],
              ),
              child: Center(
                child: _placing
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.lock_outline, color: Colors.white, size: 18),
                          SizedBox(width: 8),
                          Text('تأكيد وإرسال الطلب', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                        ],
                      ),
              ),
            ),
          ),
        ),
      );
    }

    final canProceed = _step == 0 || (_selectedZone != null && _addressCtrl.text.isNotEmpty);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      child: GestureDetector(
        onTap: canProceed ? _advanceStep : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 17),
          decoration: BoxDecoration(
            color: canProceed ? AppColors.primary : AppColors.border,
            borderRadius: BorderRadius.circular(16),
            boxShadow: canProceed ? [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))] : [],
          ),
          child: Center(
            child: Text('التالي →',
              style: TextStyle(
                color: canProceed ? Colors.white : AppColors.textSec,
                fontSize: 16, fontWeight: FontWeight.w700,
              )),
          ),
        ),
      ),
    );
  }

  void _handleBack() {
    if (_step > 0) {
      setState(() => _step--);
    } else {
      _confirmExit();
    }
  }

  Future<bool> _onWillPop() async {
    if (_step > 0) {
      setState(() => _step--);
      return false;
    }
    return _confirmExit();
  }

  Future<bool> _confirmExit() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('هل تريد الخروج؟'),
        content: const Text('لن تفقد سلتك'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('خروج', style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (result == true && mounted) Navigator.of(context).pop();
    return false;
  }
}

// ── Animated Step Indicator ────────────────────────────────────────────────────
class _AnimatedStepIndicator extends StatelessWidget {
  final int step;
  final List<AnimationController> lineControllers;

  const _AnimatedStepIndicator({required this.step, required this.lineControllers});

  static const _labels = ['مراجعة', 'التوصيل', 'تأكيد'];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 32),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 3; i++) ...[
                _StepCircle(index: i, currentStep: step),
                if (i < 2) _AnimatedLine(controller: lineControllers[i], filled: i < step),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(3, (i) => SizedBox(
              width: 60,
              child: Text(_labels[i],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: i == step ? FontWeight.w700 : FontWeight.w500,
                  color: i <= step ? AppColors.primary : AppColors.textTer,
                )),
            )),
          ),
        ],
      ),
    );
  }
}

class _StepCircle extends StatefulWidget {
  final int index, currentStep;
  const _StepCircle({required this.index, required this.currentStep});

  @override
  State<_StepCircle> createState() => _StepCircleState();
}

class _StepCircleState extends State<_StepCircle> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _scale = Tween<double>(begin: 0.8, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack));
    if (widget.index <= widget.currentStep) _ctrl.forward();
  }

  @override
  void didUpdateWidget(covariant _StepCircle old) {
    super.didUpdateWidget(old);
    if (widget.index <= widget.currentStep && !_ctrl.isCompleted) {
      _ctrl.forward();
    }
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final done = widget.index < widget.currentStep;
    final active = widget.index == widget.currentStep;

    return ScaleTransition(
      scale: _scale,
      child: Container(
        width: 32, height: 32,
        decoration: BoxDecoration(
          color: (done || active) ? AppColors.primary : AppColors.border,
          shape: BoxShape.circle,
          boxShadow: active ? [BoxShadow(color: AppColors.primary.withOpacity(0.4), blurRadius: 10)] : [],
        ),
        child: Center(
          child: done
              ? const Icon(Icons.check, size: 16, color: Colors.white)
              : Text('${widget.index + 1}',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                    color: active ? Colors.white : AppColors.textSec)),
        ),
      ),
    );
  }
}

class _AnimatedLine extends StatelessWidget {
  final AnimationController controller;
  final bool filled;
  const _AnimatedLine({required this.controller, required this.filled});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AnimatedBuilder(
        animation: controller,
        builder: (_, __) => Container(
          height: 3,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primary, AppColors.border],
              stops: [controller.value, controller.value],
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}

// ── Animated item row in step 1 ────────────────────────────────────────────────
class _AnimatedItemRow extends StatefulWidget {
  final LocalCartItem item;
  final int index;
  const _AnimatedItemRow({required this.item, required this.index});

  @override
  State<_AnimatedItemRow> createState() => _AnimatedItemRowState();
}

class _AnimatedItemRowState extends State<_AnimatedItemRow> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    Future.delayed(Duration(milliseconds: 50 * widget.index), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final p = widget.item.product;
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: AppColors.bg, borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: (p.imageUrl != null && p.imageUrl!.isNotEmpty)
                    ? ClipRRect(borderRadius: BorderRadius.circular(10),
                        child: Image.network(p.imageUrl!, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Center(child: Text(p.nameAr.isNotEmpty ? p.nameAr[0] : '?'))))
                    : Center(child: Text(p.nameAr.isNotEmpty ? p.nameAr[0] : '?', style: const TextStyle(fontSize: 18))),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.nameAr, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
                    Text(fmtIQD(p.effectivePrice), style: const TextStyle(fontSize: 11, color: AppColors.textSec)),
                  ],
                ),
              ),
              Text('${widget.item.quantity}×', style: const TextStyle(fontSize: 13, color: AppColors.textSec)),
              const SizedBox(width: 8),
              Text(fmtIQD(p.effectivePrice * widget.item.quantity),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Payment Card ───────────────────────────────────────────────────────────────
class _PaymentCard extends StatelessWidget {
  final String icon, label, subtitle, value;
  final bool selected;
  final VoidCallback onTap;

  const _PaymentCard({
    required this.icon, required this.label, required this.subtitle,
    required this.value, required this.selected, required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: selected ? AppColors.primaryPale : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: selected ? AppColors.primary : AppColors.border, width: selected ? 1.5 : 1),
        boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(selected ? 0.1 : 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                color: selected ? AppColors.primary : AppColors.text)),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSec)),
            ],
          )),
          if (selected)
            const Icon(Icons.check_circle, color: AppColors.primary, size: 22),
        ],
      ),
    ),
  );
}

// ── Date Pill ──────────────────────────────────────────────────────────────────
class _DatePill extends StatelessWidget {
  final String label, sub;
  final bool selected;
  const _DatePill({required this.label, required this.sub, required this.selected});

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 150),
    margin: const EdgeInsets.only(right: 8),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: selected ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: selected ? AppColors.primary : AppColors.border),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: selected ? Colors.white : AppColors.text)),
        Text(sub, style: TextStyle(fontSize: 10, color: selected ? Colors.white.withOpacity(0.8) : AppColors.textSec)),
      ],
    ),
  );
}

// ── Confirm Row ────────────────────────────────────────────────────────────────
class _ConfirmRow extends StatelessWidget {
  final String label, value;
  const _ConfirmRow(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSec)),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
      ],
    ),
  );
}

// ── Section Label ──────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(text,
    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSec));
}

// Private providers
final _checkoutCreditProvider = FutureProvider<Map<String, dynamic>>((ref) => ApiService.getCredit());
final _checkoutWalletProvider = FutureProvider<Map<String, dynamic>>((ref) => ApiService.getWallet());
