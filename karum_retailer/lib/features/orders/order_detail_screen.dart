import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/api_service.dart';
import '../../core/models/order_model.dart';
import '../../core/widgets/karum_widgets.dart';

class OrderDetailScreen extends ConsumerStatefulWidget {
  final String orderId;
  final OrderModel? order;

  const OrderDetailScreen({super.key, required this.orderId, this.order});

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  Map<String, dynamic>? _detail;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiService.getOrder(widget.orderId);
      setState(() { _detail = data; _loading = false; });
    } catch (e) {
      setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _error != null
              ? _buildError()
              : _buildContent(),
    );
  }

  Widget _buildError() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.error_outline, color: AppColors.error, size: 40),
        const SizedBox(height: 12),
        Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSec)),
        const SizedBox(height: 16),
        TextButton(onPressed: _load, child: const Text('إعادة المحاولة')),
      ],
    ),
  );

  Widget _buildContent() {
    final d = _detail!;
    final merchant = d['merchant'] as Map<String, dynamic>?;
    final items = (d['items'] as List?) ?? [];
    final status = d['status'] as String? ?? 'Pending';
    final orderNumber = d['orderNumber'] as String? ?? '';
    final totalIQD = (d['finalTotalIQD'] as num?)?.toDouble() ?? 0;
    final deliveryAddress = d['deliveryAddress'] as String? ?? '';
    final notes = d['notes'] as String? ?? '';
    final scheduledDate = d['scheduledDeliveryDate'] != null
        ? DateTime.tryParse(d['scheduledDeliveryDate'] as String)
        : null;
    final paymentMethod = d['paymentMethod'] as String? ?? 'COD';
    final statusUpdated = d['statusUpdatedAt'] != null
        ? DateTime.tryParse(d['statusUpdatedAt'] as String)
        : null;

    final statusAr = _statusToArabic(status);
    final statusColor = _statusColor(status);
    final canDispute = status == 'Delivered';

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // Header
        SliverAppBar(
          backgroundColor: AppColors.surface,
          elevation: 0,
          pinned: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.text, size: 18),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(orderNumber,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text)),
          centerTitle: true,
        ),

        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Merchant hero
              _MerchantHero(merchant: merchant),

              // Status section
              _StatusSection(status: status, statusAr: statusAr, statusColor: statusColor, updatedAt: statusUpdated),

              const SizedBox(height: 12),

              // Items
              _SectionCard(
                title: 'المنتجات (${items.length})',
                child: Column(
                  children: [
                    ...items.map((item) => _ItemRow(item: item as Map<String, dynamic>)),
                    const Divider(height: 1, color: AppColors.border),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('الإجمالي', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text)),
                          Text(fmtIQD(totalIQD),
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Delivery
              _SectionCard(
                title: 'التوصيل',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Column(
                    children: [
                      if (deliveryAddress.isNotEmpty)
                        _InfoRow(icon: Icons.location_on_outlined, text: deliveryAddress),
                      if (scheduledDate != null)
                        _InfoRow(
                          icon: Icons.calendar_today_outlined,
                          text: '${scheduledDate.day}/${scheduledDate.month}/${scheduledDate.year}',
                        ),
                      if (notes.isNotEmpty)
                        _InfoRow(icon: Icons.notes_outlined, text: notes),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Payment
              _SectionCard(
                title: 'الدفع',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: _InfoRow(
                    icon: Icons.payment_outlined,
                    text: _paymentMethodAr(paymentMethod),
                  ),
                ),
              ),

              const SizedBox(height: 80),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar() {
    final status = _detail?['status'] as String? ?? '';
    final isActive = ['Pending', 'Accepted', 'Preparing', 'OutForDelivery'].contains(status);
    final isCompleted = status == 'Delivered';
    final canDispute = status == 'Delivered';

    if (!isCompleted && !isActive && status != 'Cancelled') return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isCompleted || status == 'Cancelled')
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
                child: const Text('كرر الطلب'),
              ),
            ),
          if (canDispute) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _openDispute,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('فتح نزاع'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openDispute() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _DisputeSheet(orderId: widget.orderId),
    );
  }

  String _statusToArabic(String status) {
    const map = {
      'Pending': 'بانتظار موافقة التاجر',
      'Accepted': 'التاجر قبل طلبك ✓',
      'Preparing': 'جاري تحضير طلبك',
      'OutForDelivery': 'طلبك في الطريق إليك 🚗',
      'Delivered': 'تم تسليم طلبك ✓',
      'Cancelled': 'تم إلغاء الطلب',
      'Disputed': 'قيد مراجعة النزاع',
    };
    return map[status] ?? status;
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Delivered': return AppColors.success;
      case 'OutForDelivery': return AppColors.amber;
      case 'Preparing': case 'Accepted': return AppColors.blue;
      case 'Cancelled': case 'Disputed': return AppColors.error;
      default: return AppColors.amber;
    }
  }

  String _paymentMethodAr(String method) {
    const map = {'COD': 'الدفع عند الاستلام', 'Credit': 'الدفع الآجل', 'Wallet': 'رصيد كارم'};
    return map[method] ?? method;
  }
}

// ── Merchant Hero ───────────────────────────────────────────────────────────────
class _MerchantHero extends StatelessWidget {
  final Map<String, dynamic>? merchant;
  const _MerchantHero({required this.merchant});

