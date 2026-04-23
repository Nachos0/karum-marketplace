import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/api_service.dart';

final notificationsProvider = FutureProvider<List<dynamic>>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  final userId = prefs.getString('user_id') ?? '';
  if (userId.isEmpty) return [];

  final response = await http.get(Uri.parse('${ApiService.baseUrl}/user/$userId/notifications'));
  if (response.statusCode == 200) {
    final decode = jsonDecode(response.body);
    return decode['notifications'] ?? [];
  }
  throw Exception('Failed to load notifications');
});

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text('الإشعارات', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Cairo')),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: notificationsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFFB87333))),
        error: (err, stack) => Center(child: Text('حدث خطأ: $err', style: const TextStyle(fontFamily: 'Cairo'))),
        data: (notifications) {
          if (notifications.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.notifications_off, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('لا توجد إشعارات', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.grey, fontFamily: 'Cairo')),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final n = notifications[index];
              final isRead = n['isRead'] ?? false;
              
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: isRead ? Colors.white : const Color(0xFFFFF6F0),
                  borderRadius: BorderRadius.circular(12),
                  border: isRead ? Border.all(color: Colors.grey.shade200) : Border.all(color: const Color(0xFFB87333).withOpacity(0.3)),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFF4F6F8),
                    child: Icon(Icons.notifications, color: Color(0xFFB87333)),
                  ),
                  title: Text(n['title'] ?? '', style: TextStyle(fontWeight: isRead ? FontWeight.normal : FontWeight.bold, fontFamily: 'Cairo')),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(n['message'] ?? '', style: const TextStyle(fontFamily: 'Cairo')),
                  ),
                  trailing: Text(
                    _formatTime(n['createdAt']),
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _formatTime(String? isoString) {
    if (isoString == null) return '';
    final dt = DateTime.parse(isoString);
    return '${dt.day}/${dt.month} ${dt.hour}:${dt.minute}';
  }
}
