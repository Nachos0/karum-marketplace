import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/arabic.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/widgets/press_scale.dart';
import '../../core/widgets/fade_in_item.dart';
import '../../core/widgets/karum_shimmer.dart';

// ── Models ────────────────────────────────────────────────────────────────────

class RetailerProfile {
  final String fullName;
  final String storeName;
  final String phone;
  final String loyaltyTier;
  final int totalPoints;
  final int totalOrders;
  final int totalSavingsIQD;

  const RetailerProfile({
    required this.fullName,
    required this.storeName,
    required this.phone,
    required this.loyaltyTier,
    required this.totalPoints,
    required this.totalOrders,
    required this.totalSavingsIQD,
  });

  factory RetailerProfile.fromJson(Map<String, dynamic> j) =>
      RetailerProfile(
        fullName: j['fullName'] as String? ?? '',
        storeName: j['storeName'] as String? ?? '',
        phone: j['phoneNumber'] as String? ?? '',
        loyaltyTier: j['loyaltyTier'] as String? ?? 'برونزي',
        totalPoints:
            (j['totalPointsBalance'] as num?)?.toInt() ?? 0,
        totalOrders: (j['totalOrders'] as num?)?.toInt() ?? 0,
        totalSavingsIQD:
            (j['totalSavingsIQD'] as num?)?.toInt() ?? 0,
      );
}

// ── Provider ──────────────────────────────────────────────────────────────────

final _profileProvider =
    FutureProvider<RetailerProfile>((ref) async {
  final res = await apiGet(ApiEndpoints.retailerMe);
  final data = res['data'] as Map<String, dynamic>? ?? {};
  final statsRes = await apiGet(ApiEndpoints.retailerStats)
      .catchError((_) => <String, dynamic>{});
  final stats =
      statsRes['data'] as Map<String, dynamic>? ?? {};
  return RetailerProfile.fromJson({...data, ...stats});
});

// ── Screen ────────────────────────────────────────────────────────────────────

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_profileProvider);
    final auth = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: async.when(
        loading: () => const _ProfileSkeleton(),
        error: (err, st) => _ProfileBody(profile: null, auth: auth),
        data: (profile) => _ProfileBody(profile: profile, auth: auth),
      ),
    );
  }
}

// ── Skeleton ──────────────────────────────────────────────────────────────────

