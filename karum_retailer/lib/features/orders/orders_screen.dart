import 'package:flutter/material.dart';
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
import '../../core/widgets/app_empty_state.dart';

// ── Models ────────────────────────────────────────────────────────────────────

class OrderSummary {
  final String id;
  final String status;
  final String merchantName;
  final String? merchantLogoUrl;
  final int totalIQD;
  final int itemCount;
  final String createdAt; // ISO string from API
  final double progress;

  const OrderSummary({
    required this.id,
    required this.status,
    required this.merchantName,
    this.merchantLogoUrl,
    required this.totalIQD,
    required this.itemCount,
    required this.createdAt,
    required this.progress,
  });

  factory OrderSummary.fromJson(Map<String, dynamic> j) {
    final status = j['status'] as String? ?? 'pending';
    final progress = _progressFor(status);
    return OrderSummary(
      id: j['id']?.toString() ?? '',
      status: status,
      merchantName: j['merchantName'] as String? ?? '',
      merchantLogoUrl: j['merchantLogoUrl'] as String?,
      totalIQD: (j['totalAmount'] as num?)?.toInt() ?? 0,
      itemCount: (j['itemCount'] as num?)?.toInt() ?? 0,
      createdAt: j['createdAt'] as String? ?? '',
      progress: progress,
    );
  }

  static double _progressFor(String status) => switch (status) {
        'delivered' => 1.0,
        'ontheway' => 0.75,
        'preparing' => 0.50,
        'accepted' => 0.25,
        _ => 0.10,
      };

  bool get isActive =>
      status == 'pending' ||
      status == 'accepted' ||
      status == 'preparing' ||
      status == 'ontheway';

  bool get isCompleted => status == 'delivered';
  bool get isCancelled => status == 'cancelled' || status == 'disputed';
}

// ── Providers ─────────────────────────────────────────────────────────────────

// tab: 0=active, 1=completed, 2=cancelled
final _ordersTabProvider = StateProvider<int>((ref) => 0);

final _ordersProvider = FutureProvider<List<OrderSummary>>((ref) async {
  final res = await apiGet(ApiEndpoints.myOrders, params: {'pageSize': '50'});
  final list = res['data'] as List? ?? [];
  return list
      .map((e) => OrderSummary.fromJson(e as Map<String, dynamic>))
      .toList();
});

// ── Screen ────────────────────────────────────────────────────────────────────

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        centerTitle: false,
        title: Text(Ar.myOrders, style: AppTypography.h1),
        bottom: _TabBar(),
      ),
      body: const _TabBody(),
    );
  }
}

// ── Tab bar ───────────────────────────────────────────────────────────────────

class _TabBar extends ConsumerWidget implements PreferredSizeWidget {
  const _TabBar();

  @override
  Size get preferredSize => const Size.fromHeight(44);

