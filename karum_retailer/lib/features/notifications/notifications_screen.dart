import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/arabic.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/press_scale.dart';
import '../../core/widgets/fade_in_item.dart';
import '../../core/widgets/karum_shimmer.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/karum_toast.dart';

// ── Model ─────────────────────────────────────────────────────────────────────

class NotifItem {
  final int id;
  final String title;
  final String body;
  final String type; // order | promo | system
  final bool isRead;
  final String createdAt;

  const NotifItem({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.isRead,
    required this.createdAt,
  });

  factory NotifItem.fromJson(Map<String, dynamic> j) => NotifItem(
        id: (j['id'] as num?)?.toInt() ?? 0,
        title: j['title'] as String? ?? '',
        body: j['body'] as String? ?? j['message'] as String? ?? '',
        type: j['type'] as String? ?? 'system',
        isRead: j['isRead'] as bool? ?? false,
        createdAt: j['createdAt'] as String? ?? '',
      );
}

// ── Providers ─────────────────────────────────────────────────────────────────

final _notifsProvider =
    FutureProvider<List<NotifItem>>((ref) async {
  final res =
      await apiGet(ApiEndpoints.notifications, params: {'pageSize': '50'});
  final list = res['data'] as List? ?? [];
  return list
      .map((e) => NotifItem.fromJson(e as Map<String, dynamic>))
      .toList();
});

// ── Screen ────────────────────────────────────────────────────────────────────

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_notifsProvider);
    final hasUnread = async.maybeWhen(
      data: (list) => list.any((n) => !n.isRead),
      orElse: () => false,
    );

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
        title: Text(Ar.notificationsTitle, style: AppTypography.h1),
        actions: [
          if (hasUnread)
            PressScale(
              onTap: () async {
                try {
                  await apiPost(ApiEndpoints.notificationsReadAll, body: {});
                  ref.invalidate(_notifsProvider);
                } catch (_) {
                  if (context.mounted) {
                    KarumToast.show(context, Ar.serverError, isError: true);
                  }
                }
              },
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Text(
                  Ar.notifMarkAllRead,
                  style:
                      AppTypography.bodySm.copyWith(color: AppColors.brand),
                ),
              ),
            ),
        ],
      ),
      body: async.when(
        loading: () => const _NotifSkeleton(),
        error: (err, st) => AppErrorState(
          onRetry: () => ref.invalidate(_notifsProvider),
        ),
        data: (notifs) {
          if (notifs.isEmpty) {
            return AppEmptyState(
              emoji: '🔔',
              title: Ar.notifEmpty,
              subtitle: Ar.notifEmptySub,
            );
          }
          return RefreshIndicator(
            color: AppColors.brand,
            onRefresh: () async => ref.invalidate(_notifsProvider),
            child: ListView.builder(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
              itemCount: notifs.length,
              itemBuilder: (context, i) => FadeInItem(
                index: i,
                child: _NotifCard(
                  item: notifs[i],
                  onTap: () async {
                    if (!notifs[i].isRead) {
                      try {
                        await apiPost(
                          ApiEndpoints.notificationRead(notifs[i].id),
                          body: {},
                        );
                        ref.invalidate(_notifsProvider);
                      } catch (_) {}
                    }
                    // navigate based on type
                    if (context.mounted &&
                        notifs[i].type == 'order') {
                      Navigator.of(context).pushNamed('/orders');
                    }
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Skeleton ──────────────────────────────────────────────────────────────────

class _NotifSkeleton extends StatelessWidget {
  const _NotifSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: EdgeInsets.symmetric(
          vertical: AppSpacing.sm, horizontal: AppSpacing.md),
      itemCount: 8,
      itemBuilder: (context, i) => Padding(
        padding: EdgeInsets.only(bottom: AppSpacing.sm),
        child: KarumShimmer(width: double.infinity, height: 72),
      ),
    );
  }
}

// ── Notif card ────────────────────────────────────────────────────────────────

class _NotifCard extends StatelessWidget {
  final NotifItem item;
  final VoidCallback onTap;

  const _NotifCard({required this.item, required this.onTap});

  IconData get _icon => switch (item.type) {
        'order' => Icons.receipt_long_outlined,
        'promo' => Icons.local_offer_outlined,
        _ => Icons.notifications_outlined,
      };

  Color get _iconColor => switch (item.type) {
        'order' => AppColors.brand,
        'promo' => AppColors.green,
        _ => AppColors.ink3,
      };

  Color get _iconBg => switch (item.type) {
        'order' => AppColors.brandSoft,
        'promo' => AppColors.greenSoft,
        _ => AppColors.line,
      };

  String _timeAgo(String iso) {
    if (iso.isEmpty) return '';
    try {
      final dt = DateTime.parse(iso).toLocal();
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 60) return '${diff.inMinutes} د';
      if (diff.inHours < 24) return '${diff.inHours} س';
      return '${diff.inDays} ي';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        color: item.isRead
            ? AppColors.surface
            : AppColors.brandSoft.withValues(alpha: 0.4),
        padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon bubble
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _iconBg,
                shape: BoxShape.circle,
              ),
              child:
                  Icon(_icon, size: 20, color: _iconColor),
            ),
            SizedBox(width: AppSpacing.md),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: AppTypography.bodyMd.copyWith(
                            fontWeight: item.isRead
                                ? FontWeight.w500
                                : FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: AppSpacing.sm),
                      Text(
                        _timeAgo(item.createdAt),
                        style: AppTypography.metaSm,
                      ),
                      if (!item.isRead) ...[
                        SizedBox(width: AppSpacing.xs),
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: AppColors.brand,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: 2),
                  Text(
                    item.body,
                    style: AppTypography.bodySm
                        .copyWith(color: AppColors.ink3),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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
