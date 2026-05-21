import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/arabic.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/providers/app_providers.dart';
import '../../core/models/local_cart_item.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/widgets/press_scale.dart';
import '../../core/widgets/karum_toast.dart';

// ── Providers ─────────────────────────────────────────────────────────────────

final _stepProvider = StateProvider<int>((ref) => 0); // 0=details, 1=confirm
final _paymentProvider = StateProvider<String>((ref) => 'COD');
final _addressProvider = StateProvider<String>((ref) => '');
final _notesProvider = StateProvider<String>((ref) => '');
final _submittingProvider = StateProvider<bool>((ref) => false);
// index of group currently being confirmed (step 1)
final _confirmIndexProvider = StateProvider<int>((ref) => 0);

// ── Screen ────────────────────────────────────────────────────────────────────

class CheckoutScreen extends ConsumerWidget {
  const CheckoutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final step = ref.watch(_stepProvider);

    return PopScope(
      canPop: step == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && step == 1) {
          ref.read(_stepProvider.notifier).state = 0;
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.bg,
        appBar: _CheckoutAppBar(step: step),
        body: step == 0
            ? _DetailsStep()
            : _ConfirmStep(),
      ),
    );
  }
}

// ── App bar ───────────────────────────────────────────────────────────────────

class _CheckoutAppBar extends ConsumerWidget implements PreferredSizeWidget {
  final int step;
  const _CheckoutAppBar({required this.step});

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppBar(
      backgroundColor: AppColors.surface,
      elevation: 0,
      centerTitle: true,
      leading: PressScale(
        onTap: () {
          if (step == 1) {
            ref.read(_stepProvider.notifier).state = 0;
          } else {
            Navigator.of(context).pop();
          }
        },
        child: Icon(Icons.arrow_forward_ios_rounded,
            color: AppColors.ink, size: 18),
      ),
      title: Column(
        children: [
          Text(Ar.checkoutTitle, style: AppTypography.h1),
          _StepIndicator(step: step),
        ],
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  final int step;
  const _StepIndicator({required this.step});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Dot(label: Ar.stepCart, active: step == 0, done: true),
        _Line(filled: step >= 1),
        _Dot(label: Ar.stepPayment, active: step == 0, done: false),
        _Line(filled: step >= 1),
        _Dot(label: Ar.stepConfirm, active: step == 1, done: false),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  final String label;
  final bool active;
  final bool done;
  const _Dot({required this.label, required this.active, required this.done});

  @override
  Widget build(BuildContext context) {
    final color = (active || done) ? AppColors.brand : AppColors.ink4;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(height: 2),
        Text(label,
            style: AppTypography.metaXs.copyWith(
                color: color, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  final bool filled;
  const _Line({required this.filled});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 1,
      color: filled ? AppColors.brand : AppColors.line,
      margin: const EdgeInsets.only(bottom: 10),
    );
  }
}

// ── Step 0: Details (address + payment) ──────────────────────────────────────

class _DetailsStep extends ConsumerStatefulWidget {
  const _DetailsStep();

  @override
  ConsumerState<_DetailsStep> createState() => _DetailsStepState();
}

class _DetailsStepState extends ConsumerState<_DetailsStep> {
  late final TextEditingController _addrCtrl;
  late final TextEditingController _notesCtrl;

  @override
  void initState() {
    super.initState();
    _addrCtrl = TextEditingController(text: ref.read(_addressProvider));
    _notesCtrl = TextEditingController(text: ref.read(_notesProvider));
  }

  @override
  void dispose() {
    _addrCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final groups = ref.read(cartProvider.notifier).groups;
    final grandTotal = groups.fold<int>(0, (s, g) => s + g.total.round());
    final payment = ref.watch(_paymentProvider);

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Address
                Text(Ar.deliveryAddress, style: AppTypography.h2),
                SizedBox(height: AppSpacing.sm),
                _TextField(
                  controller: _addrCtrl,
                  hint: Ar.addressHint,
                  maxLines: 3,
                  onChanged: (v) =>
                      ref.read(_addressProvider.notifier).state = v,
                ),
                SizedBox(height: AppSpacing.lg),

                // Payment
                Text(Ar.paymentMethod, style: AppTypography.h2),
                SizedBox(height: AppSpacing.sm),
                _PaymentTile(
                  label: Ar.cashOnDelivery,
                  sub: Ar.cashSub,
                  icon: Icons.payments_outlined,
                  value: 'COD',
                  selected: payment == 'COD',
                  onTap: () =>
                      ref.read(_paymentProvider.notifier).state = 'COD',
                ),
                SizedBox(height: AppSpacing.sm),
                _PaymentTile(
                  label: Ar.karumPay,
                  sub: Ar.karumPaySoon,
                  icon: Icons.credit_card_rounded,
                  value: 'karum_pay',
                  selected: payment == 'karum_pay',
                  onTap: null, // soon
                  soon: true,
                ),
                SizedBox(height: AppSpacing.lg),

                // Order summary
                Text(Ar.orderDetails, style: AppTypography.h2),
                SizedBox(height: AppSpacing.sm),
                ...groups.map((g) => _GroupSummaryRow(group: g)),
                SizedBox(height: AppSpacing.sm),
                Divider(color: AppColors.line),
                SizedBox(height: AppSpacing.sm),
                _TotalRow(
                    label: Ar.totalAllOrders,
                    value: MoneyFormatter.fmtIQDFull(grandTotal),
                    bold: true),
              ],
            ),
          ),
        ),
        _DetailsBar(addrCtrl: _addrCtrl),
      ],
    );
  }
}

