import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../providers/api_providers.dart';
import '../providers/realtime_providers.dart';
import '../theme.dart';
import '../widgets/pressable.dart';

class SupportTicketChatScreen extends ConsumerStatefulWidget {
  final String ticketId;
  const SupportTicketChatScreen({super.key, required this.ticketId});

  @override
  ConsumerState<SupportTicketChatScreen> createState() => _SupportTicketChatScreenState();
}

class _SupportTicketChatScreenState extends ConsumerState<SupportTicketChatScreen> {
  final _c = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(ticketRealtimeAttachProvider(widget.ticketId));
    final msgs = ref.watch(supportTicketMessagesProvider(widget.ticketId));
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
              Text('دردشة التذكرة', style: AppTheme.cairo(fontSize: 15.5, fontWeight: FontWeight.w700)),
            ]),
          ),
          Expanded(
            child: msgs.when(
              loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.brand)),
              error: (_, __) => Center(child: Text('تعذر تحميل الدردشة', style: AppTheme.cairo(fontSize: 12))),
              data: (list) => ListView.builder(
                reverse: false,
                padding: const EdgeInsets.all(12),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final m = list[i];
                  final mine = !m.isFromSupportAgent;
                  return Align(
                    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: mine ? AppTheme.brandTint : AppTheme.surface,
                        border: Border.all(color: AppTheme.line),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(m.message, style: AppTheme.cairo(fontSize: 12)),
                    ),
                  );
                },
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            color: AppTheme.surface,
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _c,
                  decoration: const InputDecoration(hintText: 'اكتب رسالة...'),
                ),
              ),
              const SizedBox(width: 8),
              Pressable(
                onTap: _sending
                    ? null
                    : () async {
                        if (_c.text.trim().isEmpty) return;
                        setState(() => _sending = true);
                        await apiPost(ApiEndpoints.supportTicketMessages(widget.ticketId), body: {'message': _c.text.trim()});
                        _c.clear();
                        ref.invalidate(supportTicketMessagesProvider(widget.ticketId));
                        ref.invalidate(supportTicketsProvider);
                        if (mounted) setState(() => _sending = false);
                      },
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: AppTheme.brand, borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
