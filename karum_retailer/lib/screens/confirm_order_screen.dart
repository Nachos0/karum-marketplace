import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/profile/profile_requirements.dart';
import '../providers/api_providers.dart';
import '../providers/cart_provider.dart';
import '../theme.dart';
import '../widgets/merchant_logo.dart';
import '../widgets/pressable.dart';

class ConfirmOrderScreen extends ConsumerStatefulWidget {
  final String merchantId;
  final String? deliveryAddress;
  const ConfirmOrderScreen({
    super.key,
    required this.merchantId,
    this.deliveryAddress,
  });

  @override
  ConsumerState<ConfirmOrderScreen> createState() => _ConfirmOrderScreenState();
}

class _ConfirmOrderScreenState extends ConsumerState<ConfirmOrderScreen> {
  int _seconds = 15;
  Timer? _timer;
  bool _finalized = false;
  bool _submitting = false;
  late final String _idempotencyKey;
  late final List<CartItem> _lines;
  late final int _subtotal;
  late final int _delivery;
  late final int _total;
  String _payMethod = 'COD';

  bool _isGuid(String value) {
    // Accept canonical UUID shape used in DB seeds (version bits are not enforced here).
    final re = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    return re.hasMatch(value);
  }

  @override
  void initState() {
    super.initState();
    final cart = ref.read(cartProvider);
    final group = cart.groupForMerchant(widget.merchantId);
    _lines = group?.lines ?? [];
    _subtotal = group?.subtotal ?? 0;
    _delivery = group?.deliveryCost ?? 0;
    _total = group?.total ?? 0;
    _idempotencyKey =
        'chk_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(1 << 32)}';
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _seconds--);
      if (_seconds <= 0) {
        t.cancel();
        _finalize();
      }
    });
  }

  Future<void> _finalize() async {
    if (_finalized || _submitting) return;
    if (!_isGuid(widget.merchantId) ||
        _lines.any((l) => !_isGuid(l.productId))) {
      final badIds = <String>[
        if (!_isGuid(widget.merchantId)) 'merchant:${widget.merchantId}',
        ..._lines
            .where((l) => !_isGuid(l.productId))
            .map((l) => 'product:${l.productId}'),
      ].join(', ');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تعذّر إتمام الطلب: بيانات غير صالحة للخادم ($badIds). تأكد أن التطبيق متصل بالـ API الصحيح وأعد فتح السلة.',
            style: AppTheme.cairo(fontSize: 12, color: Colors.white),
          ),
        ),
      );
      return;
    }
    final group = ref.read(cartProvider).groupForMerchant(widget.merchantId);
    final minOrder = group?.minOrder ?? 0;
    final subtotal = group?.subtotal ?? _subtotal;
    if (minOrder > 0 && subtotal < minOrder) {
      final msg =
          'الحد الأدنى للطلب ${fmtIQD(minOrder)} د.ع. مجموعك الحالي ${fmtIQD(subtotal)} د.ع';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            msg,
            style: AppTheme.cairo(fontSize: 12, color: Colors.white),
          ),
        ),
      );
      return;
    }
    final retailerAsync = ref.read(retailerMeProvider);
    final profileCheck = ProfileRequirements.validate(
      retailerAsync.valueOrNull,
    );
    if (retailerAsync.isLoading) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'جاري تحميل بيانات الحساب، يرجى الانتظار',
            style: AppTheme.cairo(fontSize: 12, color: Colors.white),
          ),
        ),
      );
      return;
    }
    if (retailerAsync.hasError || !profileCheck.isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            profileCheck.message ?? 'بيانات الحساب غير صالحة لإتمام الطلب',
            style: AppTheme.cairo(fontSize: 12, color: Colors.white),
          ),
        ),
      );
      return;
    }
    final computedAddress = (widget.deliveryAddress?.trim().isNotEmpty == true)
        ? widget.deliveryAddress!.trim()
        : (profileCheck.location ?? '');
    if (computedAddress.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'عنوان التوصيل مطلوب قبل إرسال الطلب',
            style: AppTheme.cairo(fontSize: 12, color: Colors.white),
          ),
        ),
      );
      return;
    }

    _finalized = true;
    _timer?.cancel();
    setState(() => _submitting = true);

    final items = _lines
        .map(
          (l) => {
            'productId': l.productId,
            'quantity': l.qty,
            'unitPriceIQD': l.price,
          },
        )
        .toList();

    final result = await ref
        .read(orderSubmitProvider.notifier)
        .submit(
          merchantId: widget.merchantId,
          items: items,
          paymentMethod: _payMethod,
          deliveryAddress: computedAddress,
          idempotencyKey: _idempotencyKey,
        );

    if (!mounted) return;

    if (result == null || result['success'] == false) {
      _finalized = false;
      setState(() => _submitting = false);
      final msg =
          result?['message']?.toString() ?? 'تعذّر إرسال الطلب. حاول مجدداً.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            msg,
            style: AppTheme.cairo(fontSize: 12, color: Colors.white),
          ),
        ),
      );
      return;
    }

    ref.read(cartProvider.notifier).clearMerchantItems(widget.merchantId);
    // Invalidate orders list so it refreshes on next view
    ref.invalidate(ordersProvider);

    final data = result['data'] as Map<String, dynamic>? ?? const {};
    final orderId =
        data['orderNumber']?.toString() ??
        data['orderId']?.toString() ??
        'جديد';
    context.go('/success?id=$orderId');
  }

  void _cancel() {
    _timer?.cancel();
    if (mounted) context.pop();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final liveGroup = cart.groupForMerchant(widget.merchantId);
    if (liveGroup == null) {
      return Scaffold(
        backgroundColor: AppTheme.bg,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'الطلب غير موجود في السلة',
                    style: AppTheme.cairo(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Pressable(
                    onTap: () => context.go('/cart'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.line),
                      ),
                      child: Text(
                        'العودة إلى السلة',
                        style: AppTheme.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final m = liveGroup.merchant;
    final retailerAsync = ref.watch(retailerMeProvider);
    final retailer = retailerAsync.valueOrNull;
    final profileCheck = ProfileRequirements.validate(retailer);
    final urgent = _seconds <= 5;
    final pct = (15 - _seconds) / 15.0;
    final urgentColor = const Color(0xFFFF7A5C);
    final countdown = arnFormat(_seconds).padLeft(2, '٠');

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
              color: AppTheme.bg,
              child: Column(
                children: [
                  Text(
                    'مراجعة الطلب',
                    style: AppTheme.mono(
                      fontSize: 10,
                      color: AppTheme.ink3,
                      letterSpacing: 0.18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'تأكد قبل الإرسال',
                    style: AppTheme.cairo(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                      decoration: BoxDecoration(
                        color: AppTheme.ink,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'سيتم إرسال الطلب خلال',
                            style: AppTheme.mono(
                              fontSize: 10,
                              color: Colors.white.withValues(alpha: 0.65),
                              letterSpacing: 0.18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 250),
                                style: AppTheme.mono(
                                  fontSize: 54,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -2,
                                  color: urgent ? urgentColor : Colors.white,
                                ),
                                child: Text(countdown),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'ثانية',
                                style: AppTheme.cairo(
                                  fontSize: 14,
                                  color: Colors.white.withValues(alpha: 0.65),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              height: 5,
                              child: LinearProgressIndicator(
                                value: pct,
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.12,
                                ),
                                valueColor: AlwaysStoppedAnimation(
                                  urgent ? urgentColor : AppTheme.brand,
                                ),
                                minHeight: 5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'اضغط تمام للإرسال الآن، أو إلغاء للرجوع للسلة دون إرسال.',
                            textAlign: TextAlign.center,
                            style: AppTheme.cairo(
                              fontSize: 11,
                              color: Colors.white.withValues(alpha: 0.7),
                              height: 1.55,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.line),
                      ),
                      child: Row(
                        children: [
                          MerchantLogo(merchant: m, size: 42),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m.short,
                                  style: AppTheme.cairo(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.local_shipping_outlined,
                                      size: 11,
                                      color: AppTheme.ink3,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'توصيل ${m.delivery}',
                                      style: AppTheme.cairo(
                                        fontSize: 10.5,
                                        color: AppTheme.ink3,
                                      ),
                                    ),
                                    Container(
                                      width: 2,
                                      height: 2,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                      ),
                                      decoration: const BoxDecoration(
                                        color: AppTheme.ink4,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    Text(
                                      (retailer?.city?.trim().isNotEmpty ==
                                              true)
                                          ? retailer!.city!.trim()
                                          : 'المدينة غير متوفرة',
                                      style: AppTheme.cairo(
                                        fontSize: 10.5,
                                        color: AppTheme.ink3,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (retailerAsync.isLoading)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          'جاري تحميل بيانات الحساب قبل الإرسال...',
                          style: AppTheme.cairo(
                            fontSize: 11,
                            color: AppTheme.ink3,
                          ),
                        ),
                      ),
                    if (retailerAsync.hasError || !profileCheck.isValid)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          profileCheck.message ??
                              'لا يمكن إرسال الطلب بدون بيانات حساب مكتملة',
                          style: AppTheme.cairo(
                            fontSize: 11,
                            color: AppTheme.red,
                          ),
                        ),
                      ),

                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.line),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                            color: AppTheme.surface2,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'منتجات الطلب',
                                  style: AppTheme.cairo(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  '${arnFormat(_lines.fold(0, (s, l) => s + l.qty))} قطعة',
                                  style: AppTheme.mono(
                                    fontSize: 11,
                                    color: AppTheme.ink3,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1, color: AppTheme.line),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                            child: Column(
                              children: _lines
                                  .map(
                                    (l) => Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 10,
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 42,
                                            height: 42,
                                            decoration: BoxDecoration(
                                              color: AppTheme.surface2,
                                              borderRadius:
                                                  BorderRadius.circular(9),
                                            ),
                                            child: Center(
                                              child: Text(
                                                l.emoji,
                                                style: const TextStyle(
                                                  fontSize: 22,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  l.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: AppTheme.cairo(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    height: 1.3,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  '${l.brand} · ×${arnFormat(l.qty)}',
                                                  style: AppTheme.cairo(
                                                    fontSize: 10,
                                                    color: AppTheme.ink3,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Text(
                                            fmtIQD(l.price * l.qty),
                                            style: AppTheme.mono(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.line),
                      ),
                      child: Column(
                        children: [
                          _Row('المجموع الفرعي', '${fmtIQD(_subtotal)} د.ع'),
                          const SizedBox(height: 5),
                          _Row(
                            'التوصيل',
                            _delivery == 0
                                ? 'مجاني'
                                : '${fmtIQD(_delivery)} د.ع',
                            valueColor: _delivery == 0 ? AppTheme.green : null,
                          ),
                          const SizedBox(height: 8),
                          const Divider(color: AppTheme.line, height: 1),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                'الإجمالي',
                                style: AppTheme.cairo(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    fmtIQD(_total),
                                    style: AppTheme.mono(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'د.ع',
                                    style: AppTheme.cairo(
                                      fontSize: 11,
                                      color: AppTheme.ink3,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      decoration: BoxDecoration(
                        color: AppTheme.brandTint,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE6C8B0)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline,
                            size: 14,
                            color: AppTheme.brand2,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'بعد انتهاء العدّاد سيُرسل الطلب تلقائياً للموزّع ولا يمكن إلغاؤه.',
                              style: AppTheme.cairo(
                                fontSize: 11,
                                color: AppTheme.brand2,
                                fontWeight: FontWeight.w600,
                                height: 1.55,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              decoration: const BoxDecoration(
                color: AppTheme.surface,
                border: Border(top: BorderSide(color: AppTheme.line)),
              ),
              child: Row(
                children: [
                  Pressable(
                    onTap: _cancel,
                    child: Container(
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(color: AppTheme.line, width: 1.5),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.close,
                            size: 14,
                            color: AppTheme.red,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'إلغاء',
                            style: AppTheme.cairo(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Pressable(
                      onTap:
                          (!retailerAsync.isLoading &&
                              !retailerAsync.hasError &&
                              profileCheck.isValid)
                          ? _finalize
                          : null,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        height: 50,
                        decoration: BoxDecoration(
                          color:
                              (!retailerAsync.isLoading &&
                                  !retailerAsync.hasError &&
                                  profileCheck.isValid)
                              ? (urgent
                                    ? const Color(0xFFFF7A5C)
                                    : AppTheme.brand)
                              : AppTheme.surface3,
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: _submitting
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'تمام · إرسال الآن',
                                    style: AppTheme.cairo(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.22,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      countdown,
                                      style: AppTheme.mono(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _Row(this.label, this.value, {this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTheme.cairo(fontSize: 11, color: AppTheme.ink3)),
        Text(
          value,
          style: AppTheme.mono(
            fontSize: 11,
            color: valueColor ?? AppTheme.ink2,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