class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton();

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            children: [
              KarumShimmer(width: double.infinity, height: 220),
              SizedBox(height: AppSpacing.md),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Column(
                  children: List.generate(
                    5,
                    (i) => Padding(
                      padding: EdgeInsets.only(bottom: AppSpacing.sm),
                      child: KarumShimmer(
                          width: double.infinity, height: 56),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Body ──────────────────────────────────────────────────────────────────────

class _ProfileBody extends ConsumerWidget {
  final RetailerProfile? profile;
  final Map<String, dynamic>? auth;

  const _ProfileBody({required this.profile, required this.auth});

  String get _displayName =>
      profile?.storeName ??
      auth?['storeName'] as String? ??
      auth?['fullName'] as String? ??
      '—';

  String get _phone =>
      profile?.phone ??
      auth?['phoneNumber'] as String? ??
      '';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CustomScrollView(
      slivers: [
        // Hero header
        SliverToBoxAdapter(
          child: FadeInItem(
            index: 0,
            child: _HeroHeader(profile: profile, name: _displayName, phone: _phone),
          ),
        ),

        // Stats strip
        if (profile != null)
          SliverToBoxAdapter(
            child: FadeInItem(
              index: 1,
              child: _StatsStrip(profile: profile!),
            ),
          ),

        SliverPadding(
          padding: EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Orders section
              FadeInItem(
                index: 2,
                child: _SectionCard(children: [
                  _NavRow(
                    icon: Icons.receipt_long_outlined,
                    label: Ar.myOrdersLink,
                    sub: Ar.myOrdersLinkSub,
                    onTap: () =>
                        Navigator.of(context).pushNamed('/orders'),
                  ),
                ]),
              ),
              SizedBox(height: AppSpacing.sm),

              // Wallet section
              FadeInItem(
                index: 3,
                child: _SectionCard(children: [
                  _NavRow(
                    icon: Icons.star_border_rounded,
                    label: Ar.loyaltyPoints,
                    sub: profile != null
                        ? '${MoneyFormatter.fmtIQD(profile!.totalPoints)} ${Ar.iqd}'
                        : '',
                    iconColor: AppColors.gold,
                    onTap: () =>
                        Navigator.of(context).pushNamed('/points'),
                  ),
                  _Divider(),
                  _NavRow(
                    icon: Icons.credit_card_rounded,
                    label: Ar.karumPayRow,
                    sub: Ar.karumPayRowSub,
                    soon: true,
                    onTap: null,
                  ),
                ]),
              ),
              SizedBox(height: AppSpacing.sm),

              // Store section
              FadeInItem(
                index: 4,
                child: _SectionCard(children: [
                  _NavRow(
                    icon: Icons.storefront_outlined,
                    label: Ar.savedAddresses,
                    sub: Ar.savedAddressesSub,
                    onTap: () {},
                  ),
                  _Divider(),
                  _NavRow(
                    icon: Icons.card_giftcard_rounded,
                    label: Ar.referralTitle,
                    sub: Ar.referralSub,
                    badge: Ar.newTag,
                    onTap: () =>
                        Navigator.of(context).pushNamed('/referral'),
                  ),
                ]),
              ),
              SizedBox(height: AppSpacing.sm),

              // Settings section
              FadeInItem(
                index: 5,
                child: _SectionCard(children: [
                  _NavRow(
                    icon: Icons.notifications_outlined,
                    label: Ar.notificationsTitle,
                    onTap: () =>
                        Navigator.of(context).pushNamed('/notifications'),
                  ),
                  _Divider(),
                  _NavRow(
                    icon: Icons.settings_outlined,
                    label: Ar.settingsTitle,
                    onTap: () =>
                        Navigator.of(context).pushNamed('/settings'),
                  ),
                  _Divider(),
                  _NavRow(
                    icon: Icons.help_outline_rounded,
                    label: Ar.helpSupport,
                    onTap: () =>
                        Navigator.of(context).pushNamed('/settings'),
                  ),
                  _Divider(),
                  _NavRow(
                    icon: Icons.description_outlined,
                    label: Ar.termsPrivacy,
                    onTap: () {},
                  ),
                ]),
              ),
              SizedBox(height: AppSpacing.sm),

              // Logout
              FadeInItem(
                index: 6,
                child: _SectionCard(children: [
                  _NavRow(
                    icon: Icons.logout_rounded,
                    label: Ar.logout,
                    iconColor: AppColors.coral,
                    labelColor: AppColors.coral,
                    showChevron: false,
                    onTap: () async {
                      await ref.read(authProvider.notifier).logout();
                      if (context.mounted) {
                        Navigator.of(context)
                            .pushReplacementNamed('/login');
                      }
                    },
                  ),
                ]),
              ),

              SizedBox(height: AppSpacing.lg),

              // Version
              FadeInItem(
                index: 7,
                child: Center(
                  child: Text(
                    Ar.appVersion,
                    style: AppTypography.metaSm,
                  ),
                ),
              ),

              SizedBox(height: AppSpacing.xl),
            ]),
          ),
        ),
      ],
    );
  }
}

// ── Hero header ───────────────────────────────────────────────────────────────

class _HeroHeader extends StatelessWidget {
  final RetailerProfile? profile;
  final String name;
  final String phone;

  const _HeroHeader({
    required this.profile,
    required this.name,
    required this.phone,
  });

