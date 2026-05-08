import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/karum_widgets.dart';
import '../../constants/app_strings.dart';
import 'points_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final s = (String k) => AppStrings.t(lang, k);
    final profileAsync = ref.watch(retailerProfileProvider);
    final creditAsync = ref.watch(_creditProvider);
    final pointsAsync = ref.watch(pointsProvider);

    return profileAsync.when(
      loading: () => Scaffold(
        backgroundColor: AppColors.bg,
        body: const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      ),
      error: (_, __) => Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: AppColors.error, size: 40),
              const SizedBox(height: 12),
              Text(s('error_loading'), style: const TextStyle(color: AppColors.textSec)),
              TextButton(onPressed: () => ref.invalidate(retailerProfileProvider), child: const Text('Retry')),
            ],
          ),
        ),
      ),
      data: (profile) {
        final name = profile['fullName'] as String? ?? s('retailer');
        final phone = profile['phoneNumber'] as String? ?? '';
        final shopName = profile['shopName'] as String? ?? '';
        final reputationScore = profile['reputationScore'] ?? 60;
        final totalOrders = profile['totalOrdersCompleted'] ?? 0;
        final zone = profile['neighborhoodZoneName'] as String? ?? '';

        return Scaffold(
          backgroundColor: AppColors.bg,
          body: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildHeader(name, phone, shopName, zone, s),
              SliverToBoxAdapter(child: _buildReputationCard(reputationScore, totalOrders, s)),
              creditAsync.when(
                data: (credit) => SliverToBoxAdapter(child: _buildCreditCard(credit, s)),
                loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
                error: (_, __) => const SliverToBoxAdapter(child: SizedBox.shrink()),
              ),
              pointsAsync.when(
                data: (pts) => SliverToBoxAdapter(child: _buildPointsCard(context, pts, s)),
                loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
                error: (_, __) => const SliverToBoxAdapter(child: SizedBox.shrink()),
              ),
              SliverToBoxAdapter(child: _buildSettings(context, lang, ref, s)),
              const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(String name, String phone, String shopName, String zone, String Function(String) s) {
    return SliverAppBar(
      backgroundColor: AppColors.bg,
      elevation: 0,
      floating: true,
      expandedHeight: 180,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primary, AppColors.primaryLight],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned(right: -20, top: -20,
                child: Container(width: 120, height: 120,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.08)))),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: Center(
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : 'R',
                            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                            if (shopName.isNotEmpty)
                              Text(shopName, style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.9), fontWeight: FontWeight.w600)),
                            if (phone.isNotEmpty)
                              Text(phone, style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.8))),
                            if (zone.isNotEmpty)
                              Text(zone, style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.75))),
                            Container(
                              margin: const EdgeInsets.only(top: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text('بقال', style: TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReputationCard(int reputationScore, int totalOrders, String Function(String) s) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  Text('$reputationScore', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.primary)),
                  Text(s('reputation_score'), style: const TextStyle(fontSize: 11, color: AppColors.textSec)),
                ],
              ),
            ),
            Container(width: 1, height: 40, color: AppColors.border),
            Expanded(
              child: Column(
                children: [
                  Text('$totalOrders', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.text)),
                  Text(s('orders'), style: const TextStyle(fontSize: 11, color: AppColors.textSec)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreditCard(Map<String, dynamic> credit, String Function(String) s) {
    final limit = (credit['creditLimitIQD'] ?? 0).toDouble();
    final used = (credit['usedCreditIQD'] ?? 0).toDouble();
    final available = limit - used;
    final progress = limit > 0 ? (used / limit).clamp(0.0, 1.0) : 0.0;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(s('credit_line'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.successPale,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(s('active'), style: const TextStyle(fontSize: 11, color: AppColors.success, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s('available'), style: const TextStyle(fontSize: 12, color: AppColors.textSec)),
                  Text(fmtIQD(available), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.primary)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(s('limit'), style: const TextStyle(fontSize: 12, color: AppColors.textSec)),
                  Text(fmtIQD(limit), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: AppColors.border,
              valueColor: AlwaysStoppedAnimation<Color>(
                progress > 0.8 ? AppColors.error : AppColors.primary,
              ),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${(progress * 100).toStringAsFixed(0)}% used',
            style: const TextStyle(fontSize: 11, color: AppColors.textTer),
          ),
        ],
      ),
    );
  }

  Widget _buildPointsCard(BuildContext context, Map<String, dynamic> pts, String Function(String) s) {
    final balance = (pts['balance'] ?? 0) as int;
    final pointsToNext = (pts['pointsToNext'] ?? 0) as int;
    final progress = ((pts['progressPercentage'] ?? 0) as num).toDouble() / 100;

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PointsScreen())),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.primary, AppColors.primaryDark],
            begin: Alignment.centerRight,
            end: Alignment.centerLeft,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.25),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.stars_rounded, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s('your_points'),
                    style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.85), fontWeight: FontWeight.w500),
                  ),
                  Text(
                    '$balance نقطة',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      backgroundColor: Colors.white.withOpacity(0.25),
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                      minHeight: 5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$pointsToNext نقطة للمكافأة',
                    style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.8)),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildSettings(BuildContext context, String lang, WidgetRef ref, String Function(String) s) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s('settings'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text)),
          const SizedBox(height: 12),
          _SettingsCard(children: [
            _SettingsRow(
              icon: Icons.language,
              label: s('language'),
              trailing: _LangToggle(currentLang: lang),
            ),
            _SettingsRow(icon: Icons.notifications_outlined, label: s('notifications'), trailing: const _Arrow()),
            _SettingsRow(icon: Icons.help_outline, label: s('help'), trailing: const _Arrow()),
            _SettingsRow(icon: Icons.info_outline, label: s('about'), trailing: const _Arrow()),
          ]),
          const SizedBox(height: 12),
          _SettingsCard(children: [
            _SettingsRow(
              icon: Icons.logout,
              label: s('logout'),
              iconColor: AppColors.error,
              labelColor: AppColors.error,
              onTap: () => _confirmLogout(context, ref, s),
            ),
          ]),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context, WidgetRef ref, String Function(String) s) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(s('logout')),
        content: const Text('هل تريد تسجيل الخروج؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(s('cancel'))),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ref.read(authProvider.notifier).logout();
            },
            child: Text(s('logout'), style: const TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}

