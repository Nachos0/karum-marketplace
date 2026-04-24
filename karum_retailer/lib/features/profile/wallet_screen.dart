import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/services/api_service.dart';

final _walletProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final res = await ApiService.get('/retailers/me/wallet');
  return res['data'] as Map<String, dynamic>? ?? {};
});

class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletAsync = ref.watch(_walletProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text('رصيد كارم', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Color(0xFFB87333)),
      ),
      body: walletAsync.when(
        data: (wallet) {
          final balance = (wallet['balanceIQD'] as num?)?.toDouble() ?? 0;
          final transactions = (wallet['transactions'] as List?) ?? [];

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ── Balance card ─────────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2196F3), Color(0xFF1565C0)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.account_balance_wallet, color: Colors.white70, size: 36),
                    const SizedBox(height: 12),
                    const Text('الرصيد المتاح', style: TextStyle(color: Colors.white70, fontSize: 14)),
                    const SizedBox(height: 8),
                    Text(
                      '${balance.toStringAsFixed(0)} د.ع',
                      style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── Info card ────────────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.blue.shade100),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue, size: 18),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'يمكنك استخدام رصيد كارم عند إتمام الطلب كخصم مباشر من إجمالي الفاتورة.',
                        style: TextStyle(color: Colors.blue, fontSize: 13),
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── Transactions ─────────────────────────────────────────────
              const Text('سجل المعاملات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),

              if (transactions.isEmpty)
                _emptyState('لا توجد معاملات بعد', Icons.receipt_long_outlined)
              else
                ...transactions.map((t) => _TransactionRow(tx: t as Map<String, dynamic>)),
            ],
          );
        },
        loading: () => _WalletSkeleton(),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.wifi_off, size: 60, color: Colors.grey),
              const SizedBox(height: 16),
              const Text('تعذر التحميل', style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.invalidate(_walletProvider),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFB87333)),
                child: const Text('إعادة المحاولة', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState(String msg, IconData icon) => Padding(
    padding: const EdgeInsets.all(40),
    child: Center(
      child: Column(
        children: [
          Icon(icon, size: 60, color: Colors.grey[300]),
          const SizedBox(height: 12),
          Text(msg, style: const TextStyle(color: Colors.grey)),
        ],
      ),
    ),
  );
}

class _TransactionRow extends StatelessWidget {
  final Map<String, dynamic> tx;
  const _TransactionRow({required this.tx});

  @override
  Widget build(BuildContext context) {
    final isCredit = tx['type'] == 'Credit';
    final amount = (tx['amountIQD'] as num?)?.toDouble() ?? 0;
    final notes = tx['notes'] ?? '';
    final date = DateTime.tryParse(tx['createdAt'] ?? '');
    final dateStr = date != null ? '${date.day}/${date.month}/${date.year}' : '';
    final sourceType = tx['sourceType'] ?? '';

    IconData icon;
    Color color;
    switch (sourceType) {
      case 'Referral': icon = Icons.card_giftcard; color = Colors.orange; break;
      case 'Refund': icon = Icons.replay; color = Colors.green; break;
      default: icon = isCredit ? Icons.add_circle_outline : Icons.remove_circle_outline;
               color = isCredit ? Colors.green : Colors.red;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6)],
      ),
      child: Row(
        children: [
          Text(
            '${isCredit ? '+' : '-'}${amount.toStringAsFixed(0)} د.ع',
            style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 15),
          ),
          const Spacer(),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(notes.isNotEmpty ? notes : (isCredit ? 'إيداع' : 'خصم'),
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    overflow: TextOverflow.ellipsis),
                if (dateStr.isNotEmpty)
                  Text(dateStr, style: const TextStyle(color: Colors.grey, fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 18),
          ),
        ],
      ),
    );
  }
}

class _WalletSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(height: 160, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20))),
            const SizedBox(height: 16),
            ...List.generate(5, (_) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              height: 64,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
            )),
          ],
        ),
      ),
    );
  }
}