  @override
  Widget build(BuildContext context) {
    final tier = profile?.loyaltyTier ?? 'برونزي';
    final tierColor = _tierColor(tier);

    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + AppSpacing.lg,
        bottom: AppSpacing.xl,
        left: AppSpacing.lg,
        right: AppSpacing.lg,
      ),
      decoration: const BoxDecoration(
        color: AppColors.ink,
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.brand,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              name.isNotEmpty ? name[0] : '؟',
              style: AppTypography.displayLg
                  .copyWith(color: Colors.white),
            ),
          ),
          SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style:
                      AppTypography.h1.copyWith(color: Colors.white),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (phone.isNotEmpty)
                  Text(
                    phone,
                    style: AppTypography.mono(fontSize: 12, color: Colors.white60),
                  ),
                SizedBox(height: AppSpacing.xs),
                Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm, vertical: 2),
                  decoration: BoxDecoration(
                    color: tierColor.withValues(alpha: 0.2),
                    borderRadius: AppRadius.allPill,
                    border:
                        Border.all(color: tierColor.withValues(alpha: 0.5)),
                  ),
                  child: Text(
                    tier,
                    style: AppTypography.metaSm
                        .copyWith(color: tierColor),
                  ),
                ),
              ],
            ),
          ),
          PressScale(
            onTap: () {},
            child: Icon(Icons.edit_outlined,
                color: Colors.white60, size: 20),
          ),
        ],
      ),
    );
  }

  Color _tierColor(String tier) {
    if (tier.contains('ذهب') || tier.contains('Gold')) return AppColors.gold;
    if (tier.contains('فضة') || tier.contains('Silver')) {
      return AppColors.ink4;
    }
    return const Color(0xFFCD7F32); // bronze
  }
}

// ── Stats strip ───────────────────────────────────────────────────────────────

class _StatsStrip extends StatelessWidget {
  final RetailerProfile profile;
  const _StatsStrip({required this.profile});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.ink2,
      padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: [
          _StatCell(
            value: MoneyFormatter.arn(profile.totalOrders),
            label: Ar.totalOrders,
          ),
          _VDiv(),
          _StatCell(
            value: MoneyFormatter.arn(profile.totalPoints),
            label: Ar.loyaltyPoints,
          ),
          _VDiv(),
          _StatCell(
            value: MoneyFormatter.fmtIQDShort(profile.totalSavingsIQD),
            label: Ar.savedFromKarum,
          ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final String value;
  final String label;
  const _StatCell({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value,
              style: AppTypography.monoPrice
                  .copyWith(color: Colors.white)),
          const SizedBox(height: 2),
          Text(label,
              style: AppTypography.metaSm
                  .copyWith(color: Colors.white60),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _VDiv extends StatelessWidget {
  const _VDiv();
  @override
  Widget build(BuildContext context) => Container(
        width: 1, height: 28, color: Colors.white12);
}

// ── Section card ──────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final List<Widget> children;
  const _SectionCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.allCard,
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) => Divider(
      height: 0, indent: 52, color: AppColors.line);
}

// ── Nav row ───────────────────────────────────────────────────────────────────

class _NavRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? sub;
  final Color? iconColor;
  final Color? labelColor;
  final String? badge;
  final bool soon;
  final bool showChevron;
  final VoidCallback? onTap;

  const _NavRow({
    required this.icon,
    required this.label,
    this.sub,
    this.iconColor,
    this.labelColor,
    this.badge,
    this.soon = false,
    this.showChevron = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.md12, vertical: AppSpacing.md),
        child: Row(
          children: [
            Icon(icon,
                size: 22,
                color: iconColor ??
                    (onTap == null ? AppColors.ink4 : AppColors.ink2)),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        label,
                        style: AppTypography.bodyMd.copyWith(
                          color: labelColor ??
                              (onTap == null
                                  ? AppColors.ink4
                                  : AppColors.ink),
                        ),
                      ),
                      if (badge != null) ...[
                        SizedBox(width: AppSpacing.xs),
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.brand,
                            borderRadius: AppRadius.allPill,
                          ),
                          child: Text(badge!,
                              style: AppTypography.metaXs
                                  .copyWith(color: Colors.white)),
                        ),
                      ],
                      if (soon) ...[
                        SizedBox(width: AppSpacing.xs),
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.brandSoft,
                            borderRadius: AppRadius.allPill,
                          ),
                          child: Text('قريباً',
                              style: AppTypography.metaXs
                                  .copyWith(color: AppColors.brand)),
                        ),
                      ],
                    ],
                  ),
                  if (sub != null && sub!.isNotEmpty)
                    Text(sub!,
                        style: AppTypography.bodySm
                            .copyWith(color: AppColors.ink3)),
                ],
              ),
            ),
            if (showChevron)
              Icon(Icons.chevron_left_rounded,
                  color: AppColors.ink4, size: 20),
          ],
        ),
      ),
    );
  }
}