// Private provider for credit data used within profile screen
final _creditProvider = FutureProvider<Map<String, dynamic>>((ref) => ApiService.getCredit());

class _StatBox extends StatelessWidget {
  final String value;
  final String label;
  const _StatBox({required this.value, required this.label});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.text), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSec), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: List.generate(children.length, (i) => Column(
          children: [
            children[i],
            if (i < children.length - 1) const Divider(height: 1, indent: 52, color: AppColors.border),
          ],
        )),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget? trailing;
  final Color? iconColor;
  final Color? labelColor;
  final VoidCallback? onTap;
  const _SettingsRow({required this.icon, required this.label, this.trailing, this.iconColor, this.labelColor, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: iconColor ?? AppColors.primary, size: 20),
            const SizedBox(width: 14),
            Expanded(child: Text(label, style: TextStyle(fontSize: 14, color: labelColor ?? AppColors.text, fontWeight: FontWeight.w500))),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow();
  @override
  Widget build(BuildContext context) =>
      const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.textTer);
}

class _LangToggle extends ConsumerWidget {
  final String currentLang;
  const _LangToggle({required this.currentLang});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () => ref.read(languageProvider.notifier).setLang(currentLang == 'ar' ? 'en' : 'ar'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.primaryPale,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary.withOpacity(0.3)),
        ),
        child: Text(
          currentLang == 'ar' ? '🇮🇶 عربي' : '🇬🇧 English',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary),
        ),
      ),
    );
  }
}

