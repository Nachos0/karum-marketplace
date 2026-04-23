import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/api_service.dart';

final _orderDetailProvider = FutureProvider.family<Map<String, dynamic>, String>((ref, orderId) async {
  final res = await ApiService.get('/orders/$orderId');
  return res['data'] as Map<String, dynamic>;
});

class OrderDetailScreen extends ConsumerStatefulWidget {
  final String orderId;
  final Map<String, dynamic>? initialData;

  const OrderDetailScreen({super.key, required this.orderId, this.initialData});

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  bool _itemsExpanded = false;

  @override
  Widget build(BuildContext context) {
    final orderAsync = ref.watch(_orderDetailProvider(widget.orderId));

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: Text('طلب #${widget.orderId.substring(0, 8)}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Color(0xFFB87333)),
      ),
      body: orderAsync.when(
        data: (order) => _buildBody(context, order),
        loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFFB87333))),
        error: (e, _) => _buildError(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context, Map<String, dynamic> order) {
    final status = order['status'] ?? '';
    final items = (order['items'] as List?) ?? [];
    final total = (order['finalTotalIQD'] as num?)?.toDouble() ?? 0;
    final merchantName = order['merchantName'] ?? '';
    final merchantLogoUrl = order['merchantLogoUrl'] ?? '';
    final orderDate = DateTime.tryParse(order['orderDate'] ?? '');
    final dateStr = orderDate != null
        ? '${orderDate.day}/${orderDate.month}/${orderDate.year}'
        : '—';
    final paymentMethod = order['paymentMethod'] ?? '';
    final notes = order['notes'] ?? '';
    final cancellationReason = order['cancellationReason'] ?? '';

    final canDispute = status == 'Delivered' &&
        orderDate != null &&
        DateTime.now().difference(orderDate).inHours <= 48;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ── Merchant header ────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration,
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: const Color(0xFFFDE8D7),
                backgroundImage: merchantLogoUrl.isNotEmpty ? NetworkImage(merchantLogoUrl) : null,
                child: merchantLogoUrl.isEmpty
                    ? const Icon(Icons.store, color: Color(0xFFB87333), size: 26)
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(merchantName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('$dateStr  •  رقم الطلب ${widget.orderId.substring(0, 8)}',
                        style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  ],
                ),
              ),
              _StatusBadge(status: status),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // ── Status timeline ────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(20),
          decoration: _cardDecoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('تتبع الطلب', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 20),
              _StatusTimeline(status: status, order: order),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // ── Items list (collapsible) ────────────────────────────────────────
        Container(
          decoration: _cardDecoration,
          child: Column(
            children: [
              InkWell(
                onTap: () => setState(() => _itemsExpanded = !_itemsExpanded),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(_itemsExpanded ? Icons.expand_less : Icons.expand_more, color: Colors.grey),
                      const SizedBox(width: 8),
                      Text('المنتجات (${items.length})',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    ],
                  ),
                ),
              ),
              if (_itemsExpanded)
                ...items.map((item) => _ItemRow(item: item as Map<String, dynamic>)).toList(),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // ── Total card ─────────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration,
          child: Column(
            children: [
              _summaryRow('طريقة الدفع', _paymentLabel(paymentMethod)),
              const SizedBox(height: 8),
              const Divider(),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${total.toStringAsFixed(0)} د.ع',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFFB87333))),
                  const Text('الإجمالي', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
            ],
          ),
        ),

        if (notes.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _cardDecoration,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ملاحظات', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text(notes, style: const TextStyle(color: Colors.grey)),
              ],
            ),
          ),
        ],

        if (status == 'Cancelled' && cancellationReason.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(children: [
                  Icon(Icons.cancel_outlined, color: Colors.red, size: 16),
                  SizedBox(width: 6),
                  Text('سبب الإلغاء', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                ]),
                const SizedBox(height: 6),
                Text(cancellationReason, style: const TextStyle(color: Colors.red)),
              ],
            ),
          ),
        ],

        if (canDispute) ...[
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: () => _showDisputeDialog(context),
              icon: const Icon(Icons.flag_outlined, color: Colors.red),
              label: const Text('فتح نزاع', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.red),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],

        const SizedBox(height: 32),
      ],
    );
  }

  void _showDisputeDialog(BuildContext context) {
    final descCtrl = TextEditingController();
    String selectedType = 'NotDelivered';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('فتح نزاع', textAlign: TextAlign.right),
        content: StatefulBuilder(
          builder: (_, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('نوع المشكلة', textAlign: TextAlign.right,
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              DropdownButton<String>(
                value: selectedType,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(value: 'NotDelivered', child: Text('لم يصل الطلب')),
                  DropdownMenuItem(value: 'WrongProduct', child: Text('منتج خاطئ')),
                  DropdownMenuItem(value: 'QualityIssue', child: Text('مشكلة في الجودة')),
                  DropdownMenuItem(value: 'PaymentDispute', child: Text('خلاف في الدفع')),
                ],
                onChanged: (v) => setState(() => selectedType = v!),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                textAlign: TextAlign.right,
                decoration: InputDecoration(
                  hintText: 'اشرح المشكلة بالتفصيل...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ApiService.post('/orders/${widget.orderId}/dispute', {
                  'type': selectedType,
                  'description': descCtrl.text,
                });
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم فتح النزاع بنجاح'), backgroundColor: Color(0xFFB87333)));
                ref.invalidate(_orderDetailProvider(widget.orderId));
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))));
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('إرسال', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(value, style: const TextStyle(color: Colors.grey)),
      Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    ],
  );

  Widget _buildError(BuildContext context) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.wifi_off, size: 60, color: Colors.grey),
        const SizedBox(height: 16),
        const Text('تعذر تحميل تفاصيل الطلب', style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: () => ref.invalidate(_orderDetailProvider(widget.orderId)),
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFB87333)),
          child: const Text('إعادة المحاولة', style: TextStyle(color: Colors.white)),
        ),
      ],
    ),
  );

  String _paymentLabel(String method) {
    switch (method) {
      case 'Credit': return 'الدفع الآجل';
      case 'Wallet': return 'رصيد كارم';
      default: return 'الدفع عند الاستلام';
    }
  }

  BoxDecoration get _cardDecoration => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
  );
}

