import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/api_providers.dart';
import '../theme.dart';
import '../widgets/pressable.dart';
import '../widgets/soon_badge.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final retailerAsync = ref.watch(retailerMeProvider);
    final statsAsync = ref.watch(retailerStatsProvider);
    final retailer = retailerAsync.valueOrNull;
    final stats = statsAsync.valueOrNull;
    final shopName = retailer?.shopName.trim().isNotEmpty == true
        ? retailer!.shopName
        : 'حساب غير مكتمل';
    final ownerName = retailer?.fullName.trim().isNotEmpty == true
        ? retailer!.fullName
        : 'يرجى تحديث الاسم';
    final city = retailer?.city?.trim().isNotEmpty == true
        ? retailer!.city!.trim()
        : 'المدينة غير محددة';
    final district = retailer?.neighborhoodZoneName?.trim() ?? '';
    final cityAndDistrict = district.isNotEmpty ? '$city - $district' : city;
    final tier = stats?.loyaltyTier ?? '—';
    final totalOrders = stats?.thisMonthOrders ?? 0;
    final totalSaved = stats?.totalSavingsIQD ?? 0;
    final loyaltyPoints = stats?.totalPointsBalance ?? 0;

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (retailerAsync.isLoading)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Text(
                    'جاري تحميل بيانات الحساب...',
                    style: AppTheme.cairo(fontSize: 11, color: AppTheme.ink3),
                  ),
                ),
              if (retailerAsync.hasError)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Text(
                    'تعذر تحميل بيانات الحساب. أعد المحاولة من شاشة الحساب.',
                    style: AppTheme.cairo(fontSize: 11, color: AppTheme.red),
                  ),
                ),
              if (statsAsync.hasError)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Text(
                    'تعذر تحميل إحصاءات الحساب حالياً.',
                    style: AppTheme.cairo(fontSize: 11, color: AppTheme.red),
                  ),
                ),
              // User card
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [Color(0xFFB85A2C), Color(0xFF7A3818)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Center(
                            child: Text(
                              shopName.isNotEmpty
                                  ? shopName.substring(0, 1)
                                  : 'م',
                              style: AppTheme.cairo(
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                shopName,
                                style: AppTheme.cairo(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                ownerName,
                                style: AppTheme.cairo(
                                  fontSize: 12,
                                  color: Colors.white.withValues(alpha: 0.8),
                                ),
                              ),
                              Text(
                                cityAndDistrict,
                                style: AppTheme.cairo(
                                  fontSize: 11,
                                  color: Colors.white.withValues(alpha: 0.6),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Text(
                            tier,
                            style: AppTheme.mono(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: .1,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _StatCard(
                          'الطلبات',
                          arnFormat(totalOrders),
                          light: true,
                        ),
                        const SizedBox(width: 8),
                        _StatCard(
                          'الوفورات',
                          '${fmtIQD(totalSaved)} د.ع',
                          light: true,
                        ),
                        const SizedBox(width: 8),
                        _StatCard(
                          'نقاط الولاء',
                          arnFormat(loyaltyPoints),
                          light: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Menu items
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.line),
                ),
                child: Column(
                  children: [
                    _MenuItem(
                      icon: Icons.person_outline_rounded,
                      label: 'الملف الشخصي',
                      onTap: () => context.push('/edit-profile'),
                    ),
                    _Divider(),
                    _MenuItem(
                      icon: Icons.location_on_outlined,
                      label: 'العناوين المحفوظة',
                      onTap: () => context.push('/addresses'),
                    ),
                    _Divider(),
                    _MenuItem(
                      icon: Icons.receipt_long_outlined,
                      label: 'طلباتي',
                      onTap: () => context.go('/orders'),
                    ),
                    _Divider(),
                    _MenuItem(
                      icon: Icons.account_balance_wallet_outlined,
                      label: 'كارم Pay',
                      onTap: null,
                      soon: true,
                    ),
                    _Divider(),
                    _MenuItem(
                      icon: Icons.notifications_outlined,
                      label: 'الإشعارات',
                      onTap: () => context.push('/notifications'),
                    ),
                    _Divider(),
                    _MenuItem(
                      icon: Icons.help_outline_rounded,
                      label: 'المساعدة والدعم',
                      onTap: () => context.push('/help'),
                    ),
                    _Divider(),
                    _MenuItem(
                      icon: Icons.logout_rounded,
                      label: 'تسجيل الخروج',
                      onTap: () async {
                        await ref.read(authProvider.notifier).logout();
                        if (context.mounted) context.go('/login');
                      },
                      destructive: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Center(
                child: Text(
                  'كارم · الإصدار ١.٠',
                  style: AppTheme.mono(fontSize: 10, color: AppTheme.ink4),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final bool light;
  final bool soon;
  const _StatCard(
    this.label,
    this.value, {
    this.light = false,
    this.soon = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: light
              ? Colors.white.withValues(alpha: 0.12)
              : AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: light ? Colors.white.withValues(alpha: 0.15) : AppTheme.line,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.cairo(
                      fontSize: 10,
                      color: light
                          ? Colors.white.withValues(alpha: 0.7)
                          : AppTheme.ink3,
                    ),
                  ),
                ),
                if (soon) ...[const SizedBox(width: 4), const SoonBadge()],
              ],
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: AppTheme.mono(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: light ? Colors.white : AppTheme.ink,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool soon;
  final bool destructive;
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.soon = false,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = destructive ? AppTheme.red : AppTheme.ink;
    final disabled = onTap == null;
    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: disabled ? AppTheme.ink4 : color),
            const SizedBox(width: 12),
            Text(
              label,
              style: AppTheme.cairo(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: disabled ? AppTheme.ink4 : color,
              ),
            ),
            if (soon) ...[const SizedBox(width: 8), const SoonBadge()],
            const Spacer(),
            if (!destructive && onTap != null)
              const Icon(Icons.arrow_back_ios, size: 13, color: AppTheme.ink4),
          ],
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, color: AppTheme.line, indent: 16, endIndent: 16);
}
