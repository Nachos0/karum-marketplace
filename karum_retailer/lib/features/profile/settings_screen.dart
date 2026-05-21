import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/arabic.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/press_scale.dart';
import '../../core/widgets/fade_in_item.dart';
import '../../core/widgets/karum_toast.dart';

// ── Providers ─────────────────────────────────────────────────────────────────

final _notifOrdersProvider = StateNotifierProvider<_BoolNotifier, bool>(
  (ref) => _BoolNotifier('notif_orders', defaultValue: true),
);

final _notifPromosProvider = StateNotifierProvider<_BoolNotifier, bool>(
  (ref) => _BoolNotifier('notif_promos', defaultValue: true),
);

class _BoolNotifier extends StateNotifier<bool> {
  final String _key;

  _BoolNotifier(this._key, {required bool defaultValue}) : super(defaultValue) {
    _load(defaultValue);
  }

  Future<void> _load(bool def) async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) state = prefs.getBool(_key) ?? def;
  }

  Future<void> toggle() async {
    final next = !state;
    state = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, next);
  }
}

// ── Screen ────────────────────────────────────────────────────────────────────

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        centerTitle: false,
        leading: PressScale(
          onTap: () => Navigator.of(context).pop(),
          child: const Icon(Icons.arrow_forward_ios_rounded,
              color: AppColors.ink, size: 18),
        ),
        title: Text(Ar.settingsTitle, style: AppTypography.h1),
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.md),
        children: [
          // ── Notifications ────────────────────────────────────────
          FadeInItem(
            index: 0,
            child: _SectionLabel(Ar.settingsNotif),
          ),
          FadeInItem(
            index: 1,
            child: _SectionCard(children: [
              _ToggleRow(
                icon: Icons.receipt_long_outlined,
                label: Ar.settingsNotifOrders,
                sub: Ar.settingsNotifSub,
                provider: _notifOrdersProvider,
              ),
              _Divider(),
              _ToggleRow(
                icon: Icons.local_offer_outlined,
                label: Ar.settingsNotifPromos,
                sub: Ar.settingsNotifPromoSub,
                provider: _notifPromosProvider,
              ),
            ]),
          ),
          SizedBox(height: AppSpacing.lg),

          // ── Account ──────────────────────────────────────────────
          FadeInItem(
            index: 2,
            child: _SectionLabel(Ar.settingsAccount),
          ),
          FadeInItem(
            index: 3,
            child: _SectionCard(children: [
              _NavRow(
                icon: Icons.person_outline_rounded,
                label: Ar.settingsEditProfile,
                sub: Ar.settingsEditProfileSub,
                onTap: () {},
              ),
              _Divider(),
              _NavRow(
                icon: Icons.phone_outlined,
                label: Ar.settingsChangePhone,
                onTap: () {},
              ),
            ]),
          ),
          SizedBox(height: AppSpacing.lg),

          // ── App ──────────────────────────────────────────────────
          FadeInItem(
            index: 4,
            child: _SectionLabel(Ar.settingsApp),
          ),
          FadeInItem(
            index: 5,
            child: _SectionCard(children: [
              _NavRow(
                icon: Icons.delete_sweep_outlined,
                label: Ar.settingsClearCache,
                sub: Ar.settingsClearCacheSub,
                onTap: () async {
                  final prefs = await SharedPreferences.getInstance();
                  // Clear only cache keys, not auth/settings
                  final allKeys = prefs.getKeys();
                  for (final key in allKeys) {
                    if (key.startsWith('cache_') ||
                        key.startsWith('search_')) {
                      await prefs.remove(key);
                    }
                  }
                  if (context.mounted) {
                    KarumToast.show(context, Ar.settingsCacheCleared);
                  }
                },
              ),
              _Divider(),
              _NavRow(
                icon: Icons.info_outline_rounded,
                label: Ar.settingsAbout,
                sub: Ar.appVersion,
                onTap: () => _showAboutDialog(context),
              ),
            ]),
          ),
          SizedBox(height: AppSpacing.lg),

          // ── Support ──────────────────────────────────────────────
          FadeInItem(
            index: 6,
            child: _SectionLabel(Ar.helpSupport),
          ),
          FadeInItem(
            index: 7,
            child: _SectionCard(children: [
              _NavRow(
                icon: Icons.help_outline_rounded,
                label: Ar.settingsFaq,
                onTap: () {},
              ),
              _Divider(),
              _NavRow(
                icon: Icons.chat_outlined,
                label: Ar.settingsWhatsapp,
                onTap: () {},
              ),
              _Divider(),
              _NavRow(
                icon: Icons.description_outlined,
                label: Ar.termsPrivacy,
                onTap: () {},
              ),
            ]),
          ),
          SizedBox(height: AppSpacing.lg),

          // ── Danger zone ──────────────────────────────────────────
          FadeInItem(
            index: 8,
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
              _Divider(),
              _NavRow(
                icon: Icons.delete_forever_outlined,
                label: Ar.settingsDeleteAccount,
                sub: Ar.settingsDeleteAccountSub,
                iconColor: AppColors.red,
                labelColor: AppColors.red,
                showChevron: false,
                onTap: () => _showDeleteConfirm(context, ref),
              ),
            ]),
          ),
          SizedBox(height: AppSpacing.xl),

          // Version footer
          FadeInItem(
            index: 9,
            child: Center(
              child: Text(Ar.appVersion, style: AppTypography.metaSm),
            ),
          ),
          SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
            borderRadius: AppRadius.allCardLg),
        title: Text(Ar.appName,
            style: AppTypography.h1, textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.brand,
                borderRadius: AppRadius.allCardLg,
              ),
              alignment: Alignment.center,
              child: Text('🏪',
                  style: const TextStyle(fontSize: 36)),
            ),
            SizedBox(height: AppSpacing.md),
            Text(Ar.appVersion,
                style: AppTypography.bodySm
                    .copyWith(color: AppColors.ink3),
                textAlign: TextAlign.center),
            SizedBox(height: AppSpacing.xs),
            Text(Ar.appTagline,
                style: AppTypography.bodySm
                    .copyWith(color: AppColors.ink3),
                textAlign: TextAlign.center),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(Ar.close,
                style: AppTypography.btnSm
                    .copyWith(color: AppColors.brand)),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirm(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
            borderRadius: AppRadius.allCardLg),
        title: Text(Ar.settingsDeleteConfirmTitle,
            style: AppTypography.h1),
        content: Text(Ar.settingsDeleteConfirmBody,
            style:
                AppTypography.body.copyWith(color: AppColors.ink3)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(Ar.cancel,
                style: AppTypography.btnSm
                    .copyWith(color: AppColors.ink3)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) {
                Navigator.of(context)
                    .pushReplacementNamed('/login');
              }
            },
            child: Text(Ar.settingsDeleteConfirm,
                style: AppTypography.btnSm
                    .copyWith(color: AppColors.red)),
          ),
        ],
      ),
    );
  }
}

