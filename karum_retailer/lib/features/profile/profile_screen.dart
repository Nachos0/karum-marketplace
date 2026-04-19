import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../auth/auth_service.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('حسابي', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false, 
      ),
      body: Column(
        children: [
          // User Info
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: const Color(0xFFFDE8D7),
                  backgroundImage: user?.photoUrl != null && user!.photoUrl.isNotEmpty 
                      ? NetworkImage(user.photoUrl) 
                      : null,
                  child: user?.photoUrl == null || user!.photoUrl.isEmpty 
                      ? const Icon(Icons.person, size: 40, color: Color(0xFFB87333)) 
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user?.fullName != null && user!.fullName.isNotEmpty ? user.fullName : 'حساب زائر', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(user?.email ?? 'الرجاء تسجيل الدخول', style: const TextStyle(color: Colors.grey, fontSize: 16)),
                      if (user != null)
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: const Color(0xFFB87333).withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                          child: Text(user.role == 'Merchant' ? 'حساب مورد / شركة' : 'تاجر تجزئة', style: const TextStyle(color: Color(0xFFB87333), fontSize: 12, fontWeight: FontWeight.bold)),
                        )
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          
          // Menu List
          Expanded(
            child: ListView(
              children: [
                _buildListTile(Icons.settings_outlined, 'الاعدادات', onTap: () {}),
                _buildListTile(Icons.info_outline, 'حول التطبيق', onTap: () {
                   showDialog(
                     context: context, 
                     builder: (c) => AlertDialog(
                       title: const Text('عن التطبيق'),
                       content: const Text('تطبيق كاروم - سوق الجملة العراقي\\nالإصدار v1.0.0\\nجميع الحقوق محفوظة.' ),
                       actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('حسنا'))],
                     )
                   );
                }),
                _buildListTile(Icons.support_agent_outlined, 'الاتصال بالدعم', onTap: () async {
                  final uri = Uri.parse('https://wa.me/9647800000000');
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                }),
                const Divider(),
                _buildListTile(Icons.logout, 'تسجيل الخروج', iconColor: Colors.red, textColor: Colors.red, onTap: () async {
                   await ref.read(authProvider.notifier).logout();
                   if (context.mounted) {
                     context.go('/login');
                   }
                }),
              ],
            ),
          ),
          
          // Footer
          const Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'رقم التحديث: v1.0.0',
              style: TextStyle(color: Colors.grey, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListTile(IconData icon, String title, {required VoidCallback onTap, Color? iconColor, Color? textColor}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F6F8),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: iconColor ?? const Color(0xFFB87333)),
      ),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor)),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
      onTap: onTap,
    );
  }
}