class _TextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final int maxLines;
  final ValueChanged<String> onChanged;

  const _TextField({
    required this.controller,
    required this.hint,
    required this.maxLines,
    required this.onChanged,
  });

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
        onChanged: onChanged,
        maxLines: maxLines,
        textDirection: TextDirection.rtl,
        style: AppTypography.body,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: AppTypography.body.copyWith(color: AppColors.ink4),
          border: InputBorder.none,
          contentPadding: EdgeInsets.all(AppSpacing.md12),
        ),
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  final String label;
  final String sub;
  final IconData icon;
  final String value;
  final bool selected;
  final VoidCallback? onTap;
  final bool soon;

  const _PaymentTile({
    required this.label,
    required this.sub,
    required this.icon,
    required this.value,
    required this.selected,
    required this.onTap,
    this.soon = false,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.all(AppSpacing.md12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.allChip,
          border: Border.all(
            color: selected ? AppColors.brand : AppColors.line,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                size: 22,
                color: soon
                    ? AppColors.ink4
                    : selected
                        ? AppColors.brand
                        : AppColors.ink2),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: AppTypography.bodyMd.copyWith(
                          color: soon ? AppColors.ink4 : AppColors.ink)),
                  Text(sub,
                      style: AppTypography.bodySm
                          .copyWith(color: AppColors.ink3)),
                ],
              ),
            ),
            if (selected && !soon)
              Icon(Icons.check_circle_rounded,
                  color: AppColors.brand, size: 20),
            if (soon)
              Container(
                padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.brandSoft,
                  borderRadius: AppRadius.allPill,
                ),
                child: Text('قريباً',
                    style: AppTypography.metaXs
                        .copyWith(color: AppColors.brand)),
              ),
          ],
        ),
      ),
    );
  }
}

class _GroupSummaryRow extends StatelessWidget {
  final CartGroup group;
  const _GroupSummaryRow({required this.group});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Text(group.merchantName,
              style: AppTypography.bodySm.copyWith(color: AppColors.ink3)),
          const Spacer(),
          Text(
            MoneyFormatter.fmtIQDFull(group.total.round()),
            style: AppTypography.monoPrice,
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _TotalRow(
      {required this.label, required this.value, this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label,
            style: bold
                ? AppTypography.bodyMd
                : AppTypography.bodySm.copyWith(color: AppColors.ink3)),
        const Spacer(),
        Text(value,
            style: bold
                ? AppTypography.monoPriceLg
                : AppTypography.monoPrice),
      ],
    );
  }
}