  static const _tabs = [Ar.tabActive, Ar.tabCompleted, Ar.tabCancelled];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(_ordersTabProvider);
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding:
            EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 6),
        itemCount: _tabs.length,
        itemBuilder: (context, i) {
          final selected = i == active;
          return Padding(
            padding: EdgeInsets.only(left: AppSpacing.sm),
            child: PressScale(
              onTap: () =>
                  ref.read(_ordersTabProvider.notifier).state = i,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg, vertical: 4),
                decoration: BoxDecoration(
                  color: selected ? AppColors.brand : AppColors.surface,
                  borderRadius: AppRadius.allPill,
                  border: Border.all(
                    color:
                        selected ? AppColors.brand : AppColors.line,
                  ),
                ),
                child: Text(
                  _tabs[i],
                  style: AppTypography.btnSm.copyWith(
                    color: selected ? Colors.white : AppColors.ink3,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Tab body ──────────────────────────────────────────────────────────────────

class _TabBody extends ConsumerWidget {
  const _TabBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(_ordersTabProvider);
    final async = ref.watch(_ordersProvider);

    return async.when(
      loading: () => const _OrdersSkeleton(),
      error: (err, st) => AppErrorState(
        onRetry: () => ref.invalidate(_ordersProvider),
      ),
      data: (all) {
        final orders = switch (tab) {
          0 => all.where((o) => o.isActive).toList(),
          1 => all.where((o) => o.isCompleted).toList(),
          _ => all.where((o) => o.isCancelled).toList(),
        };

        if (orders.isEmpty) {
          return AppEmptyState(
            emoji: tab == 0 ? '📦' : tab == 1 ? '✅' : '🚫',
            title: Ar.noOrdersInList,
            subtitle: tab == 0 ? Ar.emptyOrdersSub : '',
          );
        }

        return RefreshIndicator(
          color: AppColors.brand,
          onRefresh: () async => ref.invalidate(_ordersProvider),
          child: ListView.builder(
            padding: EdgeInsets.only(
                top: AppSpacing.md, bottom: AppSpacing.xl),
            itemCount: orders.length,
            itemBuilder: (context, i) => FadeInItem(
              index: i,
              child: _OrderCard(order: orders[i]),
            ),
          ),
        );
      },
    );
  }
}

// ── Skeleton ──────────────────────────────────────────────────────────────────

class _OrdersSkeleton extends StatelessWidget {
  const _OrdersSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: EdgeInsets.all(AppSpacing.md),
      itemCount: 5,
      itemBuilder: (context, i) => Padding(
        padding: EdgeInsets.only(bottom: AppSpacing.md),
        child: KarumShimmer(
          width: double.infinity,
          height: 110,
        ),
      ),
    );
  }
}

// ── Order card ────────────────────────────────────────────────────────────────

class _OrderCard extends StatelessWidget {
  final OrderSummary order;
  const _OrderCard({required this.order});

  String get _statusLabel => switch (order.status) {
        'pending' => Ar.statusPending,
        'accepted' => Ar.statusAccepted,
        'preparing' => Ar.statusPreparing,
        'ontheway' => Ar.statusOnTheWay,
        'delivered' => Ar.statusDelivered,
        'cancelled' => Ar.statusCancelled,
        _ => Ar.statusDisputed,
      };

  Color get _statusColor => switch (order.status) {
        'delivered' => AppColors.green,
        'ontheway' || 'preparing' || 'accepted' => AppColors.brand,
        'cancelled' || 'disputed' => AppColors.coral,
        _ => AppColors.ink3,
      };

  Color get _statusBg => switch (order.status) {
        'delivered' => AppColors.greenSoft,
        'ontheway' || 'preparing' || 'accepted' => AppColors.brandSoft,
        'cancelled' || 'disputed' => AppColors.redSoft,
        _ => AppColors.line,
      };

  String _formatDate(String iso) {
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
    return PressScale(
      onTap: () => Navigator.of(context).pushNamed(
        '/order-detail',
        arguments: {'orderId': order.id},
      ),
      child: Container(
        margin: EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.xs),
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
            // Row 1: merchant + status + chevron
            Row(
              children: [
                // Logo placeholder
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.brandSoft,
                    borderRadius: AppRadius.allChip,
                  ),
                  alignment: Alignment.center,
                  child: order.merchantLogoUrl != null
                      ? ClipRRect(
                          borderRadius: AppRadius.allChip,
                          child: Image.network(
                            order.merchantLogoUrl!,
                            width: 36,
                            height: 36,
                            fit: BoxFit.cover,
                            errorBuilder: (ctx, err, st) => _initial(),
                          ),
                        )
                      : _initial(),
                ),
                SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.merchantName,
                          style: AppTypography.cardTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      Text(
                        _formatDate(order.createdAt),
                        style: AppTypography.metaSm,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm, vertical: 3),
                  decoration: BoxDecoration(
                    color: _statusBg,
                    borderRadius: AppRadius.allPill,
                  ),
                  child: Text(_statusLabel,
                      style: AppTypography.metaSm
                          .copyWith(color: _statusColor)),
                ),
                SizedBox(width: AppSpacing.xs),
                Icon(Icons.chevron_left_rounded,
                    color: AppColors.ink4, size: 18),
              ],
            ),

            // Progress bar (only for active)
            if (order.isActive) ...[
              SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: AppRadius.allPill,
                child: LinearProgressIndicator(
                  value: order.progress,
                  backgroundColor: AppColors.line,
                  color: AppColors.brand,
                  minHeight: 4,
                ),
              ),
            ],

            SizedBox(height: AppSpacing.sm),

            // Row 2: items count + total + reorder
            Row(
              children: [
                Text(
                  '${MoneyFormatter.arn(order.itemCount)} ${Ar.itemsCount}',
                  style:
                      AppTypography.bodySm.copyWith(color: AppColors.ink3),
                ),
                SizedBox(width: AppSpacing.md),
                Text(
                  MoneyFormatter.fmtIQDFull(order.totalIQD),
                  style: AppTypography.monoPrice,
                ),
                const Spacer(),
                if (order.isCompleted)
                  PressScale(
                    onTap: () {}, // wired in step 29
                    child: Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.md, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.brandSoft,
                        borderRadius: AppRadius.allPill,
                      ),
                      child: Text(Ar.reorder,
                          style: AppTypography.btnSm
                              .copyWith(color: AppColors.brand)),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _initial() {
    final letter = order.merchantName.isNotEmpty
        ? order.merchantName[0]
        : '؟';
    return Text(letter,
        style: AppTypography.h2.copyWith(color: AppColors.brand));
  }
}
