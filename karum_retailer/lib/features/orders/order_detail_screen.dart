import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/arabic.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/widgets/press_scale.dart';
import '../../core/widgets/fade_in_item.dart';
import '../../core/widgets/karum_shimmer.dart';
import '../../core/widgets/karum_toast.dart';
import '../../core/widgets/app_empty_state.dart';

// ── Model ─────────────────────────────────────────────────────────────────────

class OrderLineItem {
  final String nameAr;
  final String? imageUrl;
  final int quantity;
  final int unitPriceIQD;

  const OrderLineItem({
    required this.nameAr,
    this.imageUrl,
    required this.quantity,
    required this.unitPriceIQD,
  });

  int get lineTotal => unitPriceIQD * quantity;

  factory OrderLineItem.fromJson(Map<String, dynamic> j) => OrderLineItem(
        nameAr: j['nameAr'] as String? ?? j['productName'] as String? ?? '',
        imageUrl: j['imageUrl'] as String?,
        quantity: (j['quantity'] as num?)?.toInt() ?? 1,
        unitPriceIQD: (j['unitPrice'] as num?)?.toInt() ??
            (j['priceIQD'] as num?)?.toInt() ?? 0,
      );
}

class OrderDetail {
  final String id;
  final String status;
  final String merchantName;
  final String? merchantLogoUrl;
  final String? merchantPhone;
  final String deliveryAddress;
  final String paymentMethod;
  final String createdAt;
  final int subtotalIQD;
  final int deliveryFeeIQD;
  final int totalIQD;
  final List<OrderLineItem> items;
  final double progress;

  const OrderDetail({
    required this.id,
    required this.status,
    required this.merchantName,
    this.merchantLogoUrl,
    this.merchantPhone,
    required this.deliveryAddress,
    required this.paymentMethod,
    required this.createdAt,
    required this.subtotalIQD,
    required this.deliveryFeeIQD,
    required this.totalIQD,
    required this.items,
    required this.progress,
  });

  factory OrderDetail.fromJson(Map<String, dynamic> j) {
    final status = j['status'] as String? ?? 'pending';
    final progress = switch (status) {
      'delivered' => 1.0,
      'ontheway' => 0.75,
      'preparing' => 0.50,
      'accepted' => 0.25,
      _ => 0.10,
    };
    final rawItems = j['items'] as List? ?? j['orderItems'] as List? ?? [];
    return OrderDetail(
      id: j['id']?.toString() ?? '',
      status: status,
      merchantName: j['merchantName'] as String? ?? '',
      merchantLogoUrl: j['merchantLogoUrl'] as String?,
      merchantPhone: j['merchantPhone'] as String?,
      deliveryAddress: j['deliveryAddress'] as String? ?? '',
      paymentMethod: j['paymentMethod'] as String? ?? 'cash',
      createdAt: j['createdAt'] as String? ?? '',
      subtotalIQD: (j['subtotal'] as num?)?.toInt() ??
          (j['subtotalAmount'] as num?)?.toInt() ?? 0,
      deliveryFeeIQD: (j['deliveryFee'] as num?)?.toInt() ?? 0,
      totalIQD: (j['totalAmount'] as num?)?.toInt() ?? 0,
      items: rawItems
          .map((e) => OrderLineItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      progress: progress,
    );
  }

  bool get isActive =>
      status == 'pending' ||
      status == 'accepted' ||
      status == 'preparing' ||
      status == 'ontheway';
}

// ── Provider ──────────────────────────────────────────────────────────────────

final orderDetailProvider =
    FutureProvider.family<OrderDetail, String>((ref, id) async {
  final res = await apiGet(ApiEndpoints.orderDetail(id));
  return OrderDetail.fromJson(
      res['data'] as Map<String, dynamic>? ?? {});
});

// ── Screen ────────────────────────────────────────────────────────────────────

class OrderDetailScreen extends ConsumerWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(orderDetailProvider(orderId));

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        centerTitle: false,
        leading: PressScale(
          onTap: () => Navigator.of(context).pop(),
          child: Icon(Icons.arrow_forward_ios_rounded,
              color: AppColors.ink, size: 18),
        ),
        title: Text(Ar.orderDetails, style: AppTypography.h1),
      ),
      body: async.when(
        loading: () => const _DetailSkeleton(),
        error: (err, st) => AppErrorState(
          onRetry: () => ref.invalidate(orderDetailProvider(orderId)),
        ),
        data: (order) => _DetailBody(order: order),
      ),
    );
  }
}

// ── Skeleton ──────────────────────────────────────────────────────────────────

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          KarumShimmer(width: double.infinity, height: 120),
          SizedBox(height: AppSpacing.md),
          KarumShimmer(width: double.infinity, height: 80),
          SizedBox(height: AppSpacing.md),
          KarumShimmer(width: double.infinity, height: 200),
          SizedBox(height: AppSpacing.md),
          KarumShimmer(width: double.infinity, height: 100),
        ],
      ),
    );
  }
}