// ── Status Timeline ──────────────────────────────────────────────────────────

class _StatusTimeline extends StatelessWidget {
  final String status;
  final Map<String, dynamic> order;

  const _StatusTimeline({required this.status, required this.order});

  static const _steps = [
    ('Pending', '⏳', 'تم استلام الطلب'),
    ('Accepted', '✅', 'قبل التاجر الطلب'),
    ('Preparing', '📦', 'جاري التحضير'),
    ('OutForDelivery', '🚗', 'في الطريق إليك'),
    ('Delivered', '✅', 'تم التسليم'),
  ];

  int get _currentStepIndex {
    if (status == 'Cancelled' || status == 'Disputed') return -1;
    for (int i = 0; i < _steps.length; i++) {
      if (_steps[i].$1 == status) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    if (status == 'Cancelled') {
      return Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(color: Colors.red.shade50, shape: BoxShape.circle),
            child: const Icon(Icons.cancel, color: Colors.red, size: 20),
          ),
          const SizedBox(width: 12),
          const Text('تم إلغاء الطلب', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
        ],
      );
    }

    final current = _currentStepIndex;

    return Column(
      children: List.generate(_steps.length, (i) {
        final isCompleted = i < current;
        final isCurrent = i == current;
        final isFuture = i > current;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Line + circle column
            Column(
              children: [
                _StepCircle(isCompleted: isCompleted, isCurrent: isCurrent),
                if (i < _steps.length - 1)
                  Container(
                    width: 2,
                    height: 40,
                    color: isCompleted ? const Color(0xFFB87333) : Colors.grey[300],
                  ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_steps[i].$2} ${_steps[i].$3}',
                      style: TextStyle(
                        fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                        color: isFuture ? Colors.grey : Colors.black87,
                        fontSize: 14,
                      ),
                    ),
                    if (isCurrent)
                      const Text('الحالة الحالية', style: TextStyle(color: Color(0xFFB87333), fontSize: 11)),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _StepCircle extends StatelessWidget {
  final bool isCompleted;
  final bool isCurrent;

  const _StepCircle({required this.isCompleted, required this.isCurrent});

  @override
  Widget build(BuildContext context) {
    if (isCompleted) {
      return Container(
        width: 28, height: 28,
        decoration: const BoxDecoration(color: Color(0xFFB87333), shape: BoxShape.circle),
        child: const Icon(Icons.check, color: Colors.white, size: 16),
      );
    }
    if (isCurrent) {
      return Container(
        width: 28, height: 28,
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFB87333), width: 3),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Container(
            width: 10, height: 10,
            decoration: const BoxDecoration(color: Color(0xFFB87333), shape: BoxShape.circle),
          ),
        ),
      );
    }
    return Container(
      width: 28, height: 28,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!, width: 2),
        shape: BoxShape.circle,
      ),
    );
  }
}

// ── Status Badge ─────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = _info();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }

  (String, Color) _info() => switch (status) {
    'Pending' => ('قيد الانتظار', Colors.orange),
    'Accepted' => ('مقبول', Colors.blue),
    'Preparing' => ('جاري التحضير', Colors.purple),
    'OutForDelivery' => ('في الطريق', Colors.teal),
    'Delivered' => ('مكتمل', Colors.green),
    'Cancelled' => ('ملغي', Colors.red),
    'Disputed' => ('نزاع', Colors.deepOrange),
    _ => (status, Colors.grey),
  };
}

// ── Item Row ─────────────────────────────────────────────────────────────────

class _ItemRow extends StatelessWidget {
  final Map<String, dynamic> item;
  const _ItemRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final name = item['productName'] ?? '';
    final qty = item['quantity'] ?? 0;
    final unit = item['unit'] ?? 'حبة';
    final price = (item['subtotalIQD'] as num?)?.toDouble() ?? 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFF0F0F0))),
      ),
      child: Row(
        children: [
          Text('${price.toStringAsFixed(0)} د.ع',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFB87333))),
          const Spacer(),
          Text('$qty $unit × ', style: const TextStyle(color: Colors.grey)),
          Flexible(
            child: Text(name,
                textAlign: TextAlign.right,
                style: const TextStyle(fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}
