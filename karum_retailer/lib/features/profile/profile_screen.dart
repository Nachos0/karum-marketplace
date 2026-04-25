import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../constants/app_strings.dart';
import '../../theme/app_colors.dart';
import '../../core/services/api_service.dart';
import '../auth/auth_service.dart';
import 'notifications_screen.dart';
import 'wallet_screen.dart';
import 'credit_screen.dart';
import 'favorites_screen.dart';
import 'saved_lists_screen.dart';
import 'referral_screen.dart';

// ─── Providers ────────────────────────────────────────────────────────────────

final _profileStatsProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  try {
    final res = await ApiService.get('/retailers/me/credit');
    return res['data'] as Map<String, dynamic>? ?? {};
  } catch (_) {
    return {};
  }
});

// ─── Screen ───────────────────────────────────────────────────────────────────

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final statsAsync = ref.watch(_profileStatsProvider);
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.bgGrey,
      body: CustomScrollView(
        slivers: [
          // ── Hero AppBar ──────────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            automaticallyImplyLeading: false,
            backgroundColor: AppColors.warmWhite,
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined,
                    color: AppColors.copper),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const NotificationsScreen())),
                tooltip: 'الإشعارات',
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.pin,
              background: _ProfileHero(user: user),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Stats row ──────────────────────────────────────────
                  statsAsync.when(
                    data: (stats) {
                      final credit =
                          (stats['availableCreditIQD'] as num?)?.toDouble() ??
                              0;
                      return _StatsRow(availableCredit: credit);
                    },
                    loading: () => _StatsRowSkeleton(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),

                  const SizedBox(height: 24),

                  // ── Services section ────────────────────────────────────
                  Text(AppStrings.services, style: tt.titleMedium),
                  const SizedBox(height: 12),
                  _ServicesGrid(context: context),

                  const SizedBox(height: 24),

                  // ── Settings list ───────────────────────────────────────
                  _SettingsCard(context: context, ref: ref),

                  const SizedBox(height: 24),

                  // ── Version ─────────────────────────────────────────────
                  Text('v1.0.0',
                      textAlign: TextAlign.center,
                      style: tt.bodySmall
                          ?.copyWith(color: AppColors.inkLight)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Profile hero ─────────────────────────────────────────────────────────────

class _ProfileHero extends StatelessWidget {
  final AppUser? user;
  const _ProfileHero({required this.user});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final name = user?.fullName.isNotEmpty == true
        ? user!.fullName
        : AppStrings.guestAccount;
    final phone = user?.phoneNumber ?? '';

    return Container(
      decoration: const BoxDecoration(gradient: AppColors.copperGradient),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Avatar
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: Color.fromRGBO(255, 255, 255, 0.4), width: 3),
                ),
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: Color.fromRGBO(255, 255, 255, 0.2),
                  backgroundImage:
                      (user?.photoUrl.isNotEmpty ?? false)
                          ? NetworkImage(user!.photoUrl)
                          : null,
                  child: (user?.photoUrl.isEmpty ?? true)
                      ? const Icon(Icons.person_rounded,
                          size: 40, color: Colors.white)
                      : null,
                ),
              ),
              const SizedBox(width: 16),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(name,
                        style: tt.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800)),
                    if (phone.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(phone,
                          style: tt.bodySmall?.copyWith(
                              color: Color.fromRGBO(255, 255, 255, 0.75))),
                    ],
                    const SizedBox(height: 10),
                    // Trusted badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Color.fromRGBO(255, 255, 255, 0.2),
                        borderRadius: BorderRadius.circular(50),
                        border: Border.all(
                            color: Color.fromRGBO(255, 255, 255, 0.35)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.verified_rounded,
                              color: Colors.amber, size: 14),
                          const SizedBox(width: 5),
                          Text(AppStrings.trustedMerchant,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Stats row ────────────────────────────────────────────────────────────────

class _StatsRow extends StatelessWidget {
  final double availableCredit;
  const _StatsRow({required this.availableCredit});

  String _fmt(double v) => v
      .toStringAsFixed(0)
      .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.credit_card_outlined,
            iconColor: AppColors.info,
            iconBg: const Color(0xFFE3F2FD),
            label: AppStrings.availableCredit,
            value: '${_fmt(availableCredit)} د.ع',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.verified_outlined,
            iconColor: AppColors.success,
            iconBg: AppColors.successTint,
            label: AppStrings.accountStatus,
            value: AppStrings.accountActive,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String value;

  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadowLight,
              blurRadius: 8,
              offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration:
                BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(height: 10),
          Text(value,
              style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label,
              style: tt.bodySmall?.copyWith(color: AppColors.inkMuted)),
        ],
      ),
    );
  }
}

class _StatsRowSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.bgGrey,
      highlightColor: AppColors.cardWhite,
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 90,
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              height: 90,
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Services grid ────────────────────────────────────────────────────────────

