import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/arabic.dart';
import '../../core/constants/app_constants.dart';
import '../../core/providers/app_providers.dart';
import '../../core/models/local_cart_item.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/widgets/press_scale.dart';
import '../../core/widgets/fade_in_item.dart';
import '../../core/widgets/merchant_logo.dart';
import '../../core/widgets/qty_stepper.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/karum_toast.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartMap = ref.watch(cartProvider);
    final notifier = ref.read(cartProvider.notifier);
    final groups = notifier.groups;

    if (cartMap.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        appBar: _CartAppBar(hasItems: false),
        body: AppEmptyState(
          emoji: '🛒',
          title: Ar.cartEmpty,
          subtitle: Ar.cartEmptySub,
          actionLabel: Ar.shopNow,
          onAction: () => ref.read(tabIndexProvider.notifier).state = 0,
        ),
      );
    }

    final grandTotal = groups.fold<int>(0, (s, g) => s + g.total.round());
    final allMeetMin = groups.every((g) => g.meetsMinimum);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: _CartAppBar(hasItems: true),
      body: Stack(
        children: [
          ListView.builder(
            padding: EdgeInsets.only(
              top: AppSpacing.md,
              bottom: 100 + AppConstants.bottomNavHeight,
            ),
            itemCount: groups.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) return const _InfoCard();
              final group = groups[i - 1];
              return FadeInItem(
                index: i,
                child: _MerchantGroup(
                  group: group,
                  groupIndex: i - 1,
                  totalGroups: groups.length,
                ),
              );
            },
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: AppConstants.bottomNavHeight.toDouble(),
            child: _StickyBar(
              grandTotal: grandTotal,
              allMeetMin: allMeetMin,
              groupCount: groups.length,
            ),
          ),
        ],
      ),
    );
  }
}

// ── App bar ───────────────────────────────────────────────────────────────────

class _CartAppBar extends ConsumerWidget implements PreferredSizeWidget {
  final bool hasItems;
  const _CartAppBar({required this.hasItems});

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppBar(
      backgroundColor: AppColors.surface,
      elevation: 0,
      centerTitle: false,
      title: Text(Ar.cartTitle, style: AppTypography.h1),
      actions: [
        if (hasItems)
          PressScale(
            onTap: () {
              ref.read(cartProvider.notifier).clearAll();
              KarumToast.show(context, Ar.clearAll);
            },
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Text(
                Ar.clearAll,
                style: AppTypography.bodySm.copyWith(color: AppColors.coral),
              ),
            ),
          ),
      ],
    );
  }
}

// ── Info card ─────────────────────────────────────────────────────────────────

class _InfoCard extends StatelessWidget {
  const _InfoCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      padding: EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.brandSoft,
        borderRadius: AppRadius.allChip,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: AppColors.brand),
          SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Ar.cartInfoNote,
                    style: AppTypography.bodyMd
                        .copyWith(color: AppColors.brand)),
                const SizedBox(height: 2),
                Text(Ar.cartInfoSub,
                    style: AppTypography.bodySm
                        .copyWith(color: AppColors.ink3)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Merchant group ────────────────────────────────────────────────────────────

class _MerchantGroup extends ConsumerWidget {
  final CartGroup group;
  final int groupIndex;
  final int totalGroups;

  const _MerchantGroup({
    required this.group,
    required this.groupIndex,
    required this.totalGroups,
  });

  Color _resolveColor() {
    final hex = group.merchantColor;
    if (hex == null) return AppColors.brand;
    try {
      return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return AppColors.brand;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = _resolveColor();
    final softBg = color.withValues(alpha: 0.08);
    final total = group.total.round();
    final meetsMin = group.meetsMinimum;
    final minIQD = group.minimumOrderIQD.round();
    final deficit = (minIQD - total).clamp(0, minIQD);
    const freeDeliveryIQD = 200000;
    final freeDeficit = (freeDeliveryIQD - total).clamp(0, freeDeliveryIQD);

    return Container(
      margin: EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.allCard,
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _GroupHeader(
            group: group,
            groupIndex: groupIndex,
            totalGroups: totalGroups,
            softBg: softBg,
          ),
          ...group.items.map(
            (item) => _CartItemRow(item: item),
          ),
          _GroupSummary(
            total: total,
            meetsMin: meetsMin,
            deficit: deficit,
            freeDeficit: freeDeficit,
            accentColor: color,
          ),
        ],
      ),
    );
  }
}

class _GroupHeader extends ConsumerWidget {
  final CartGroup group;
  final int groupIndex;
  final int totalGroups;
  final Color softBg;

  const _GroupHeader({
    required this.group,
    required this.groupIndex,
    required this.totalGroups,
    required this.softBg,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: softBg,
        borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.card)),
      ),
      child: Row(
        children: [
          MerchantLogo(
            logoUrl: group.merchantLogoUrl,
            name: group.merchantName,
            size: 40,
          ),
          SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(group.merchantName, style: AppTypography.h2),
                Text(
                  '${Ar.orderNofM} ${MoneyFormatter.arn(groupIndex + 1)} من ${MoneyFormatter.arn(totalGroups)}',
                  style: AppTypography.bodySm
                      .copyWith(color: AppColors.ink3),
                ),
              ],
            ),
          ),
          PressScale(
            onTap: () => ref
                .read(cartProvider.notifier)
                .clearMerchant(group.merchantId),
            child: Icon(Icons.delete_outline_rounded,
                color: AppColors.coral, size: 20),
          ),
        ],
      ),
    );
  }
}

