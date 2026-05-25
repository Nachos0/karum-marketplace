import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/api_models.dart';
import '../providers/api_providers.dart';
import '../theme.dart';

class ReorderInsightsScreen extends ConsumerWidget {
  const ReorderInsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(ordersProvider);
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: ordersAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppTheme.brand),
          ),
          error: (_, __) => _ErrorState(
            onRetry: () => ref.invalidate(ordersProvider),
          ),
          data: (orders) => _ReorderBody(orders: orders),
        ),
      ),
    );
  }
}

class _ReorderBody extends StatelessWidget {
  final List<ApiOrder> orders;
  const _ReorderBody({required this.orders});

  @override
  Widget build(BuildContext context) {
    final delivered = orders
        .where((o) => o.status.toLowerCase() == 'delivered')
        .toList();
    if (delivered.isEmpty) {
      return const _EmptyState();
    }

    final itemAgg = <String, ({String name, int qty})>{};
    final merchantAgg = <String, ({String name, int count, double total})>{};
    for (final o in delivered) {
      final mKey = o.merchantName.trim().isEmpty ? '—' : o.merchantName.trim();
      final m = merchantAgg[mKey];
      merchantAgg[mKey] = (
        name: mKey,
        count: (m?.count ?? 0) + 1,
        total: (m?.total ?? 0) + o.finalTotalIQD,
      );
      for (final i in o.items) {
        final key = i.productId.isNotEmpty ? i.productId : i.productName;
        if (key.isEmpty) continue;
        final x = itemAgg[key];
        itemAgg[key] = (name: i.productName, qty: (x?.qty ?? 0) + i.quantity);
      }
    }

    final topItems = itemAgg.values.toList()
      ..sort((a, b) => b.qty.compareTo(a.qty));
    final topMerchants = merchantAgg.values.toList()
      ..sort((a, b) => b.count.compareTo(a.count));
    final totalSpend = delivered.fold<double>(
      0,
      (sum, order) => sum + order.finalTotalIQD,
    );

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: [
              GestureDetector(
                onTap: () {
                  if (Navigator.of(context).canPop()) {
                    context.pop();
                    return;
                  }
                  context.go('/home');
                },
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    border: Border.all(color: AppTheme.line),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.arrow_forward,
                    size: 16,
                    color: AppTheme.ink,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'اقتراحات إعادة الطلب',
                  style: AppTheme.cairo(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _OverviewCard(
                  deliveredCount: delivered.length,
                  merchantsCount: topMerchants.length,
                  totalSpend: totalSpend,
                ),
                const SizedBox(height: 16),
                const _SectionTitle(
                  title: 'أكثر المنتجات شراءً',
                  icon: Icons.local_mall_outlined,
                ),
                const SizedBox(height: 10),
                ...topItems.take(8).toList().asMap().entries.map(
                  (entry) => _SimpleRow(
                    rank: entry.key + 1,
                    icon: Icons.inventory_2_outlined,
                    accent: const Color(0xFF7A4A2B),
                    bg: const Color(0xFFF9F2EB),
                    border: const Color(0xFFEEDBC8),
                    title: entry.value.name.isEmpty ? 'منتج' : entry.value.name,
                    trailing: '${arnFormat(entry.value.qty)} وحدة',
                  ),
                ),
                const SizedBox(height: 16),
                const _SectionTitle(
                  title: 'آخر الطلبات',
                  icon: Icons.history_toggle_off,
                ),
                const SizedBox(height: 10),
                ...delivered.take(5).map(
                  (o) => _OrderRow(order: o),
                ),
                const SizedBox(height: 16),
                const _SectionTitle(
                  title: 'أفضل ٥ موزّعين لك',
                  icon: Icons.storefront_outlined,
                ),
                const SizedBox(height: 10),
                ...topMerchants.take(5).toList().asMap().entries.map(
                  (entry) => _SimpleRow(
                    rank: entry.key + 1,
                    icon: Icons.verified_outlined,
                    accent: AppTheme.green,
                    bg: AppTheme.greenSoft,
                    border: const Color(0xFFCDE9D7),
                    title: entry.value.name,
                    trailing: '${arnFormat(entry.value.count)} طلب',
                    sub: '${fmtIQD(entry.value.total)} د.ع',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionTitle({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: AppTheme.brandTint,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 14, color: AppTheme.brand),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: AppTheme.cairo(fontSize: 13.5, fontWeight: FontWeight.w800),
          ),
        ],
      );
}

class _SimpleRow extends StatelessWidget {
  final int rank;
  final IconData icon;
  final Color accent;
  final Color bg;
  final Color border;
  final String title;
  final String trailing;
  final String? sub;

  const _SimpleRow({
    required this.rank,
    required this.icon,
    required this.accent,
    required this.bg,
    required this.border,
    required this.title,
    required this.trailing,
    this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border.all(color: AppTheme.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: bg,
              border: Border.all(color: border),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                arnFormat(rank),
                style: AppTheme.mono(
                  fontSize: 11.5,
                  color: accent,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.cairo(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                if (sub != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    sub!,
                    style: AppTheme.cairo(fontSize: 10.5, color: AppTheme.ink3),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(icon, size: 14, color: accent),
          const SizedBox(width: 7),
          Text(
            trailing,
            style: AppTheme.cairo(
              fontSize: 11.5,
              color: AppTheme.brand,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  final ApiOrder order;
  const _OrderRow({required this.order});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/order/${order.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFFFFF), Color(0xFFF8F5EF)],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          border: Border.all(color: const Color(0xFFE6DED1)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppTheme.brandTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.receipt_long_outlined,
                size: 17,
                color: AppTheme.brand,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.merchantName,
                    style: AppTheme.cairo(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${arnFormat(order.itemCount)} منتجات · ${fmtIQD(order.finalTotalIQD)} د.ع',
                    style: AppTheme.cairo(fontSize: 10.5, color: AppTheme.ink3),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_back_ios, size: 13, color: AppTheme.ink3),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'تعذّر تحميل بيانات إعادة الطلب',
            style: AppTheme.cairo(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: onRetry,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                border: Border.all(color: AppTheme.line),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'إعادة المحاولة',
                style: AppTheme.cairo(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'لا يوجد سجل طلبات مكتملة حتى الآن',
        style: AppTheme.cairo(fontSize: 12, color: AppTheme.ink3),
      ),
    );
  }
}

class _OverviewCard extends StatelessWidget {
  final int deliveredCount;
  final int merchantsCount;
  final double totalSpend;
  const _OverviewCard({
    required this.deliveredCount,
    required this.merchantsCount,
    required this.totalSpend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2F2016), Color(0xFF5B3824)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ملخّص مشترياتك',
            style: AppTheme.cairo(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.92),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _pill('طلبات مكتملة: ${arnFormat(deliveredCount)}'),
              _pill('موزّعون: ${arnFormat(merchantsCount)}'),
              _pill('إجمالي: ${fmtIQD(totalSpend)} د.ع'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pill(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        ),
        child: Text(
          text,
          style: AppTheme.cairo(
            fontSize: 10.5,
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}
