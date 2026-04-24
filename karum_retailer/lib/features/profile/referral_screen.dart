import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/services/api_service.dart';

final _referralProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final res = await ApiService.get('/retailers/me/referral');
  return res['data'] as Map<String, dynamic>? ?? {};
});

class ReferralScreen extends ConsumerWidget {
  const ReferralScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final referralAsync = ref.watch(_referralProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text('ادعُ أصحابك', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Color(0xFFB87333)),
      ),
      body: referralAsync.when(
        data: (data) {
          final code = data['referralCode'] ?? '------';
          final totalReferred = data['totalReferred'] ?? 0;
          final totalEarned = (data['totalEarnedIQD'] as num?)?.toDouble() ?? 0;
          final pendingRewards = data['pendingRewards'] ?? 0;
          final shareLink = 'https://karum.iq/invite?code=$code';

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ── Code card ─────────────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFB87333), Color(0xFF7A4A1E)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    const Text('كود الإحالة الخاص بك',
                        style: TextStyle(color: Colors.white70, fontSize: 14)),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: code));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تم نسخ الكود'), duration: Duration(seconds: 1)));
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white30),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.copy, color: Colors.white54, size: 18),
                            const SizedBox(width: 10),
                            Text(
                              code,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 6,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Share buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _shareBtn(
                          icon: Icons.chat,
                          label: 'واتساب',
                          color: const Color(0xFF25D366),
                          onTap: () async {
                            final text = Uri.encodeComponent('انضم لكارم واطلب بالجملة! استخدم كودي $code\n$shareLink');
                            final uri = Uri.parse('https://wa.me/?text=$text');
                            if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
                          },
                        ),
                        const SizedBox(width: 12),
                        _shareBtn(
                          icon: Icons.link,
                          label: 'نسخ الرابط',
                          color: Colors.white,
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: shareLink));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('تم نسخ الرابط'), duration: Duration(seconds: 1)));
                          },
                        ),
                        const SizedBox(width: 12),
                        _shareBtn(
                          icon: Icons.tag,
                          label: 'نسخ الكود',
                          color: Colors.white,
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: code));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('تم نسخ الكود'), duration: Duration(seconds: 1)));
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ── Stats card ────────────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)],
                ),
                child: Row(
                  children: [
                    _statItem('$totalReferred', 'سجّل بكودك'),
                    _divider,
                    _statItem('${totalEarned.toStringAsFixed(0)} د.ع', 'ربحتها'),
                    _divider,
                    _statItem('$pendingRewards', 'مكافآت قيد الانتظار'),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── How it works ──────────────────────────────────────────────
              const Text('كيف تعمل؟', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 14),
              _howStep('1', 'شارك كودك مع صاحبك', Icons.share_outlined),
              _howStep('2', 'يسجل ويسوي 3 طلبات', Icons.shopping_bag_outlined),
              _howStep('3', 'تاخذ 10,000 د.ع ويتاخذ 5,000 د.ع', Icons.card_giftcard_outlined),

              const SizedBox(height: 32),
            ],
          );
        },
        loading: () => _ReferralSkeleton(),
        error: (e, _) => Center(
          child: ElevatedButton(
            onPressed: () => ref.invalidate(_referralProvider),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFB87333)),
            child: const Text('إعادة المحاولة', style: TextStyle(color: Colors.white)),
          ),
        ),
      ),
    );
  }

  Widget _shareBtn({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    final isWhatsApp = color == const Color(0xFF25D366);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isWhatsApp ? const Color(0xFF25D366) : Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
          border: isWhatsApp ? null : Border.all(color: Colors.white30),
        ),
        child: Column(
          children: [
            Icon(icon, color: isWhatsApp ? Colors.white : Colors.white, size: 20),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _statItem(String value, String label) => Expanded(
    child: Column(
      children: [
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFFB87333))),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11), textAlign: TextAlign.center),
      ],
    ),
  );

  Widget get _divider => Container(width: 1, height: 40, color: Colors.grey[200]);

  Widget _howStep(String number, String text, IconData icon) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6)],
    ),
    child: Row(
      children: [
        Icon(icon, color: const Color(0xFFB87333), size: 22),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600), textAlign: TextAlign.right)),
        const SizedBox(width: 10),
        Container(
          width: 28, height: 28,
          decoration: const BoxDecoration(color: Color(0xFFB87333), shape: BoxShape.circle),
          child: Center(
            child: Text(number, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
          ),
        ),
      ],
    ),
  );
}

class _ReferralSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(height: 220, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20))),
            const SizedBox(height: 16),
            Container(height: 90, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16))),
          ],
        ),
      ),
    );
  }
}