class _CartItemRow extends ConsumerWidget {
  final LocalCartItem item;

  const _CartItemRow({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = item.product;
    final lineTotal = (product.effectivePrice * item.quantity).round();

    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Thumbnail
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.tag),
            child: SizedBox(
              width: 64,
              height: 64,
              child: product.imageUrl != null
                  ? Image.network(
                      product.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (ctx, err, st) =>
                          const _ThumbPlaceholder(),
                    )
                  : const _ThumbPlaceholder(),
            ),
          ),
          SizedBox(width: AppSpacing.sm),
          // Name + qty
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.nameAr,
                  style: AppTypography.bodyMd,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (product.sku != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    product.sku!,
                    style: AppTypography.monoSku,
                  ),
                ],
                SizedBox(height: AppSpacing.xs),
                QtyStepper(
                  qty: item.quantity,
                  min: 0,
                  onDecrement: () => ref
                      .read(cartProvider.notifier)
                      .add(product, delta: -1),
                  onIncrement: () => ref
                      .read(cartProvider.notifier)
                      .add(product, delta: 1),
                ),
              ],
            ),
          ),
          SizedBox(width: AppSpacing.sm),
          // Price
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                MoneyFormatter.fmtIQDFull(lineTotal),
                style: AppTypography.monoPrice,
              ),
              Text(
                '${MoneyFormatter.fmtIQD(product.effectivePrice.round())} × ${MoneyFormatter.arn(item.quantity)}',
                style: AppTypography.bodySm.copyWith(color: AppColors.ink3),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ThumbPlaceholder extends StatelessWidget {
  const _ThumbPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.brandSoft,
      alignment: Alignment.center,
      child: Icon(Icons.inventory_2_outlined,
          color: AppColors.brand, size: 28),
    );
  }
}

class _GroupSummary extends ConsumerWidget {
  final int total;
  final bool meetsMin;
  final int deficit;
  final int freeDeficit;
  final Color accentColor;

  const _GroupSummary({
    required this.total,
    required this.meetsMin,
    required this.deficit,
    required this.freeDeficit,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!meetsMin) ...[
            _StatusRow(
              icon: Icons.warning_amber_rounded,
              color: AppColors.coral,
              label:
                  '${MoneyFormatter.fmtIQDFull(deficit)} ${Ar.forMinOrder}',
            ),
            SizedBox(height: AppSpacing.xs),
          ],
          if (meetsMin && freeDeficit > 0) ...[
            _StatusRow(
              icon: Icons.local_shipping_outlined,
              color: AppColors.ink3,
              label:
                  '${MoneyFormatter.fmtIQDFull(freeDeficit)} ${Ar.forFreeDelivery}',
            ),
            SizedBox(height: AppSpacing.xs),
          ],
          if (meetsMin && freeDeficit <= 0) ...[
            _StatusRow(
              icon: Icons.local_shipping_rounded,
              color: AppColors.green,
              label: Ar.qualifiedFreeDelivery,
            ),
            SizedBox(height: AppSpacing.xs),
          ],
          Divider(height: AppSpacing.md, color: AppColors.line),
          _SummaryRow(
            label: Ar.subtotal,
            value: MoneyFormatter.fmtIQDFull(total),
          ),
          SizedBox(height: AppSpacing.xs),
          _SummaryRow(
            label: Ar.delivery,
            value: freeDeficit <= 0 ? Ar.free : '—',
            valueColor: freeDeficit <= 0 ? AppColors.green : AppColors.ink,
          ),
          SizedBox(height: AppSpacing.md),
          PressScale(
            onTap: meetsMin
                ? () => Navigator.of(context).pushNamed('/checkout')
                : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 48,
              decoration: BoxDecoration(
                color: meetsMin ? accentColor : AppColors.line,
                borderRadius: AppRadius.allBtn,
              ),
              alignment: Alignment.center,
              child: Text(
                Ar.submitThisOrder,
                style: AppTypography.btnPrimary.copyWith(
                  color: meetsMin ? Colors.white : AppColors.ink4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;

  const _StatusRow(
      {required this.icon, required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(label,
              style: AppTypography.bodySm.copyWith(color: color)),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _SummaryRow(
      {required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label,
            style: AppTypography.bodySm.copyWith(color: AppColors.ink3)),
        const Spacer(),
        Text(
          value,
          style: AppTypography.monoPrice
              .copyWith(color: valueColor ?? AppColors.ink),
        ),
      ],
    );
  }
}

// ── Sticky bottom bar ─────────────────────────────────────────────────────────

class _StickyBar extends StatelessWidget {
  final int grandTotal;
  final bool allMeetMin;
  final int groupCount;

  const _StickyBar({
    required this.grandTotal,
    required this.allMeetMin,
    required this.groupCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.10),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(Ar.totalAllOrders,
                    style: AppTypography.bodySm
                        .copyWith(color: AppColors.ink3)),
                Text(
                  MoneyFormatter.fmtIQDFull(grandTotal),
                  style: AppTypography.monoPriceLg,
                ),
              ],
            ),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: PressScale(
                onTap: allMeetMin
                    ? () => Navigator.of(context).pushNamed('/checkout')
                    : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 48,
                  decoration: BoxDecoration(
                    color: allMeetMin ? AppColors.brand : AppColors.line,
                    borderRadius: AppRadius.allBtn,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${Ar.allOrders} (${MoneyFormatter.arn(groupCount)})',
                    style: AppTypography.btnPrimary.copyWith(
                      color: allMeetMin ? Colors.white : AppColors.ink4,
                    ),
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
