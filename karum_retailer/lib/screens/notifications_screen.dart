import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/api_providers.dart';
import '../theme.dart';
import '../widgets/pressable.dart';

// Static fallback shown while loading or if API returns empty
const _staticNotifs = [
  _Notif(
    title: 'طلبك في الطريق إليك!',
    body: 'الطلب KR-10481 من سبر الرشيد خرج من المستودع.',
    time: 'منذ ٣٠ دقيقة',
    icon: Icons.local_shipping_outlined,
    iconBg: Color(0xFFDCEDE2),
    iconColor: Color(0xFF177348),
    unread: true,
  ),
  _Notif(
    title: 'عرض فلاش! خصم ١٢٪ على الأرز',
    body: 'العرض ينتهي خلال ٤ ساعات — لا تفوّته.',
    time: 'منذ ساعتين',
    icon: Icons.local_offer_outlined,
    iconBg: Color(0xFFF3E0D2),
    iconColor: Color(0xFFB85A2C),
    unread: true,
  ),
  _Notif(
    title: 'تم تأكيد طلبك',
    body: 'الطلب KR-10479 من مخازن النجف قيد التجهيز.',
    time: 'منذ ٥ ساعات',
    icon: Icons.check_circle_outline,
    iconBg: Color(0xFFDDE7FA),
    iconColor: Color(0xFF1F5FCF),
  ),
  _Notif(
    title: 'تذكير: موعد الدفع',
    body: 'مستحق ٢٤٠٫٠٠٠ د.ع خلال ٧ أيام.',
    time: 'أمس',
    icon: Icons.payments_outlined,
    iconBg: Color(0xFFF4E4C8),
    iconColor: Color(0xFFA6691A),
  ),
];

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifsAsync = ref.watch(notificationsProvider);
    final apiNotifs = notifsAsync.valueOrNull ?? [];

    // Convert API notifications to display model; fall back to static if empty
    final notifs = apiNotifs.isNotEmpty
        ? apiNotifs.map((n) => _Notif(
            title: n['title']?.toString() ?? '',
            body: n['body']?.toString() ?? n['message']?.toString() ?? '',
            time: n['createdAt']?.toString() ?? '',
            icon: _iconForType(n['type']?.toString()),
            iconBg: _bgForType(n['type']?.toString()),
            iconColor: _fgForType(n['type']?.toString()),
            unread: n['isRead'] == false || n['read'] == false,
          )).toList()
        : _staticNotifs;

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: AppTheme.surface,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Row(children: [
                Pressable(
                  onTap: () => context.pop(),
                  child: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(color: AppTheme.surface2, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
                    child: const Icon(Icons.arrow_forward, size: 16, color: AppTheme.ink),
                  ),
                ),
                const SizedBox(width: 10),
                Text('الإشعارات', style: AppTheme.cairo(fontSize: 18, fontWeight: FontWeight.w900)),
              ]),
            ),
            if (notifsAsync.isLoading)
              const Expanded(child: Center(child: CircularProgressIndicator(color: AppTheme.brand)))
            else
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: notifs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _NotifCard(notif: notifs[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static IconData _iconForType(String? type) {
    switch (type?.toLowerCase()) {
      case 'order': return Icons.local_shipping_outlined;
      case 'promotion': return Icons.local_offer_outlined;
      case 'payment': return Icons.payments_outlined;
      default: return Icons.notifications_outlined;
    }
  }

  static Color _bgForType(String? type) {
    switch (type?.toLowerCase()) {
      case 'order': return const Color(0xFFDCEDE2);
      case 'promotion': return const Color(0xFFF3E0D2);
      case 'payment': return const Color(0xFFF4E4C8);
      default: return const Color(0xFFDDE7FA);
    }
  }

  static Color _fgForType(String? type) {
    switch (type?.toLowerCase()) {
      case 'order': return const Color(0xFF177348);
      case 'promotion': return const Color(0xFFB85A2C);
      case 'payment': return const Color(0xFFA6691A);
      default: return const Color(0xFF1F5FCF);
    }
  }
}

class _Notif {
  final String title;
  final String body;
  final String time;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final bool unread;

  const _Notif({
    required this.title, required this.body, required this.time,
    required this.icon, required this.iconBg, required this.iconColor,
    this.unread = false,
  });
}

class _NotifCard extends StatelessWidget {
  final _Notif notif;
  const _NotifCard({required this.notif});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: notif.unread ? AppTheme.brandTint : AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: notif.unread ? AppTheme.brand.withValues(alpha: 0.2) : AppTheme.line),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(color: notif.iconBg, borderRadius: BorderRadius.circular(12)),
              child: Icon(notif.icon, size: 20, color: notif.iconColor),
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(child: Text(notif.title, style: AppTheme.cairo(fontSize: 13, fontWeight: notif.unread ? FontWeight.w800 : FontWeight.w700))),
                  if (notif.unread)
                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppTheme.brand, shape: BoxShape.circle)),
                ]),
                const SizedBox(height: 3),
                Text(notif.body, style: AppTheme.cairo(fontSize: 12, color: AppTheme.ink3, height: 1.4)),
                const SizedBox(height: 6),
                Text(notif.time, style: AppTheme.mono(fontSize: 10, color: AppTheme.ink4)),
              ],
            )),
          ],
        ),
      ),
    );
  }
}
