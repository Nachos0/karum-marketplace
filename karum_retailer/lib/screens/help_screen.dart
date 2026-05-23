import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../providers/api_providers.dart';
import '../theme.dart';
import '../widgets/pressable.dart';

class HelpScreen extends ConsumerWidget {
  final String? orderId;
  final String? orderNumber;
  const HelpScreen({super.key, this.orderId, this.orderNumber});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticketsAsync = ref.watch(supportTicketsProvider);
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(children: [
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(children: [
              Pressable(
                onTap: () => context.pop(),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.line), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.arrow_forward, size: 16, color: AppTheme.ink),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text('المساعدة والدعم', style: AppTheme.cairo(fontSize: 15.5, fontWeight: FontWeight.w700))),
              Pressable(
                onTap: () => _openNewTicket(context, ref),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(color: AppTheme.brand, borderRadius: BorderRadius.circular(10)),
                  child: Text('تذكرة جديدة', style: AppTheme.cairo(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
            ]),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                if (orderNumber != null && orderNumber!.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(color: AppTheme.brandTint, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
                    child: Text('سيتم ربط التذكرة بالطلب #$orderNumber تلقائياً', style: AppTheme.cairo(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.brand2)),
                  ),

                Row(children: [
                  Expanded(child: _QuickCard(icon: Icons.chat_rounded, label: 'دردشة مباشرة', sub: 'افتح تذكرة وابدأ المحادثة', onTap: () => _openNewTicket(context, ref))),
                  const SizedBox(width: 8),
                  Expanded(child: _QuickCard(icon: Icons.receipt_long, label: 'مشكلة طلب', sub: 'مشاكل التسليم/الأسعار', onTap: () => _openNewTicket(context, ref, presetCategory: 'OrderIssue', presetPriority: 'High'))),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: _QuickCard(icon: Icons.location_on_outlined, label: 'مشكلة عنوان', sub: 'الخرائط أو تغيير الموقع', onTap: () => _openNewTicket(context, ref, presetCategory: 'AddressIssue'))),
                  const SizedBox(width: 8),
                  Expanded(child: _QuickCard(icon: Icons.payments_outlined, label: 'مشكلة دفع', sub: 'رصيد أو فاتورة', onTap: () => _openNewTicket(context, ref, presetCategory: 'PaymentIssue', presetPriority: 'High'))),
                ]),
                const SizedBox(height: 14),

                Text('تذاكرك', style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                ticketsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: CircularProgressIndicator(color: AppTheme.brand)),
                  ),
                  error: (_, __) => Text('تعذر تحميل التذاكر', style: AppTheme.cairo(fontSize: 12)),
                  data: (tickets) => tickets.isEmpty
                      ? Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
                          child: Text('لا توجد تذاكر حتى الآن', style: AppTheme.cairo(fontSize: 11.5, color: AppTheme.ink3)),
                        )
                      : Column(
                          children: tickets.map((t) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Pressable(
                              onTap: () => context.push('/support-ticket/${t.id}'),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Row(children: [
                                    Expanded(child: Text(t.subject, style: AppTheme.cairo(fontSize: 12.5, fontWeight: FontWeight.w800))),
                                    Text(t.status, style: AppTheme.mono(fontSize: 10.5, color: AppTheme.brand)),
                                  ]),
                                  const SizedBox(height: 4),
                                  Text('${t.category} · ${t.priority}${t.orderNumber != null ? ' · #${t.orderNumber}' : ''}', style: AppTheme.cairo(fontSize: 10.5, color: AppTheme.ink3)),
                                  if ((t.lastMessage ?? '').isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(t.lastMessage!, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTheme.cairo(fontSize: 10.5, color: AppTheme.ink3)),
                                  ],
                                ]),
                              ),
                            ),
                          )).toList(),
                        ),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  void _openNewTicket(BuildContext context, WidgetRef ref, {String? presetCategory, String? presetPriority}) {
    final subject = TextEditingController();
    final msg = TextEditingController();
    String category = presetCategory ?? 'General';
    String priority = presetPriority ?? 'Normal';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: subject, decoration: const InputDecoration(labelText: 'عنوان التذكرة')),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _DropdownField(
                  label: 'الفئة',
                  value: category,
                  items: const ['General', 'OrderIssue', 'PaymentIssue', 'AddressIssue', 'Technical'],
                  onChanged: (v) => setLocal(() => category = v),
                )),
                const SizedBox(width: 8),
                Expanded(child: _DropdownField(
                  label: 'الأولوية',
                  value: priority,
                  items: const ['Low', 'Normal', 'High', 'Urgent'],
                  onChanged: (v) => setLocal(() => priority = v),
                )),
              ]),
              const SizedBox(height: 10),
              TextField(controller: msg, maxLines: 4, decoration: const InputDecoration(labelText: 'الرسالة')),
              const SizedBox(height: 14),
              Pressable(
                onTap: () async {
                  final s = subject.text.trim().isNotEmpty
                      ? subject.text.trim()
                      : (orderNumber != null && orderNumber!.isNotEmpty
                          ? 'مشكلة في الطلب #$orderNumber'
                          : 'طلب دعم');
                  final m = msg.text.trim();
                  if (m.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('اكتب وصف المشكلة', style: AppTheme.cairo(fontSize: 12, color: Colors.white))),
                    );
                    return;
                  }
                  try {
                    final res = await apiPost(ApiEndpoints.supportTickets, body: {
                      'subject': s,
                      'message': m,
                      'category': category,
                      'priority': priority,
                      'source': orderId != null ? 'InActionOrder' : 'HelpCenter',
                      if (orderId != null && orderId!.isNotEmpty) 'orderId': orderId,
                    });
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                    ref.invalidate(supportTicketsProvider);
                    final id = (res['data'] as Map<String, dynamic>?)?['id']?.toString();
                    if (id != null && id.isNotEmpty) context.push('/support-ticket/$id');
                  } on DioException catch (e) {
                    final data = e.response?.data;
                    final msgTxt = data is Map ? (data['message']?.toString() ?? 'فشل إنشاء التذكرة') : 'فشل إنشاء التذكرة';
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(msgTxt, style: AppTheme.cairo(fontSize: 12, color: Colors.white))),
                    );
                  }
                },
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(color: AppTheme.brand, borderRadius: BorderRadius.circular(23)),
                  child: Center(child: Text('إنشاء وفتح الدردشة', style: AppTheme.cairo(fontSize: 14, color: Colors.white, fontWeight: FontWeight.w800))),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _QuickCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  final VoidCallback onTap;
  const _QuickCard({required this.icon, required this.label, required this.sub, required this.onTap});

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 18, color: AppTheme.brand),
            const SizedBox(height: 7),
            Text(label, style: AppTheme.cairo(fontSize: 12, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(sub, style: AppTheme.cairo(fontSize: 10.5, color: AppTheme.ink3)),
          ]),
        ),
      );
}

class _DropdownField extends StatelessWidget {
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;
  const _DropdownField({required this.label, required this.value, required this.items, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isDense: true,
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, style: AppTheme.cairo(fontSize: 12)))).toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}
