import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../auth/auth_service.dart';
import 'notifications_screen.dart';
import 'wallet_screen.dart';
import 'credit_screen.dart';
import 'favorites_screen.dart';
import 'saved_lists_screen.dart';
import 'referral_screen.dart';
import '../../core/services/api_service.dart';

final _profileStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  try {
    final res = await ApiService.get('/retailers/me/credit');
    return res['data'] as Map<String, dynamic>? ?? {};
  } catch (_) {
    return {};
  }
});

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final statsAsync = ref.watch(_profileStatsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text('حسابي', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Color(0xFFB87333)),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── User card ────────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFB87333), Color(0xFF7A4A1E)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  backgroundImage: (user?.photoUrl.isNotEmpty ?? false)
                      ? NetworkImage(user!.photoUrl)
                      : null,
                  child: (user?.photoUrl.isEmpty ?? true)
                      ? const Icon(Icons.person, size: 36, color: Colors.white)
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.fullName.isNotEmpty == true ? user!.fullName : 'حساب زائر',
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.phoneNumber.isNotEmpty == true ? user!.phoneNumber : '',
                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.amber,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text('⭐ تاجر موثوق',
                            style: TextStyle(color: Colors.brown, fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Quick stats row ───────────────────────────────────────────────
          statsAsync.when(
            data: (stats) {
              final credit = (stats['availableCreditIQD'] as num?)?.toDouble() ?? 0;
              return Row(
                children: [
                  _statCard('الائتمان المتاح', '${credit.toStringAsFixed(0)} د.ع', Icons.credit_card_outlined),
                  const SizedBox(width: 12),
                  _statCard('حالة الحساب', 'نشط', Icons.verified_outlined),
                ],
              );
            },
            loading: () => const SizedBox(height: 70),
            error: (_, __) => const SizedBox.shrink(),
          ),

          const SizedBox(height: 20),

          // ── Action grid (2 columns) ───────────────────────────────────────
          const Text('الخدمات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.3,
            children: [
              _ActionCard(
                icon: Icons.account_balance_wallet_outlined,
                label: 'رصيد كارم',
                color: const Color(0xFF2196F3),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WalletScreen())),
              ),
              _ActionCard(
                icon: Icons.schedule_outlined,
                label: 'الآجل',
                color: const Color(0xFF9C27B0),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CreditScreen())),
              ),
              _ActionCard(
                icon: Icons.favorite_outline,
                label: 'المفضلة',
                color: const Color(0xFFE91E63),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FavoritesScreen())),
              ),
              _ActionCard(
                icon: Icons.list_alt_outlined,
                label: 'قوائمي',
                color: const Color(0xFF4CAF50),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SavedListsScreen())),
              ),
              _ActionCard(
                icon: Icons.card_giftcard_outlined,
                label: 'ادعُ أصحابك',
                color: const Color(0xFFFF9800),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ReferralScreen())),
              ),
              _ActionCard(
                icon: Icons.support_agent_outlined,
                label: 'تواصل معنا',
                color: const Color(0xFF009688),
                onTap: () async {
                  final uri = Uri.parse('https://wa.me/9647800000000');
                  if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
                },
              ),
            ],
          ),

          const SizedBox(height: 20),

          // ── Settings / Logout ─────────────────────────────────────────────
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
            ),
            child: Column(
              children: [
                _SettingsRow(
                  icon: Icons.info_outline,
                  label: 'حول التطبيق',
                  onTap: () => showDialog(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('عن كارم', textAlign: TextAlign.right),
                      content: const Text('منصة الجملة العراقية\nالإصدار v1.0.0', textAlign: TextAlign.right),
                      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('حسناً'))],
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 56),
                _SettingsRow(
                  icon: Icons.logout,
                  label: 'تسجيل الخروج',
                  color: Colors.red,
                  onTap: () async {
                    await ref.read(authProvider.notifier).logout();
                    if (context.mounted) context.go('/login');
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),
          const Text('v1.0.0', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: const Color(0xFFB87333), size: 20),
            const SizedBox(height: 6),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 50, height: 50,
              decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 10),
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  const _SettingsRow({required this.icon, required this.label, this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = color ?? Colors.black87;
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 36, height: 36,
        decoration: BoxDecoration(color: c.withOpacity(0.1), shape: BoxShape.circle),
        child: Icon(icon, color: c, size: 18),
      ),
      title: Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: c)),
      trailing: Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey[400]),
    );
  }
}