// ── Body ──────────────────────────────────────────────────────────────────────

class _DetailBody extends StatelessWidget {
  final OrderDetail order;
  const _DetailBody({required this.order});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.all(AppSpacing.md),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Status card (dark ink)
              FadeInItem(index: 0, child: _StatusCard(order: order)),
              SizedBox(height: AppSpacing.md),

              // Progress stepper
              if (order.isActive) ...[
                FadeInItem(index: 1, child: _ProgressStepper(order: order)),
                SizedBox(height: AppSpacing.md),
              ],

              // Products
              FadeInItem(index: 2, child: _ProductsCard(order: order)),
              SizedBox(height: AppSpacing.md),

              // Payment + address
              FadeInItem(index: 3, child: _InfoCard(order: order)),
              SizedBox(height: AppSpacing.md),

              // Totals
              FadeInItem(index: 4, child: _TotalsCard(order: order)),
              SizedBox(height: AppSpacing.md),

              // Support CTA
              FadeInItem(index: 5, child: _SupportRow(order: order)),
              SizedBox(height: AppSpacing.xl),
            ]),
          ),
        ),
      ],
    );
  }
}

// ── Status card ───────────────────────────────────────────────────────────────

class _StatusCard extends StatelessWidget {
  final OrderDetail order;
  const _StatusCard({required this.order});

  String get _statusLabel => switch (order.status) {
        'pending' => Ar.statusPending,
        'accepted' => Ar.statusAccepted,
        'preparing' => Ar.statusPreparing,
        'ontheway' => Ar.statusOnTheWay,
        'delivered' => Ar.statusDelivered,
        'cancelled' => Ar.statusCancelled,
        _ => Ar.statusDisputed,
      };

  String _fmt(String iso) {
    if (iso.isEmpty) return '';
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${MoneyFormatter.arn(dt.day)}/${MoneyFormatter.arn(dt.month)}/${MoneyFormatter.arn(dt.year)}';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final shortId = order.id.length > 8
        ? order.id.substring(0, 8).toUpperCase()
        : order.id.toUpperCase();

    return Container(
      padding: EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: AppRadius.allCard,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.merchantName,
                  style: AppTypography.h1.copyWith(color: Colors.white),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: AppRadius.allPill,
                ),
                child: Text(
                  _statusLabel,
                  style: AppTypography.metaSm
                      .copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: order.id));
                  KarumToast.show(context, '#$shortId');
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '#$shortId',
                      style: AppTypography.monoPrice
                          .copyWith(color: AppColors.brandSoft),
                    ),
                    SizedBox(width: AppSpacing.xs),
                    Icon(Icons.copy_rounded,
                        size: 14, color: AppColors.brandSoft),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                _fmt(order.createdAt),
                style: AppTypography.metaSm
                    .copyWith(color: Colors.white60),
              ),
            ],
          ),
          if (order.isActive) ...[
            SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: AppRadius.allPill,
              child: LinearProgressIndicator(
                value: order.progress,
                backgroundColor: Colors.white.withValues(alpha: 0.15),
                color: AppColors.brand,
                minHeight: 5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Progress stepper ──────────────────────────────────────────────────────────

class _ProgressStepper extends StatelessWidget {
  final OrderDetail order;
  const _ProgressStepper({required this.order});

  static const _steps = [
    Ar.stepConfirmed,
    Ar.stepPrepared,
    Ar.stepOnTheWay,
    Ar.stepSent,
  ];

  static const _statuses = [
    ['accepted', 'preparing', 'ontheway', 'delivered'],
    ['preparing', 'ontheway', 'delivered'],
    ['ontheway', 'delivered'],
    ['delivered'],
  ];

  bool _isDone(int i) => _statuses[i].contains(order.status);
  bool _isActive(int i) => switch (i) {
        0 => order.status == 'pending' || order.status == 'accepted',
        1 => order.status == 'preparing',
        2 => order.status == 'ontheway',
        3 => order.status == 'delivered',
        _ => false,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.allCard,
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: List.generate(_steps.length * 2 - 1, (i) {
          if (i.isOdd) {
            final stepIdx = i ~/ 2;
            final filled = _isDone(stepIdx);
            return Expanded(
              child: Container(
                height: 2,
                color: filled ? AppColors.brand : AppColors.line,
              ),
            );
          }
          final stepIdx = i ~/ 2;
          final done = _isDone(stepIdx);
          final active = _isActive(stepIdx);
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: done
                      ? AppColors.brand
                      : active
                          ? AppColors.brandSoft
                          : AppColors.line,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  done ? Icons.check_rounded : Icons.circle_outlined,
                  size: 16,
                  color: done
                      ? Colors.white
                      : active
                          ? AppColors.brand
                          : AppColors.ink4,
                ),
              ),
              SizedBox(height: AppSpacing.xs),
              Text(
                _steps[stepIdx],
                style: AppTypography.metaXs.copyWith(
                  color: done || active ? AppColors.brand : AppColors.ink4,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

// ── Products card ─────────────────────────────────────────────────────────────

class _ProductsCard extends StatelessWidget {
  final OrderDetail order;
  const _ProductsCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppSpacing.md12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.allCard,
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(Ar.orderProducts, style: AppTypography.h2),
          SizedBox(height: AppSpacing.sm),
          ...order.items.map((item) => _LineItemRow(item: item)),
        ],
      ),
    );
  }
}

class _LineItemRow extends StatelessWidget {
  final OrderLineItem item;
  const _LineItemRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          // Thumbnail
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.tag),
            child: SizedBox(
              width: 44,
              height: 44,
              child: item.imageUrl != null
                  ? Image.network(item.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (ctx, err, st) =>
                          _thumb())
                  : _thumb(),
            ),
          ),
          SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.nameAr,
                    style: AppTypography.bodyMd,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text(
                  '× ${MoneyFormatter.arn(item.quantity)}  ·  ${MoneyFormatter.fmtIQDFull(item.unitPriceIQD)}',
                  style:
                      AppTypography.bodySm.copyWith(color: AppColors.ink3),
                ),
              ],
            ),
          ),
          SizedBox(width: AppSpacing.sm),
          Text(
            MoneyFormatter.fmtIQDFull(item.lineTotal),
            style: AppTypography.monoPrice,
          ),
        ],
      ),
    );
  }

  Widget _thumb() => Container(
        color: AppColors.brandSoft,
        alignment: Alignment.center,
        child: Icon(Icons.inventory_2_outlined,
            color: AppColors.brand, size: 20),
      );
}