class _DetailsBar extends ConsumerWidget {
  final TextEditingController addrCtrl;
  const _DetailsBar({required this.addrCtrl});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg, vertical: AppSpacing.md),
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
          onTap: () {
            if (addrCtrl.text.trim().isEmpty) {
              KarumToast.show(context, Ar.deliveryAddress, isError: true);
              return;
            }
            ref.read(_confirmIndexProvider.notifier).state = 0;
            ref.read(_stepProvider.notifier).state = 1;
          },
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.brand,
              borderRadius: AppRadius.allBtn,
            ),
            alignment: Alignment.center,
            child: Text(
              Ar.confirmOrders,
              style: AppTypography.btnPrimary
                  .copyWith(color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Step 1: Confirm (15s countdown per group) ─────────────────────────────────

class _ConfirmStep extends ConsumerWidget {
  const _ConfirmStep();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.read(cartProvider.notifier).groups;
    final idx = ref.watch(_confirmIndexProvider);

    if (groups.isEmpty) return const SizedBox.shrink();
    final group = groups[idx];

    return _ConfirmGroupView(
      group: group,
      groupIndex: idx,
      totalGroups: groups.length,
    );
  }
}

class _ConfirmGroupView extends ConsumerStatefulWidget {
  final CartGroup group;
  final int groupIndex;
  final int totalGroups;

  const _ConfirmGroupView({
    required this.group,
    required this.groupIndex,
    required this.totalGroups,
  });

  @override
  ConsumerState<_ConfirmGroupView> createState() => _ConfirmGroupViewState();
}

class _ConfirmGroupViewState extends ConsumerState<_ConfirmGroupView> {
  late int _remaining;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _remaining = AppConstants.confirmCountdownSec;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _remaining--);
      if (_remaining <= 0) {
        _timer?.cancel();
        _submitOrder(auto: true);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _submitOrder({bool auto = false}) async {
    _timer?.cancel();
    if (!mounted) return;
    ref.read(_submittingProvider.notifier).state = true;

    final address = ref.read(_addressProvider);
    final payment = ref.read(_paymentProvider);

    final body = {
      'merchantId': widget.group.merchantId,
      'items': widget.group.items
          .map((i) => {'productId': i.product.id, 'quantity': i.quantity})
          .toList(),
      'deliveryAddress': address,
      'paymentMethod': payment,
      'totalAmount': widget.group.total.round(),
    };

    String? orderId;
    try {
      final res = await apiPost(ApiEndpoints.orders, body: body);
      orderId = res['data']?['orderId']?.toString() ?? res['data']?['id']?.toString();
    } on DioException catch (e) {
      if (mounted) {
        final serverMsg = (e.response?.data as Map<String, dynamic>?)?['message'] as String?;
        KarumToast.show(context, serverMsg ?? Ar.serverError, isError: true);
        ref.read(_submittingProvider.notifier).state = false;
      }
      return;
    } catch (_) {
      if (mounted) {
        KarumToast.show(context, Ar.serverError, isError: true);
        ref.read(_submittingProvider.notifier).state = false;
      }
      return;
    }

    if (!mounted) return;

    // Remove this merchant from cart
    ref.read(cartProvider.notifier).clearMerchant(widget.group.merchantId);

    final isLast = widget.groupIndex >= widget.totalGroups - 1;

    if (isLast) {
      ref.read(_submittingProvider.notifier).state = false;
      // Navigate to success
      if (mounted) {
        Navigator.of(context).pushReplacementNamed(
          '/order-success',
          arguments: {'orderId': orderId},
        );
      }
    } else {
      ref.read(_submittingProvider.notifier).state = false;
      ref.read(_confirmIndexProvider.notifier).state =
          widget.groupIndex + 1;
      // Reset timer for next group
      setState(() => _remaining = AppConstants.confirmCountdownSec);
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        setState(() => _remaining--);
        if (_remaining <= 0) {
          _timer?.cancel();
          _submitOrder(auto: true);
        }
      });
    }
  }

  Color get _countdownColor => _remaining <= AppConstants.confirmCoralThreshold
      ? AppColors.coral
      : AppColors.ink;

  @override
  Widget build(BuildContext context) {
    final submitting = ref.watch(_submittingProvider);
    final total = widget.group.total.round();

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Text(
                  '${Ar.orderNofM} ${MoneyFormatter.arn(widget.groupIndex + 1)} من ${MoneyFormatter.arn(widget.totalGroups)}',
                  style: AppTypography.meta,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: AppSpacing.xs),
                Text(
                  widget.group.merchantName,
                  style: AppTypography.sectionTitle,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: AppSpacing.lg),

                // Countdown ring
                Center(
                  child: _CountdownRing(
                    remaining: _remaining,
                    total: AppConstants.confirmCountdownSec,
                    color: _countdownColor,
                  ),
                ),
                SizedBox(height: AppSpacing.md),
                Text(
                  Ar.autoSendWarning,
                  style: AppTypography.bodySm.copyWith(color: AppColors.ink3),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: AppSpacing.xs),
                Text(
                  Ar.tamamHelper,
                  style: AppTypography.bodySm.copyWith(color: AppColors.ink3),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: AppSpacing.lg),

                // Products list
                Text(Ar.orderProducts, style: AppTypography.h2),
                SizedBox(height: AppSpacing.sm),
                ...widget.group.items.map((item) => _ReviewItem(item: item)),
                SizedBox(height: AppSpacing.sm),
                Divider(color: AppColors.line),
                SizedBox(height: AppSpacing.sm),
                _TotalRow(
                  label: Ar.totalThisOrder,
                  value: MoneyFormatter.fmtIQDFull(total),
                  bold: true,
                ),
              ],
            ),
          ),
        ),
        _ConfirmBar(
          onTamam: submitting ? null : () => _submitOrder(),
          onCancel: submitting
              ? null
              : () {
                  _timer?.cancel();
                  ref.read(_stepProvider.notifier).state = 0;
                },
          submitting: submitting,
        ),
      ],
    );
  }
}

