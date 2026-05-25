import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/profile/profile_requirements.dart';
import '../data/api_models.dart';
import '../providers/api_providers.dart';
import '../providers/cart_provider.dart';
import '../theme.dart';
import '../widgets/merchant_logo.dart';
import '../widgets/pressable.dart';
import '../widgets/soon_badge.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  final String merchantId;
  const CheckoutScreen({super.key, required this.merchantId});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  String _pay = 'cash';
  String? _selectedAddressId;

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final group = cart.groupForMerchant(widget.merchantId);
    if (group == null) {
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
                    'لا يوجد طلب لهذا الموزّع في السلة',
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

    final grand = group.total;
    final m = group.merchant;
    final retailerAsync = ref.watch(retailerMeProvider);
    final retailer = retailerAsync.valueOrNull;
    final profileCheck = ProfileRequirements.validate(retailer);
    final addressesAsync = ref.watch(addressesProvider);
    final addresses = addressesAsync.valueOrNull ?? const <ApiAddress>[];
    ApiAddress? defaultAddress;
    for (final a in addresses) {
      if (a.isDefault) {
        defaultAddress = a;
        break;
      }
    }
    ApiAddress? selected;
    for (final a in addresses) {
      if (a.id == _selectedAddressId) {
        selected = a;
        break;
      }
    }
    selected ??= defaultAddress;
    final profileLocation =
        profileCheck.location ??
        (retailer?.address?.trim().isNotEmpty == true
            ? retailer!.address!.trim()
            : (retailer?.city ?? '').trim());
    final shownAddress = selected?.fullAddress ?? profileLocation;
    final shownPhone = selected?.contactPhone ?? (retailer?.phone ?? '').trim();
    final canProceed =
        !retailerAsync.isLoading &&
        !retailerAsync.hasError &&
        profileCheck.isValid &&
        shownAddress.trim().isNotEmpty &&
        shownPhone.isNotEmpty;

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: AppTheme.bg,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Row(
                children: [
                  Pressable(
                    onTap: () => context.pop(),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: AppTheme.line),
                      ),
                      child: const Icon(
                        Icons.arrow_forward,
                        size: 16,
                        color: AppTheme.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تقديم طلب · ${m.short}',
                        style: AppTheme.cairo(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Stepper(),
                    const SizedBox(height: 14),

                    _SectionTitle(
                      'عنوان التوصيل',
                      action: 'تغيير',
                      onActionTap: () {
                        showModalBottomSheet(
                          context: context,
                          builder: (_) => SafeArea(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(height: 8),
                                Container(
                                  width: 38,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: AppTheme.line,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'اختر عنوان التوصيل',
                                  style: AppTheme.cairo(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                if (addresses.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Pressable(
                                      onTap: () {
                                        Navigator.of(context).pop();
                                        context.push('/addresses');
                                      },
                                      child: Container(
                                        height: 42,
                                        decoration: BoxDecoration(
                                          color: AppTheme.brand,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            'إضافة عنوان جديد',
                                            style: AppTheme.cairo(
                                              fontSize: 12.5,
                                              color: Colors.white,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  Flexible(
                                    child: ListView(
                                      shrinkWrap: true,
                                      children: addresses
                                          .map(
                                            (a) => ListTile(
                                              title: Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      a.label,
                                                      style: AppTheme.cairo(
                                                        fontSize: 12.5,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                  if (a.isDefault)
                                                    Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 7,
                                                            vertical: 2,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color:
                                                            AppTheme.brandTint,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              99,
                                                            ),
                                                      ),
                                                      child: Text(
                                                        'افتراضي',
                                                        style: AppTheme.cairo(
                                                          fontSize: 10.5,
                                                          color: AppTheme.brand,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              subtitle: Text(
                                                a.fullAddress,
                                                style: AppTheme.cairo(
                                                  fontSize: 11,
                                                ),
                                              ),
                                              trailing:
                                                  a.id == (selected?.id ?? '')
                                                  ? const Icon(
                                                      Icons.check,
                                                      color: AppTheme.brand,
                                                    )
                                                  : null,
                                              onTap: () {
                                                setState(
                                                  () =>
                                                      _selectedAddressId = a.id,
                                                );
                                                Navigator.of(context).pop();
                                              },
                                            ),
                                          )
                                          .toList(),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.line),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppTheme.brandTint,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.location_on_outlined,
                              size: 18,
                              color: AppTheme.brand,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        selected?.label ??
                                            (retailer?.shopName
                                                        .trim()
                                                        .isNotEmpty ==
                                                    true
                                                ? retailer!.shopName
                                                : 'اسم المتجر غير متوفر'),
                                        style: AppTheme.cairo(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    if (selected?.isDefault == true)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.brandTint,
                                          borderRadius: BorderRadius.circular(
                                            99,
                                          ),
                                        ),
                                        child: Text(
                                          'افتراضي',
                                          style: AppTheme.cairo(
                                            fontSize: 10.5,
                                            color: AppTheme.brand,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  shownAddress.trim().isNotEmpty
                                      ? shownAddress
                                      : 'لا يوجد عنوان توصيل',
                                  style: AppTheme.cairo(
                                    fontSize: 11,
                                    color: AppTheme.ink3,
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  shownPhone.isNotEmpty
                                      ? shownPhone
                                      : 'لا يوجد رقم تواصل',
                                  style: AppTheme.mono(
                                    fontSize: 11,
                                    color: AppTheme.ink3,
                                  ),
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
                          'جاري تحميل بيانات الحساب قبل المتابعة...',
                          style: AppTheme.cairo(
                            fontSize: 11,
                            color: AppTheme.ink3,
                          ),
                        ),
                      ),
                    if (retailerAsync.hasError)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          'تعذر تحميل بيانات الحساب. لا يمكن إكمال الطلب الآن.',
                          style: AppTheme.cairo(
                            fontSize: 11,
                            color: AppTheme.red,
                          ),
                        ),
                      ),
                    if (!retailerAsync.isLoading &&
                        !retailerAsync.hasError &&
                        !profileCheck.isValid)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          profileCheck.message ?? 'بيانات الحساب غير مكتملة',
                          style: AppTheme.cairo(
                            fontSize: 11,
                            color: AppTheme.red,
                          ),
                        ),
                      ),
                    if (addressesAsync.hasError)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          'تعذر تحميل العناوين. راجع بيانات الحساب ثم أعد المحاولة.',
                          style: AppTheme.cairo(
                            fontSize: 11,
                            color: AppTheme.red,
                          ),
                        ),
                      ),

                    _SectionTitle('طريقة الدفع'),
                    const SizedBox(height: 8),
                    Column(
                      children: [
                        _PayOpt(
                          selected: _pay == 'cash',
                          onTap: () => setState(() => _pay = 'cash'),
                          icon: Icons.payments_outlined,
                          title: 'نقداً عند الاستلام',
                          sub: 'الأكثر استخداماً',
                        ),
                        const SizedBox(height: 8),
                        _PayOpt(
                          selected: false,
                          onTap: null,
                          icon: Icons.account_balance_wallet_outlined,
                          title: 'آجل ٣٠ يوماً (كارم Pay)',
                          sub: 'قريباً — قيد التطوير',
                          soon: true,
                        ),
                        const SizedBox(height: 8),
                        _PayOpt(
                          selected: false,
                          onTap: null,
                          icon: Icons.credit_card_outlined,
                          title: 'بطاقة الكي‑كارد',
                          sub: 'قريباً — قيد التطوير',
                          soon: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    _SectionTitle('تفاصيل الطلب'),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.line),
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: AppTheme.surface2,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Row(
                              children: [
                                MerchantLogo(merchant: m, size: 34),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        m.short,
                                        style: AppTheme.cairo(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${arnFormat(group.lines.length)} منتج · ${m.delivery}',
                                        style: AppTheme.cairo(
                                          fontSize: 10,
                                          color: AppTheme.ink3,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Wrap(
                                        spacing: 4,
                                        children: [
                                          _Chip(
                                            'المجموع: ${fmtIQD(group.subtotal)}',
                                          ),
                                          _Chip(
                                            group.deliveryCost == 0
                                                ? 'التوصيل: مجاني'
                                                : 'التوصيل: ${fmtIQD(group.deliveryCost)}',
                                            green: group.deliveryCost == 0,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      fmtIQD(group.total),
                                      style: AppTheme.mono(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    Text(
                                      'د.ع',
                                      style: AppTheme.cairo(
                                        fontSize: 9,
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

                    Pressable(
                      onTap: () {},
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.line,
                            style: BorderStyle.solid,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.local_offer_outlined,
                              size: 15,
                              color: AppTheme.brand,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'أدخل كود خصم',
                                style: AppTheme.cairo(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              'إضافة',
                              style: AppTheme.cairo(
                                fontSize: 11,
                                color: AppTheme.brand,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        'إجمالي هذا الطلب',
                        style: AppTheme.cairo(
                          fontSize: 11,
                          color: AppTheme.ink3,
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            fmtIQD(grand),
                            style: AppTheme.mono(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'د.ع',
                            style: AppTheme.cairo(
                              fontSize: 11,
                              color: AppTheme.ink3,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Pressable(
                    onTap: canProceed
                        ? () {
                            if (selected == null && addresses.isNotEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'يرجى اختيار عنوان توصيل أولاً',
                                    style: AppTheme.cairo(
                                      fontSize: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              );
                              return;
                            }
                            if (retailerAsync.isLoading) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'جاري تحميل بيانات الحساب، يرجى الانتظار',
                                    style: AppTheme.cairo(
                                      fontSize: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              );
                              return;
                            }
                            if (retailerAsync.hasError ||
                                !profileCheck.isValid) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    profileCheck.message ??
                                        'بيانات الحساب غير صالحة للطلب',
                                    style: AppTheme.cairo(
                                      fontSize: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              );
                              return;
                            }
                            final address = shownAddress.trim();
                            if (address.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'عنوان التوصيل مطلوب قبل المتابعة',
                                    style: AppTheme.cairo(
                                      fontSize: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              );
                              return;
                            }
                            final encoded = Uri.encodeComponent(address);
                            context.push(
                              '/confirm-order/${widget.merchantId}?deliveryAddress=$encoded',
                            );
                          }
                        : null,
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: canProceed ? m.color : AppTheme.surface3,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'تأكيد طلب ${m.short}',
                            style: AppTheme.cairo(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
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

class _Stepper extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const steps = [
      (label: 'السلة', done: true, now: false),
      (label: 'الدفع', done: false, now: true),
      (label: 'تأكيد', done: false, now: false),
    ];
    return Row(
      children: [
        for (int i = 0; i < steps.length; i++) ...[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: steps[i].done
                      ? AppTheme.green
                      : steps[i].now
                      ? AppTheme.brand
                      : AppTheme.surface3,
                  shape: BoxShape.circle,
                ),
                child: steps[i].done
                    ? const Icon(
                        Icons.check_rounded,
                        size: 11,
                        color: Colors.white,
                      )
                    : Center(
                        child: Text(
                          arnFormat(i + 1),
                          style: AppTheme.mono(
                            fontSize: 9,
                            color: Colors.white,
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 5),
              Text(
                steps[i].label,
                style: AppTheme.cairo(
                  fontSize: 11,
                  fontWeight: steps[i].now ? FontWeight.w700 : FontWeight.w600,
                  color: steps[i].done
                      ? AppTheme.green
                      : steps[i].now
                      ? AppTheme.brand
                      : AppTheme.ink3,
                ),
              ),
            ],
          ),
          if (i < steps.length - 1)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                color: steps[i].done ? AppTheme.green : AppTheme.line,
              ),
            ),
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onActionTap;
  const _SectionTitle(this.title, {this.action, this.onActionTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: AppTheme.cairo(fontSize: 12.5, fontWeight: FontWeight.w800),
        ),
        if (action != null)
          Pressable(
            onTap: onActionTap,
            child: Text(
              action!,
              style: AppTheme.cairo(
                fontSize: 11,
                color: AppTheme.brand,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

class _PayOpt extends StatelessWidget {
  final bool selected;
  final VoidCallback? onTap;
  final IconData icon;
  final String title;
  final String sub;
  final bool soon;

  const _PayOpt({
    required this.selected,
    required this.onTap,
    required this.icon,
    required this.title,
    required this.sub,
    this.soon = false,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
        decoration: BoxDecoration(
          color: selected ? AppTheme.brandTint : AppTheme.surface2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppTheme.brand : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppTheme.brand : AppTheme.line,
                  width: 2,
                ),
                color: selected ? AppTheme.brand : Colors.transparent,
                boxShadow: selected
                    ? [
                        const BoxShadow(
                          color: Colors.white,
                          spreadRadius: 2,
                          blurRadius: 0,
                        ),
                      ]
                    : null,
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 18, color: AppTheme.ink2),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: AppTheme.cairo(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (soon) ...[
                        const SizedBox(width: 6),
                        const SoonBadge(),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sub,
                    style: AppTheme.cairo(fontSize: 10.5, color: AppTheme.ink3),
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

class _Chip extends StatelessWidget {
  final String label;
  final bool green;
  const _Chip(this.label, {this.green = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: green ? AppTheme.greenSoft : Colors.white,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: AppTheme.mono(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: green ? AppTheme.green : AppTheme.ink2,
        ),
      ),
    );
  }
}