// ── Info card ─────────────────────────────────────────────────────────────────

class _InfoCard extends StatelessWidget {
  final OrderDetail order;
  const _InfoCard({required this.order});

  String get _paymentLabel => order.paymentMethod == 'cash'
      ? Ar.cashOnDelivery
      : Ar.karumPay;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppSpacing.md12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.allCard,
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _InfoRow(
            icon: Icons.location_on_outlined,
            label: Ar.deliveryAddress,
            value: order.deliveryAddress.isNotEmpty
                ? order.deliveryAddress
                : '—',
          ),
          Divider(height: AppSpacing.lg, color: AppColors.line),
          _InfoRow(
            icon: Icons.payments_outlined,
            label: Ar.paymentMethod,
            value: _paymentLabel,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.ink3),
        SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style:
                      AppTypography.metaSm.copyWith(color: AppColors.ink3)),
              SizedBox(height: 2),
              Text(value, style: AppTypography.bodyMd),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Totals card ───────────────────────────────────────────────────────────────

class _TotalsCard extends StatelessWidget {
  final OrderDetail order;
  const _TotalsCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppSpacing.md12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.allCard,
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _TotalRow(
              label: Ar.subtotal,
              value: MoneyFormatter.fmtIQDFull(order.subtotalIQD)),
          SizedBox(height: AppSpacing.xs),
          _TotalRow(
            label: Ar.delivery,
            value: order.deliveryFeeIQD == 0
                ? Ar.free
                : MoneyFormatter.fmtIQDFull(order.deliveryFeeIQD),
            valueColor:
                order.deliveryFeeIQD == 0 ? AppColors.green : null,
          ),
          Divider(height: AppSpacing.lg, color: AppColors.line),
          _TotalRow(
            label: Ar.totalPaid,
            value: MoneyFormatter.fmtIQDFull(order.totalIQD),
            bold: true,
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

  const _TotalRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label,
            style: bold
                ? AppTypography.bodyMd
                : AppTypography.bodySm.copyWith(color: AppColors.ink3)),
        const Spacer(),
        Text(
          value,
          style: (bold ? AppTypography.monoPriceLg : AppTypography.monoPrice)
              .copyWith(color: valueColor),
        ),
      ],
    );
  }
}

// ── Support row ───────────────────────────────────────────────────────────────

class _SupportRow extends StatelessWidget {
  final OrderDetail order;
  const _SupportRow({required this.order});

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () {}, // wired in step 29
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.allBtn,
          border: Border.all(color: AppColors.line, width: 1.5),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.headset_mic_outlined,
                size: 18, color: AppColors.ink3),
            SizedBox(width: AppSpacing.sm),
            Text(Ar.contactSupport, style: AppTypography.btnSecondary),
          ],
        ),
      ),
    );
  }
}