class _ServicesGrid extends StatelessWidget {
  final BuildContext context;
  const _ServicesGrid({required this.context});

  @override
  Widget build(BuildContext _) {
    final items = [
      _ServiceItem(
        icon: Icons.account_balance_wallet_outlined,
        label: AppStrings.karumBalance,
        iconColor: AppColors.info,
        iconBg: const Color(0xFFE3F2FD),
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const WalletScreen())),
      ),
      _ServiceItem(
        icon: Icons.schedule_outlined,
        label: AppStrings.creditLimit,
        iconColor: const Color(0xFF7B1FA2),
        iconBg: const Color(0xFFF3E5F5),
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const CreditScreen())),
      ),
      _ServiceItem(
        icon: Icons.favorite_outline_rounded,
        label: AppStrings.favorites,
        iconColor: AppColors.danger,
        iconBg: AppColors.dangerTint,
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const FavoritesScreen())),
      ),
      _ServiceItem(
        icon: Icons.list_alt_outlined,
        label: AppStrings.myLists,
        iconColor: AppColors.success,
        iconBg: AppColors.successTint,
        onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SavedListsScreen())),
      ),
      _ServiceItem(
        icon: Icons.card_giftcard_outlined,
        label: AppStrings.inviteFriends,
        iconColor: AppColors.warning,
        iconBg: AppColors.warningTint,
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const ReferralScreen())),
      ),
      _ServiceItem(
        icon: Icons.support_agent_outlined,
        label: AppStrings.contactUs,
        iconColor: const Color(0xFF00796B),
        iconBg: const Color(0xFFE0F2F1),
        onTap: () async {
          final uri = Uri.parse('https://wa.me/9647800000000');
          if (await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        },
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.85,
      ),
      itemBuilder: (_, i) => _ServiceTile(item: items[i]),
    );
  }
}

class _ServiceItem {
  final IconData icon;
  final String label;
  final Color iconColor;
  final Color iconBg;
  final VoidCallback onTap;

  const _ServiceItem({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.iconBg,
    required this.onTap,
  });
}

class _ServiceTile extends StatefulWidget {
  final _ServiceItem item;
  const _ServiceTile({required this.item});

  @override
  State<_ServiceTile> createState() => _ServiceTileState();
}

class _ServiceTileState extends State<_ServiceTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 120));
    _scale = Tween<double>(begin: 1.0, end: 0.93).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final item = widget.item;

    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) {
        _ctrl.reverse();
        item.onTap();
      },
      onTapCancel: () => _ctrl.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.cardWhite,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                  color: AppColors.shadowLight,
                  blurRadius: 8,
                  offset: Offset(0, 2)),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                    color: item.iconBg, shape: BoxShape.circle),
                child: Icon(item.icon, color: item.iconColor, size: 24),
              ),
              const SizedBox(height: 10),
              Text(
                item.label,
                style: tt.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700, fontSize: 12),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Settings card ────────────────────────────────────────────────────────────

class _SettingsCard extends StatelessWidget {
  final BuildContext context;
  final WidgetRef ref;
  const _SettingsCard({required this.context, required this.ref});

  @override
  Widget build(BuildContext _) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadowLight,
              blurRadius: 8,
              offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          _SettingsTile(
            icon: Icons.info_outline_rounded,
            iconColor: AppColors.inkMuted,
            label: AppStrings.aboutApp,
            onTap: () => showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: Text(AppStrings.aboutTitle,
                    textAlign: TextAlign.right),
                content: Text(
                  '${AppStrings.aboutBody}\n${AppStrings.version} v1.0.0',
                  textAlign: TextAlign.right,
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(AppStrings.ok),
                  )
                ],
              ),
            ),
          ),
          const Divider(height: 1, indent: 56, endIndent: 16),
          _SettingsTile(
            icon: Icons.logout_rounded,
            iconColor: AppColors.danger,
            iconBg: AppColors.dangerTint,
            label: AppStrings.logout,
            labelColor: AppColors.danger,
            onTap: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: Text(AppStrings.logout,
                      textAlign: TextAlign.right),
                  content: const Text('هل أنت متأكد من تسجيل الخروج؟',
                      textAlign: TextAlign.right),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: Text(AppStrings.back),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                          foregroundColor: AppColors.danger),
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(AppStrings.logout),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) context.go('/login');
              }
            },
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color? iconBg;
  final String label;
  final Color? labelColor;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    this.iconBg,
    required this.label,
    this.labelColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final fg = labelColor ?? AppColors.ink;

    return ListTile(
      onTap: onTap,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: iconBg ?? AppColors.bgGrey,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: iconColor, size: 18),
      ),
      title: Text(label,
          style: tt.labelLarge?.copyWith(
              color: fg, fontWeight: FontWeight.w600)),
      trailing: Icon(Icons.arrow_forward_ios_rounded,
          size: 14, color: AppColors.inkLight),
    );
  }
}
