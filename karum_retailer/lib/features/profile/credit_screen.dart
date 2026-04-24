import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/services/api_service.dart';

final _creditProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final res = await ApiService.get('/retailers/me/credit');
  return res['data'] as Map<String, dynamic>? ?? {};
});

class CreditScreen extends ConsumerWidget {
  const CreditScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final creditAsync = ref.watch(_creditProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text('الدفع الآجل', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Color(0xFFB87333)),
      ),
      body: creditAsync.when(
        data: (credit) {
          final available = (credit['availableCreditIQD'] as num?)?.toDouble() ?? 0;
          final limit = (credit['creditLimitIQD'] as num?)?.toDouble() ?? 0;
          final used = (credit['usedCreditIQD'] as num?)?.toDouble() ?? 0;
          final score = (credit['creditScore'] as num?)?.toDouble() ?? 50;
          final repayments = (credit['upcomingRepayments'] as List?) ?? [];
          final transactions = (credit['transactions'] as List?) ?? [];

          final usedRatio = limit > 0 ? (used / limit).clamp(0.0, 1.0) : 0.0;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ── Credit ring card ─────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12)],
                ),
                child: Column(
                  children: [
                    // Progress ring simulation
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 130, height: 130,
                          child: CircularProgressIndicator(
                            value: usedRatio,
                            strokeWidth: 12,
                            backgroundColor: Colors.grey[200],
                            valueColor: const AlwaysStoppedAnimation(Color(0xFFB87333)),
                          ),
                        ),
                        Column(
                          children: [
                            Text(
                              '${available.toStringAsFixed(0)}',
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                            ),
                            const Text('د.ع متاح', style: TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'من أصل ${limit.toStringAsFixed(0)} د.ع',
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    // Credit score badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: _scoreColor(score).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'درجة الائتمان: ${score.toInt()}',
                        style: TextStyle(color: _scoreColor(score), fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ── Upcoming repayments ──────────────────────────────────────
              if (repayments.isNotEmpty) ...[
                const Text('الأقساط القادمة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                ...repayments.map((r) => _RepaymentRow(repayment: r as Map<String, dynamic>, ref: ref)),
                const SizedBox(height: 20),
              ],

              // ── Credit history ───────────────────────────────────────────
              const Text('سجل الائتمان', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),
              if (transactions.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text('لا توجد معاملات', style: TextStyle(color: Colors.grey))),
                )
              else
                ...transactions.map((t) => _CreditTxRow(tx: t as Map<String, dynamic>)),
            ],
          );
        },
        loading: () => _CreditSkeleton(),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.wifi_off, size: 60, color: Colors.grey),
              const SizedBox(height: 16),
              const Text('تعذر التحميل', style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.invalidate(_creditProvider),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFB87333)),
                child: const Text('إعادة المحاولة', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _scoreColor(double score) {
    if (score >= 70) return Colors.green;
    if (score >= 40) return Colors.orange;
    return Colors.red;
  }
}

class _RepaymentRow extends StatelessWidget {
  final Map<String, dynamic> repayment;
  final WidgetRef ref;
  const _RepaymentRow({required this.repayment, required this.ref});

  @override
  Widget build(BuildContext context) {
    final amount = (repayment['amountIQD'] as num?)?.toDouble() ?? 0;
    final dueDate = DateTime.tryParse(repayment['dueDate'] ?? '');
    final status = repayment['status'] ?? 'Pending';
    final now = DateTime.now();
    final isOverdue = dueDate != null && dueDate.isBefore(now) && status != 'Paid';
    final isDueSoon = dueDate != null && !isOverdue &&
        dueDate.difference(now).inDays <= 3 && status != 'Paid';
    final isPaid = status == 'Paid';

    Color accent = isPaid ? Colors.green : (isOverdue ? Colors.red : (isDueSoon ? Colors.amber : Colors.grey[700]!));
    final dateStr = dueDate != null ? '${dueDate.day}/${dueDate.month}/${dueDate.year}' : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withOpacity(0.3)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6)],
      ),
      child: Row(
        children: [
          if (!isPaid)
            SizedBox(
              height: 34,
              child: ElevatedButton(
                onPressed: () => _repay(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB87333),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('سدد الآن', style: TextStyle(fontSize: 12)),
              ),
            ),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${amount.toStringAsFixed(0)} د.ع',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              Text(dateStr, style: TextStyle(color: accent, fontSize: 12, fontWeight: FontWeight.w600)),
              if (isOverdue)
                const Text('متأخر!', style: TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.bold)),
              if (isDueSoon)
                const Text('يستحق قريباً', style: TextStyle(color: Colors.amber, fontSize: 11)),
              if (isPaid)
                const Text('مسدد ✓', style: TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(width: 12),
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(color: accent.withOpacity(0.12), shape: BoxShape.circle),
            child: Icon(
              isPaid ? Icons.check_circle : (isOverdue ? Icons.warning : Icons.schedule),
              color: accent, size: 18,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _repay(BuildContext context) async {
    final id = repayment['id'];
    if (id == null) return;
    try {
      await ApiService.post('/retailers/me/credit/repay', {'repaymentScheduleId': id});
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تسديد القسط بنجاح'), backgroundColor: Colors.green));
      ref.invalidate(_creditProvider);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))));
    }
  }
}

class _CreditTxRow extends StatelessWidget {
  final Map<String, dynamic> tx;
  const _CreditTxRow({required this.tx});

  @override
  Widget build(BuildContext context) {
    final type = tx['type'] ?? '';
    final amount = (tx['amountIQD'] as num?)?.toDouble() ?? 0;
    final notes = tx['notes'] ?? '';
    final date = DateTime.tryParse(tx['createdAt'] ?? '');
    final dateStr = date != null ? '${date.day}/${date.month}/${date.year}' : '';
    final isDebit = type == 'Debit';
    final color = isDebit ? Colors.red : Colors.green;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Text(
            '${isDebit ? '-' : '+'}${amount.toStringAsFixed(0)} د.ع',
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(notes.isNotEmpty ? notes : type, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis),
              Text(dateStr, style: const TextStyle(color: Colors.grey, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}

class _CreditSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(height: 200, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20))),
            const SizedBox(height: 16),
            ...List.generate(4, (_) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              height: 70,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
            )),
          ],
        ),
      ),
    );
  }
}