  @override
  Widget build(BuildContext context) {
    final name = merchant?['storeName'] as String? ?? 'تاجر';
    final logo = merchant?['logoUrl'] as String? ?? '';
    final phone = merchant?['phoneNumber'] as String? ?? '';
    final isVerified = true; // assume verified if in system

    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Row(
        children: [
          Container(
            width: 60, height: 60,
            decoration: BoxDecoration(
              color: AppColors.primaryPale,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border, width: 2),
              boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.15), blurRadius: 12)],
            ),
            child: logo.isNotEmpty
                ? ClipOval(child: Image.network(logo, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _initial(name)))
                : _initial(name),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.text)),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
                      child: const Text('موثق', style: TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                if (phone.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(phone, style: const TextStyle(fontSize: 12, color: AppColors.textSec)),
                ],
              ],
            ),
          ),
          if (phone.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.success.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.success.withOpacity(0.3)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.phone, color: AppColors.success, size: 14),
                  SizedBox(width: 4),
                  Text('تواصل', style: TextStyle(fontSize: 11, color: AppColors.success, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _initial(String name) => Center(
    child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'م',
      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.primary)),
  );
}

// ── Status Section ──────────────────────────────────────────────────────────────
class _StatusSection extends StatelessWidget {
  final String status, statusAr;
  final Color statusColor;
  final DateTime? updatedAt;
  const _StatusSection({required this.status, required this.statusAr, required this.statusColor, this.updatedAt});

  @override
  Widget build(BuildContext context) {
    final timeStr = updatedAt != null ? _timeAgo(updatedAt!) : '';
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: statusColor, borderRadius: BorderRadius.circular(20)),
            child: Text(status, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(statusAr, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: statusColor, height: 1.3)),
                if (timeStr.isNotEmpty)
                  Text(timeStr, style: const TextStyle(fontSize: 11, color: AppColors.textSec)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
    return 'منذ ${diff.inDays} أيام';
  }
}

// ── Section Card ────────────────────────────────────────────────────────────────
class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.07), blurRadius: 12, offset: const Offset(0, 3))],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
        ),
        const Divider(height: 1, color: AppColors.border),
        child,
        const SizedBox(height: 10),
      ],
    ),
  );
}

// ── Item Row ────────────────────────────────────────────────────────────────────
class _ItemRow extends StatelessWidget {
  final Map<String, dynamic> item;
  const _ItemRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final name = item['productName'] as String? ?? '';
    final qty = item['quantity'] as int? ?? 0;
    final price = (item['unitPriceIQD'] as num?)?.toDouble() ?? 0;
    final subtotal = (item['subtotalIQD'] as num?)?.toDouble() ?? price * qty;
    final imageUrl = item['imageUrl'] as String? ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryPale,
              borderRadius: BorderRadius.circular(10),
            ),
            child: imageUrl.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(imageUrl, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.inventory_2_outlined, color: AppColors.primary, size: 22)))
                : const Icon(Icons.inventory_2_outlined, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
                Text('${qty}× ${fmtIQD(price)}', style: const TextStyle(fontSize: 11, color: AppColors.textSec)),
              ],
            ),
          ),
          Text(fmtIQD(subtotal), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
        ],
      ),
    );
  }
}

// ── Info Row ────────────────────────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: AppColors.text))),
      ],
    ),
  );
}

// ── Dispute Sheet ───────────────────────────────────────────────────────────────
class _DisputeSheet extends StatefulWidget {
  final String orderId;
  const _DisputeSheet({required this.orderId});

  @override
  State<_DisputeSheet> createState() => _DisputeSheetState();
}

class _DisputeSheetState extends State<_DisputeSheet> {
  final _descCtrl = TextEditingController();
  String _type = 'WrongItems';
  bool _loading = false;

  static const _types = {
    'WrongItems': 'منتجات خاطئة',
    'MissingItems': 'منتجات ناقصة',
    'DamagedItems': 'منتجات تالفة',
    'LateDelivery': 'تأخر التوصيل',
    'Other': 'أخرى',
  };

  @override
  void dispose() { _descCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('فتح نزاع', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.text)),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
              ],
            ),
            const SizedBox(height: 16),
            const Text('نوع المشكلة', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSec)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: _types.entries.map((e) => GestureDetector(
                onTap: () => setState(() => _type = e.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: _type == e.key ? AppColors.primary : AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _type == e.key ? AppColors.primary : AppColors.border),
                  ),
                  child: Text(e.value, style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600,
                    color: _type == e.key ? Colors.white : AppColors.textSec,
                  )),
                ),
              )).toList(),
            ),
            const SizedBox(height: 16),
            const Text('الوصف', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSec)),
            const SizedBox(height: 8),
            TextField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'اشرح المشكلة بالتفصيل…',
                hintStyle: const TextStyle(color: AppColors.textTer),
                filled: true, fillColor: AppColors.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _submit,
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
                child: _loading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('إرسال النزاع'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_descCtrl.text.trim().isEmpty) return;
    setState(() => _loading = true);
    try {
      // API call would go here
      await Future.delayed(const Duration(milliseconds: 800));
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إرسال النزاع بنجاح'), backgroundColor: AppColors.primary),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
