import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/models/local_cart_item.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/karum_widgets.dart';
import '../../constants/app_strings.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final s = (String k) => AppStrings.t(lang, k);
    final groups = ref.watch(cartProvider.select((m) {
      final Map<String, List<LocalCartItem>> byMerchant = {};
      for (final item in m.values) {
        byMerchant.putIfAbsent(item.product.merchantId, () => []).add(item);
      }
      return byMerchant.entries.map((e) {
        final first = e.value.first;
        return CartGroup(
          merchantId: e.key,
          merchantName: first.product.merchantName ?? 'Merchant',
          merchantLogoUrl: first.product.merchantLogoUrl,
          merchantColor: first.product.merchantColor,
          items: e.value,
          minimumOrderIQD: 50000,
        );
      }).toList();
    }));

    if (groups.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          backgroundColor: AppColors.bg,
          elevation: 0,
          title: Text(s('cart'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text)),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('🛒', style: TextStyle(fontSize: 64)),
              const SizedBox(height: 16),
              Text(s('cart_empty'), style: const TextStyle(fontSize: 16, color: AppColors.textSec)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        title: Text(
          '${s('cart')} (${groups.length} ${groups.length == 1 ? 'merchant' : 'merchants'})',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text),
        ),
        actions: [
          TextButton(
            onPressed: () => ref.read(cartProvider.notifier).clearAll(),
            child: Text(s('clear_all'), style: const TextStyle(color: AppColors.error, fontSize: 13)),
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.only(bottom: 24),
        physics: const BouncingScrollPhysics(),
        itemCount: groups.length,
        itemBuilder: (ctx, i) => _MerchantGroup(group: groups[i], lang: lang),
      ),
    );
  }
}

class _MerchantGroup extends ConsumerStatefulWidget {
  final CartGroup group;
  final String lang;
  const _MerchantGroup({required this.group, required this.lang});

  @override
  ConsumerState<_MerchantGroup> createState() => _MerchantGroupState();
}

class _MerchantGroupState extends ConsumerState<_MerchantGroup> {
  bool _placing = false;

  Future<void> _placeOrder() async {
    final s = (String k) => AppStrings.t(widget.lang, k);
    setState(() => _placing = true);
    try {
      final body = {
        'merchantId': widget.group.merchantId,
        'items': widget.group.items.map((i) => {
          'productId': i.product.id,
          'quantity': i.quantity,
        }).toList(),
        'paymentMethod': 'COD',
      };
      await ApiService.placeOrder(body);
      ref.read(cartProvider.notifier).clearMerchant(widget.group.merchantId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order placed with ${widget.group.merchantName}!'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      if (msg == 'session_expired') {
        await ref.read(authProvider.notifier).logout();
        return;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.group;
    final s = (String k) => AppStrings.t(widget.lang, k);
    final meetsMin = g.meetsMinimum;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Merchant header
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                _MerchantAvatar(name: g.merchantName, logoUrl: g.merchantLogoUrl, color: g.merchantColor),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    g.merchantName,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text),
                  ),
                ),
                GestureDetector(
                  onTap: () => ref.read(cartProvider.notifier).clearMerchant(g.merchantId),
                  child: const Icon(Icons.delete_outline, color: AppColors.error, size: 20),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          // Items
          ...g.items.map((item) => _CartItemRow(item: item, lang: widget.lang)),
          const Divider(height: 1, color: AppColors.border),
          // Min order warning
          if (!meetsMin)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.error.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Min. order is ${fmtIQD(g.minimumOrderIQD)} (${fmtIQD(g.minimumOrderIQD - g.total)} more needed)',
                        style: const TextStyle(fontSize: 12, color: AppColors.error),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          // Total + place order
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(s('subtotal'), style: const TextStyle(fontSize: 14, color: AppColors.textSec)),
                    Text(fmtIQD(g.total), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text)),
                  ],
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: meetsMin && !_placing ? _placeOrder : null,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: meetsMin ? AppColors.primary : AppColors.border,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: _placing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : Text(
                              s('place_order'),
                              style: TextStyle(
                                color: meetsMin ? Colors.white : AppColors.textSec,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartItemRow extends ConsumerWidget {
  final LocalCartItem item;
  final String lang;
  const _CartItemRow({required this.item, required this.lang});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = item.product;
    final name = lang == 'ar' ? p.nameAr : (p.nameEn ?? p.nameAr);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.bg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: (p.imageUrl != null && p.imageUrl!.isNotEmpty)
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(p.imageUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Center(child: Text(name.isNotEmpty ? name[0] : '?', style: const TextStyle(fontSize: 20)))),
                  )
                : Center(child: Text(name.isNotEmpty ? name[0] : '?', style: const TextStyle(fontSize: 20))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text), maxLines: 2),
                Text(fmtIQD(p.effectivePrice), style: const TextStyle(fontSize: 12, color: AppColors.textSec)),
              ],
            ),
          ),
          _QtyControl(product: p),
        ],
      ),
    );
  }
}

class _QtyControl extends ConsumerWidget {
  final product;
  const _QtyControl({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qty = ref.watch(cartProvider.select((m) => m[product.id]?.quantity ?? 0));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _CircleBtn(
          icon: Icons.remove,
          onTap: () => ref.read(cartProvider.notifier).add(product, delta: -1),
        ),
        SizedBox(
          width: 36,
          child: Center(child: Text('$qty', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
        ),
        _CircleBtn(
          icon: Icons.add,
          onTap: () => ref.read(cartProvider.notifier).add(product, delta: 1),
          primary: true,
        ),
      ],
    );
  }
}

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool primary;
  const _CircleBtn({required this.icon, required this.onTap, this.primary = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: primary ? AppColors.primary : AppColors.bg,
          shape: BoxShape.circle,
          border: Border.all(color: primary ? AppColors.primary : AppColors.border),
        ),
        child: Icon(icon, size: 14, color: primary ? Colors.white : AppColors.text),
      ),
    );
  }
}

class _MerchantAvatar extends StatelessWidget {
  final String name;
  final String? logoUrl;
  final String? color;
  const _MerchantAvatar({required this.name, this.logoUrl, this.color});

  @override
  Widget build(BuildContext context) {
    Color bg = AppColors.primary;
    if (color != null) {
      try { bg = Color(int.parse(color!.replaceFirst('#', '0xFF'))); } catch (_) {}
    }
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: (logoUrl != null && logoUrl!.isNotEmpty)
          ? ClipOval(child: Image.network(logoUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Center(child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'M', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)))))
          : Center(
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : 'M',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
              ),
            ),
    );
  }
}