// ── Shared widgets ────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          right: AppSpacing.xs,
          bottom: AppSpacing.sm),
      child: Text(text,
          style: AppTypography.meta
              .copyWith(color: AppColors.ink3)),
    );
  }
}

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
  Widget build(BuildContext context) =>
      Divider(height: 0, indent: 52, color: AppColors.line);
}

class _NavRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? sub;
  final Color? iconColor;
  final Color? labelColor;
  final bool showChevron;
  final VoidCallback? onTap;

  const _NavRow({
    required this.icon,
    required this.label,
    this.sub,
    this.iconColor,
    this.labelColor,
    this.showChevron = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.md12,
            vertical: AppSpacing.md),
        child: Row(
          children: [
            Icon(icon,
                size: 22,
                color: iconColor ?? AppColors.ink2),
            SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: AppTypography.bodyMd.copyWith(
                          color: labelColor ?? AppColors.ink)),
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

class _ToggleRow extends ConsumerWidget {
  final IconData icon;
  final String label;
  final String? sub;
  final StateNotifierProvider<_BoolNotifier, bool> provider;

  const _ToggleRow({
    required this.icon,
    required this.label,
    this.sub,
    required this.provider,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(provider);

    return Padding(
      padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.md12,
          vertical: AppSpacing.md),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppColors.ink2),
          SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTypography.bodyMd),
                if (sub != null && sub!.isNotEmpty)
                  Text(sub!,
                      style: AppTypography.bodySm
                          .copyWith(color: AppColors.ink3)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: (_) {
              HapticFeedback.selectionClick();
              ref.read(provider.notifier).toggle();
            },
            activeThumbColor: AppColors.brand,
            trackColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return AppColors.brandSoft;
              }
              return AppColors.line;
            }),
          ),
        ],
      ),
    );
  }
}
