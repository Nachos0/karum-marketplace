import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/services/api_service.dart';

final _notificationsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final res = await ApiService.get('/notifications/me?pageSize=50');
  return res as Map<String, dynamic>;
});

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifAsync = ref.watch(_notificationsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text('الإشعارات', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Color(0xFFB87333)),
        actions: [
          TextButton(
            onPressed: () async {
              try {
                await ApiService.post('/notifications/me/read-all');
                ref.invalidate(_notificationsProvider);
              } catch (_) {}
            },
            child: const Text('قراءة الكل', style: TextStyle(color: Color(0xFFB87333), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: notifAsync.when(
        data: (response) {
          final notifications = (response['data'] as List?) ?? [];

          if (notifications.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_none_outlined, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text('لا توجد إشعارات', style: TextStyle(fontSize: 18, color: Colors.grey, fontWeight: FontWeight.bold)),
                ],
              ),
            );
          }

          // Group by day
          final grouped = _groupByDay(notifications);
          final dayKeys = grouped.keys.toList();

          return RefreshIndicator(
            color: const Color(0xFFB87333),
            onRefresh: () async => ref.invalidate(_notificationsProvider),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: dayKeys.length,
              itemBuilder: (_, i) {
                final dayLabel = dayKeys[i];
                final items = grouped[dayLabel]!;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(bottom: 10, top: i == 0 ? 0 : 16),
                      child: Text(dayLabel,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey)),
                    ),
                    ...items.map((n) => _NotifRow(
                      notif: n as Map<String, dynamic>,
                      onTap: () async {
                        final id = n['id'];
                        if (id != null && n['isRead'] == false) {
                          await ApiService.patch('/notifications/$id/read');
                          ref.invalidate(_notificationsProvider);
                        }
                      },
                    )),
                  ],
                );
              },
            ),
          );
        },
        loading: () => _NotifSkeleton(),
        error: (e, _) => Center(
          child: ElevatedButton(
            onPressed: () => ref.invalidate(_notificationsProvider),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFB87333)),
            child: const Text('إعادة المحاولة', style: TextStyle(color: Colors.white)),
          ),
        ),
      ),
    );
  }

  Map<String, List<dynamic>> _groupByDay(List<dynamic> notifs) {
    final Map<String, List<dynamic>> groups = {};
    final now = DateTime.now();
    for (final n in notifs) {
      final date = DateTime.tryParse((n as Map<String, dynamic>)['createdAt'] ?? '');
      String label;
      if (date == null) {
        label = 'قديمة';
      } else {
        final diff = now.difference(date).inDays;
        if (diff == 0) label = 'اليوم';
        else if (diff == 1) label = 'الأمس';
        else if (diff <= 7) label = 'هذا الأسبوع';
        else label = 'أقدم';
      }
      groups.putIfAbsent(label, () => []).add(n);
    }
    return groups;
  }
}

class _NotifRow extends StatelessWidget {
  final Map<String, dynamic> notif;
  final VoidCallback onTap;

  const _NotifRow({required this.notif, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isRead = notif['isRead'] == true;
    final title = notif['title'] ?? '';
    final body = notif['body'] ?? '';
    final type = notif['type'] ?? '';
    final date = DateTime.tryParse(notif['createdAt'] ?? '');
    final relativeTime = _relative(date);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: isRead ? null : const Border(
            right: BorderSide(color: Color(0xFFB87333), width: 3),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isRead ? 0.03 : 0.07),
              blurRadius: 8,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          leading: Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: _typeColor(type).withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(_typeIcon(type), color: _typeColor(type), size: 20),
          ),
          title: Text(title,
              style: TextStyle(fontWeight: isRead ? FontWeight.normal : FontWeight.bold, fontSize: 13)),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(body, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 2),
              Text(relativeTime, style: const TextStyle(fontSize: 10, color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }

  String _relative(DateTime? date) {
    if (date == null) return '';
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'الآن';
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
    return 'منذ ${diff.inDays} يوم';
  }

  IconData _typeIcon(String type) => switch (type) {
    'NewOrder' => Icons.receipt_long_outlined,
    'StatusUpdate' => Icons.local_shipping_outlined,
    'FlashDeal' => Icons.bolt_outlined,
    'CreditAlert' => Icons.credit_card_outlined,
    'RepaymentDue' => Icons.schedule_outlined,
    'Referral' => Icons.card_giftcard_outlined,
    _ => Icons.notifications_outlined,
  };

  Color _typeColor(String type) => switch (type) {
    'NewOrder' => Colors.blue,
    'StatusUpdate' => Colors.teal,
    'FlashDeal' => Colors.orange,
    'CreditAlert' => Colors.red,
    'RepaymentDue' => Colors.amber,
    'Referral' => Colors.purple,
    _ => Colors.grey,
  };
}

class _NotifSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 6,
        itemBuilder: (_, __) => Container(
          margin: const EdgeInsets.only(bottom: 10),
          height: 72,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}
