import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../constants/app_strings.dart';
import '../../theme/app_colors.dart';
import '../../core/models/local_cart_item.dart';
import '../home/home_provider.dart';
import '../merchants/merchant_provider.dart';
import '../root/root_screen.dart';
import 'cart_provider.dart';
import 'multi_step_checkout_screen.dart';

// ─── Helpers ─────────────────────────────────────────────────────────────────

String _fmt(double v) => v
    .toStringAsFixed(0)
    .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

// ─── Wallet toggle provider (local to this screen) ────────────────────────────

final _walletAppliedProvider = StateProvider<bool>((ref) => false);

// ─── Screen ───────────────────────────────────────────────────────────────────

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartState = ref.watch(cartProvider);

    if (cartState.isEmpty) {
      return const _EmptyCart();
    }

    final merchants = ref.watch(merchantsProvider).maybeWhen(
          data: (list) => list,
          orElse: () => <Merchant>[],
        );

    final totalItems = cartState.values
        .expand((i) => i)
        .fold(0, (s, i) => s + i.quantity);

    // wallet balance from home data (nested in userOverview)
    final walletBalance = ref.watch(homeDataProvider).maybeWhen(
          data: (d) => d.userOverview?.walletBalanceIQD ?? 0.0,
          orElse: () => 0.0,
        );
    final walletApplied = ref.watch(_walletAppliedProvider);

    return Scaffold(
      backgroundColor: AppColors.bgGrey,
      appBar: AppBar(
        backgroundColor: AppColors.warmWhite,
        title: Text(
          '${AppStrings.cartTitle} ($totalItems ${totalItems == 1 ? 'منتج' : 'منتجات'})',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        automaticallyImplyLeading: false,
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          // Wallet card
          if (walletBalance > 0) ...[
            _WalletCard(
              balance: walletBalance,
              applied: walletApplied,
              onToggle: (v) => ref.read(_walletAppliedProvider.notifier).state = v,
            ),
            const SizedBox(height: 16),
          ],

          // Merchant groups
          ...cartState.entries.map((entry) {
            final merchantId = entry.key;
            final items = entry.value;
            final subtotal =
                items.fold(0.0, (s, i) => s + (i.priceIQD * i.quantity));
            final merchant = merchants.firstWhere(
              (m) => m.id == merchantId,
              orElse: () => Merchant(id: merchantId, businessName: 'تاجر'),
            );

            return Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: _MerchantGroup(
                merchant: merchant,
                items: items,
                subtotalIQD: subtotal,
                walletBalance: walletApplied ? walletBalance : 0,
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ─── Empty state ──────────────────────────────────────────────────────────────

class _EmptyCart extends ConsumerWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.bgGrey,
      appBar: AppBar(
        backgroundColor: AppColors.warmWhite,
        title: Text(AppStrings.cartTitle, style: tt.titleLarge),
        automaticallyImplyLeading: false,
        centerTitle: true,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: AppColors.copperTint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.shopping_basket_outlined,
                    size: 56, color: AppColors.copper),
              ),
              const SizedBox(height: 28),
              Text(AppStrings.emptyCart,
                  style: tt.headlineSmall?.copyWith(color: AppColors.ink)),
              const SizedBox(height: 10),
              Text(AppStrings.emptyCartSub,
                  style: tt.bodyMedium?.copyWith(color: AppColors.inkMuted),
                  textAlign: TextAlign.center),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () =>
                    ref.read(rootNavProvider.notifier).state = 0,
                child: Text(AppStrings.startShopping),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Wallet card ──────────────────────────────────────────────────────────────

class _WalletCard extends StatelessWidget {
  final double balance;
  final bool applied;
  final ValueChanged<bool> onToggle;

  const _WalletCard({
    required this.balance,
    required this.applied,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: applied ? AppColors.copper : AppColors.copperTint,
          width: applied ? 2 : 1.5,
        ),
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadowLight,
              blurRadius: 8,
              offset: Offset(0, 2)),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
                color: AppColors.copperTint, shape: BoxShape.circle),
            child: const Icon(Icons.account_balance_wallet_outlined,
                color: AppColors.copper, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.karumBalance,
                    style: tt.labelMedium?.copyWith(color: AppColors.inkMuted)),
                Text('${_fmt(balance)} د.ع',
                    style: tt.titleMedium
                        ?.copyWith(color: AppColors.copper, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          Switch(
            value: applied,
            onChanged: onToggle,
            activeThumbColor: AppColors.copper,
            activeTrackColor: AppColors.copperTint,
          ),
        ],
      ),
    );
  }
}

// ─── Merchant group card ──────────────────────────────────────────────────────

class _MerchantGroup extends ConsumerWidget {
  final Merchant merchant;
  final List<LocalCartItem> items;
  final double subtotalIQD;
  final double walletBalance;

  const _MerchantGroup({
    required this.merchant,
    required this.items,
    required this.subtotalIQD,
    required this.walletBalance,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final minOrder = merchant.minimumOrderValueIQD;
    final canCheckout = subtotalIQD >= minOrder;
    final progress = minOrder > 0
        ? (subtotalIQD / minOrder).clamp(0.0, 1.0)
        : 1.0;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadowLight,
              blurRadius: 12,
              offset: Offset(0, 4)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Header ─────────────────────────────────────────────────────────
          _GroupHeader(merchant: merchant, ref: ref),

          const Divider(height: 1),

          // ── Items ──────────────────────────────────────────────────────────
          ...items.map((item) => _CartItemRow(item: item)),

          const Divider(height: 1),

          // ── Min order progress ──────────────────────────────────────────────
          if (minOrder > 0)
            _MinOrderBar(
              subtotal: subtotalIQD,
              minOrder: minOrder,
              progress: progress,
              canCheckout: canCheckout,
            ),

          // ── Subtotal + checkout ─────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(AppStrings.totalLabel,
                        style: tt.bodySmall?.copyWith(color: AppColors.inkMuted)),
                    Text('${_fmt(subtotalIQD)} د.ع',
                        style: tt.titleMedium?.copyWith(
                            color: AppColors.copper,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 12),
                _CheckoutButton(
                  merchant: merchant,
                  items: items,
                  canCheckout: canCheckout,
                  minOrder: minOrder,
                  subtotalIQD: subtotalIQD,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Group header ─────────────────────────────────────────────────────────────

class _GroupHeader extends StatelessWidget {
  final Merchant merchant;
  final WidgetRef ref;

  const _GroupHeader({required this.merchant, required this.ref});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.copperTint,
            backgroundImage: merchant.logoUrl.isNotEmpty
                ? NetworkImage(merchant.logoUrl)
                : null,
            child: merchant.logoUrl.isEmpty
                ? const Icon(Icons.storefront_outlined,
                    color: AppColors.copper, size: 18)
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(merchant.businessName,
                    style: tt.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 12, color: AppColors.inkMuted),
                    const SizedBox(width: 2),
                    Text(merchant.city,
                        style: tt.bodySmall
                            ?.copyWith(color: AppColors.inkMuted, fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),
          // Clear merchant cart
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              ref
                  .read(cartProvider.notifier)
                  .clearCartForMerchant(merchant.id);
            },
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: const Icon(Icons.delete_outline,
                  color: AppColors.inkMuted, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Min order progress bar ───────────────────────────────────────────────────

class _MinOrderBar extends StatefulWidget {
  final double subtotal;
  final double minOrder;
  final double progress;
  final bool canCheckout;

  const _MinOrderBar({
    required this.subtotal,
    required this.minOrder,
    required this.progress,
    required this.canCheckout,
  });

  @override
  State<_MinOrderBar> createState() => _MinOrderBarState();
}

class _MinOrderBarState extends State<_MinOrderBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _checkCtrl;
  late Animation<double> _checkAnim;
  bool _wasComplete = false;

  @override
  void initState() {
    super.initState();
    _checkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _checkAnim = CurvedAnimation(parent: _checkCtrl, curve: Curves.elasticOut);
    _wasComplete = widget.canCheckout;
    if (_wasComplete) _checkCtrl.value = 1.0;
  }

  @override
  void didUpdateWidget(_MinOrderBar old) {
    super.didUpdateWidget(old);
    if (!_wasComplete && widget.canCheckout) {
      _checkCtrl.forward(from: 0);
    } else if (!widget.canCheckout) {
      _checkCtrl.reverse();
    }
    _wasComplete = widget.canCheckout;
  }

  @override
  void dispose() {
    _checkCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final barColor = widget.canCheckout ? AppColors.success : AppColors.copper;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_fmt(widget.subtotal)} / ${_fmt(widget.minOrder)} د.ع',
                  style: tt.bodySmall?.copyWith(
                    color: barColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              ScaleTransition(
                scale: _checkAnim,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_rounded,
                      color: Colors.white, size: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(50),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeInOut,
              height: 6,
              child: LinearProgressIndicator(
                value: widget.progress,
                backgroundColor: AppColors.bgGrey,
                valueColor: AlwaysStoppedAnimation<Color>(barColor),
                minHeight: 6,
              ),
            ),
          ),
          if (!widget.canCheckout) ...[
            const SizedBox(height: 6),
            Text(
              'أضف ${_fmt(widget.minOrder - widget.subtotal)} د.ع للوصول للحد الأدنى',
              style: tt.bodySmall
                  ?.copyWith(color: AppColors.inkMuted, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Checkout button ──────────────────────────────────────────────────────────

class _CheckoutButton extends StatelessWidget {
  final Merchant merchant;
  final List<LocalCartItem> items;
  final bool canCheckout;
  final double minOrder;
  final double subtotalIQD;

  const _CheckoutButton({
    required this.merchant,
    required this.items,
    required this.canCheckout,
    required this.minOrder,
    required this.subtotalIQD,
  });

  @override
  Widget build(BuildContext context) {
    final button = SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: canCheckout
            ? () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => MultiStepCheckoutScreen(
                    merchantId: merchant.id,
                    merchantName: merchant.businessName,
                    items: items,
                  ),
                ))
            : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.copper,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.bgGrey,
          disabledForegroundColor: AppColors.inkMuted,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        child: Text('${AppStrings.checkout} — ${merchant.businessName}'),
      ),
    );

    if (canCheckout) return button;

    // Tooltip explaining why disabled
    return Tooltip(
      message:
          'الحد الأدنى للطلب: ${_fmt(minOrder)} د.ع',
      preferBelow: false,
      child: button,
    );
  }
}

// ─── Cart item row ────────────────────────────────────────────────────────────

class _CartItemRow extends ConsumerWidget {
  final LocalCartItem item;
  const _CartItemRow({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final itemTotal = item.priceIQD * item.quantity;

    return Dismissible(
      key: Key('${item.merchantId}_${item.productId}'),
      direction: DismissDirection.startToEnd, // RTL: swipe right = start→end
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 20),
        color: AppColors.dangerTint,
        child: const Icon(Icons.delete_outline_rounded,
            color: AppColors.danger, size: 24),
      ),
      confirmDismiss: (_) async {
        HapticFeedback.mediumImpact();
        return true;
      },
      onDismissed: (_) =>
          ref.read(cartProvider.notifier).removeItem(item.merchantId, item.productId),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            // ── Product image ─────────────────────────────────────────────
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: item.imageUrl.isNotEmpty
                  ? Image.network(
                      item.imageUrl,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (ctx, e, st) => _placeholder,
                    )
                  : _placeholder,
            ),
            const SizedBox(width: 12),

            // ── Name + unit price ─────────────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: tt.labelMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_fmt(item.priceIQD)} د.ع / ${item.unit}',
                    style: tt.bodySmall
                        ?.copyWith(color: AppColors.inkMuted, fontSize: 11),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            // ── Stepper ───────────────────────────────────────────────────
            _InlineQtyStepper(item: item),

            const SizedBox(width: 10),

            // ── Row total ─────────────────────────────────────────────────
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: Text(
                '${_fmt(itemTotal)} د.ع',
                key: ValueKey(itemTotal),
                style: tt.labelMedium?.copyWith(
                    color: AppColors.copper, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget get _placeholder => Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.bgGrey,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.shopping_bag_outlined,
            color: AppColors.inkLight, size: 22),
      );
}

// ─── Inline quantity stepper ──────────────────────────────────────────────────

class _InlineQtyStepper extends ConsumerWidget {
  final LocalCartItem item;
  const _InlineQtyStepper({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgGrey,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepBtn(
            icon: item.quantity <= 1
                ? Icons.delete_outline_rounded
                : Icons.remove_rounded,
            color: item.quantity <= 1 ? AppColors.danger : AppColors.copper,
            onTap: () {
              HapticFeedback.selectionClick();
              if (item.quantity <= 1) {
                ref
                    .read(cartProvider.notifier)
                    .removeItem(item.merchantId, item.productId);
              } else {
                ref
                    .read(cartProvider.notifier)
                    .decrementItem(item.merchantId, item.productId);
              }
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: Text(
                '${item.quantity}',
                key: ValueKey(item.quantity),
                style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          _StepBtn(
            icon: Icons.add_rounded,
            color: AppColors.copper,
            onTap: () {
              HapticFeedback.selectionClick();
              ref.read(cartProvider.notifier).addItem(LocalCartItem(
                productId: item.productId,
                name: item.name,
                basePriceUSD: item.basePriceUSD,
                merchantId: item.merchantId,
                merchantName: item.merchantName,
                imageUrl: item.imageUrl,
                unit: item.unit,
                quantity: 1,
              ));
            },
          ),
        ],
      ),
    );
  }
}

class _StepBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _StepBtn({required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 32,
        height: 36,
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }
}