class _CountdownRing extends StatelessWidget {
  final int remaining;
  final int total;
  final Color color;

  const _CountdownRing({
    required this.remaining,
    required this.total,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final fraction = remaining / total;
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 96,
            height: 96,
            child: CircularProgressIndicator(
              value: fraction,
              strokeWidth: 5,
              color: color,
              backgroundColor: AppColors.line,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                MoneyFormatter.arn(remaining),
                style: AppTypography.monoPriceLg.copyWith(color: color),
              ),
              Text(
                Ar.seconds,
                style: AppTypography.metaSm,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReviewItem extends StatelessWidget {
  final LocalCartItem item;
  const _ReviewItem({required this.item});

  @override
  Widget build(BuildContext context) {
    final lineTotal =
        (item.product.effectivePrice * item.quantity).round();
    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(item.product.nameAr,
                style: AppTypography.bodySm,
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ),
          SizedBox(width: AppSpacing.sm),
          Text(
            '× ${MoneyFormatter.arn(item.quantity)}',
            style: AppTypography.bodySm.copyWith(color: AppColors.ink3),
          ),
          SizedBox(width: AppSpacing.md),
          Text(
            MoneyFormatter.fmtIQDFull(lineTotal),
            style: AppTypography.monoPrice,
          ),
        ],
      ),
    );
  }
}

class _ConfirmBar extends StatelessWidget {
  final VoidCallback? onTamam;
  final VoidCallback? onCancel;
  final bool submitting;

  const _ConfirmBar({
    required this.onTamam,
    required this.onCancel,
    required this.submitting,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg, vertical: AppSpacing.md),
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
        child: Row(
          children: [
            // Cancel
            PressScale(
              onTap: onCancel,
              child: Container(
                height: 52,
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.allBtn,
                  border: Border.all(color: AppColors.line, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Text(Ar.cancel,
                    style: AppTypography.btnSecondary),
              ),
            ),
            SizedBox(width: AppSpacing.md),
            // Tamam
            Expanded(
              child: PressScale(
                onTap: onTamam,
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color: submitting ? AppColors.brand2 : AppColors.brand,
                    borderRadius: AppRadius.allBtn,
                  ),
                  alignment: Alignment.center,
                  child: submitting
                      ? SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Text(Ar.tamam,
                          style: AppTypography.btnPrimary
                              .copyWith(color: Colors.white)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
