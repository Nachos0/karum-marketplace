import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/models/local_cart_item.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/karum_widgets.dart';
import '../../constants/app_strings.dart';

const _basraZones = [
  'البصرة القديمة', 'العشار', 'المعقل', 'الأصمعي', 'الجزائر',
  'الزبير', 'أبو الخصيب', 'القرنة', 'شط العرب', 'الهارثة',
  'البريهة', 'الدير', 'الفاو', 'المدينة', 'سيحان',
];

class CheckoutScreen extends ConsumerStatefulWidget {
  final CartGroup group;
  const CheckoutScreen({super.key, required this.group});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  int _step = 0; // 0=Review 1=Delivery+Payment 2=Confirm

  // Step 2 form state
  String? _selectedZone;
  final _addressCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  DateTime? _scheduledDate;
  String _paymentMethod = 'COD'; // COD | Credit | Wallet

  bool _placing = false;

  @override
  void dispose() {
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    setState(() => _placing = true);
    try {
      final body = {
        'merchantId': widget.group.merchantId,
        'items': widget.group.items.map((i) => {
          'productId': i.product.id,
          'quantity': i.quantity,
        }).toList(),
        'paymentMethod': _paymentMethod,
        'deliveryAddress': _addressCtrl.text.trim(),
        'notes': _notesCtrl.text.trim(),
        if (_scheduledDate != null) 'scheduledDeliveryDate': _scheduledDate!.toIso8601String(),
      };
      await ApiService.placeOrder(body);
      ref.read(cartProvider.notifier).clearMerchant(widget.group.merchantId);
      if (mounted) {
        Navigator.of(context).pop(); // close checkout
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('تم إرسال طلبك بنجاح ✓'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      if (msg == 'session_expired') {
        await ref.read(authProvider.notifier).logout();
        return;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: AppColors.error, behavior: SnackBarBehavior.floating),
        );
      }
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final creditAsync = ref.watch(_checkoutCreditProvider);
    final walletAsync = ref.watch(_checkoutWalletProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        leading: _step > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: AppColors.text),
                onPressed: () => setState(() => _step--),
              )
            : IconButton(
                icon: const Icon(Icons.close, color: AppColors.text),
                onPressed: () => Navigator.of(context).pop(),
              ),
        title: Text(
          ['مراجعة الطلب', 'التوصيل والدفع', 'تأكيد الطلب'][_step],
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.text),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          _StepIndicator(step: _step),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: _step == 0
                  ? _buildStep1()
                  : _step == 1
                      ? _buildStep2(creditAsync, walletAsync)
                      : _buildStep3(),
            ),
          ),
          _buildBottomBar(creditAsync, walletAsync),
        ],
      ),
    );
  }

  // ── Step 1: Review order ────────────────────────────────────────────────────
  Widget _buildStep1() {
    final g = widget.group;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Merchant card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                child: Center(child: Text(
                  g.merchantName.isNotEmpty ? g.merchantName[0].toUpperCase() : 'M',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18),
                )),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(g.merchantName,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text))),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Items list
        ...g.items.map((item) => _ReviewItemRow(item: item)),
        const SizedBox(height: 16),
        // Subtotal
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primaryPale,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('المجموع الفرعي', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.text)),
              Text(fmtIQD(g.total), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary)),
            ],
          ),
        ),
      ],
    );
  }

  // ── Step 2: Delivery + Payment ──────────────────────────────────────────────
  Widget _buildStep2(AsyncValue creditAsync, AsyncValue walletAsync) {
    double availableCredit = 0;
    double walletBalance = 0;
    creditAsync.whenData((c) {
      availableCredit = ((c as Map)['availableCreditIQD'] ?? 0).toDouble();
    });
    walletAsync.whenData((w) {
      walletBalance = ((w as Map)['balanceIQD'] ?? 0).toDouble();
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Zone selector
        const Text('منطقة التوصيل', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSec)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedZone,
              isExpanded: true,
              hint: const Text('اختر منطقتك في البصرة', style: TextStyle(color: AppColors.textSec)),
              items: _basraZones.map((z) => DropdownMenuItem(value: z, child: Text(z))).toList(),
              onChanged: (v) => setState(() => _selectedZone = v),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Address field
        const Text('عنوان التوصيل', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSec)),
        const SizedBox(height: 6),
        TextField(
          controller: _addressCtrl,
          decoration: InputDecoration(
            hintText: 'قرب مسجد… / خلف محل…',
            hintStyle: const TextStyle(color: AppColors.textTer),
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
          ),
          maxLines: 2,
        ),
        const SizedBox(height: 14),

        // Delivery date
        const Text('موعد التوصيل (اختياري)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSec)),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: DateTime.now().add(const Duration(days: 1)),
              firstDate: DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 30)),
            );
            if (picked != null) setState(() => _scheduledDate = picked);
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today, size: 18, color: AppColors.primary),
                const SizedBox(width: 10),
                Text(
                  _scheduledDate != null
                      ? '${_scheduledDate!.day}/${_scheduledDate!.month}/${_scheduledDate!.year}'
                      : 'أسرع وقت ممكن',
                  style: TextStyle(color: _scheduledDate != null ? AppColors.text : AppColors.textSec),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Notes
        const Text('ملاحظات (اختياري)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSec)),
        const SizedBox(height: 6),
        TextField(
          controller: _notesCtrl,
          decoration: InputDecoration(
            hintText: 'أي ملاحظات للتاجر…',
            hintStyle: const TextStyle(color: AppColors.textTer),
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
          ),
        ),
        const SizedBox(height: 20),

        // Payment method
        const Text('طريقة الدفع', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSec)),
        const SizedBox(height: 8),
        _PaymentOption(
          icon: '💵',
          label: 'الدفع عند الاستلام',
          value: 'COD',
          selected: _paymentMethod == 'COD',
          onTap: () => setState(() => _paymentMethod = 'COD'),
        ),
        if (availableCredit > 0) ...[
          const SizedBox(height: 8),
          _PaymentOption(
            icon: '⏰',
            label: 'الدفع الآجل',
            subtitle: 'المتاح: ${fmtIQD(availableCredit)}',
            value: 'Credit',
            selected: _paymentMethod == 'Credit',
            onTap: () => setState(() => _paymentMethod = 'Credit'),
          ),
        ],
        if (walletBalance > 0) ...[
          const SizedBox(height: 8),
          _PaymentOption(
            icon: '💰',
            label: 'رصيد كارم',
            subtitle: 'الرصيد: ${fmtIQD(walletBalance)}',
            value: 'Wallet',
            selected: _paymentMethod == 'Wallet',
            onTap: () => setState(() => _paymentMethod = 'Wallet'),
          ),
        ],
      ],
    );
  }

  // ── Step 3: Confirm ──────────────────────────────────────────────────────────
  Widget _buildStep3() {
    final g = widget.group;
    final paymentLabel = {'COD': 'الدفع عند الاستلام', 'Credit': 'الدفع الآجل', 'Wallet': 'رصيد كارم'}[_paymentMethod]!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Order summary
        _SummarySection(title: 'ملخص الطلب', children: [
          ...g.items.map((item) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text('${item.quantity}× ${item.product.nameAr}',
                  style: const TextStyle(fontSize: 13, color: AppColors.text))),
                Text(fmtIQD(item.product.effectivePrice * item.quantity),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
              ],
            ),
          )),
        ]),
        const SizedBox(height: 12),

        // Delivery info
        _SummarySection(title: 'معلومات التوصيل', children: [
          _SummaryRow(label: 'المنطقة', value: _selectedZone ?? 'غير محدد'),
          if (_addressCtrl.text.isNotEmpty)
            _SummaryRow(label: 'العنوان', value: _addressCtrl.text),
          _SummaryRow(label: 'الموعد', value: _scheduledDate != null
              ? '${_scheduledDate!.day}/${_scheduledDate!.month}/${_scheduledDate!.year}'
              : 'أسرع وقت ممكن'),
          if (_notesCtrl.text.isNotEmpty)
            _SummaryRow(label: 'ملاحظات', value: _notesCtrl.text),
        ]),
        const SizedBox(height: 12),

        // Payment
        _SummarySection(title: 'الدفع', children: [
          _SummaryRow(label: 'طريقة الدفع', value: paymentLabel),
        ]),
        const SizedBox(height: 20),

        // Total
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.primaryPale,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primary.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('الإجمالي', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text)),
              Text(fmtIQD(g.total),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.primary)),
            ],
          ),
        ),
      ],
    );
  }

  // ── Bottom action bar ────────────────────────────────────────────────────────
  Widget _buildBottomBar(AsyncValue creditAsync, AsyncValue walletAsync) {
    if (_step == 2) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: GestureDetector(
          onTap: _placing ? null : _placeOrder,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: _placing ? AppColors.border : AppColors.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: _placing
                  ? const SizedBox(width: 22, height: 22,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.lock_outline, color: Colors.white, size: 18),
                        SizedBox(width: 8),
                        Text('تأكيد وإرسال الطلب',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                      ],
                    ),
            ),
          ),
        ),
      );
    }

    // Steps 0 and 1: Next button
    final canProceed = _step == 0 || (_selectedZone != null && _addressCtrl.text.isNotEmpty);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: GestureDetector(
        onTap: canProceed ? () => setState(() => _step++) : null,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: canProceed ? AppColors.primary : AppColors.border,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(
            child: Text('التالي',
              style: TextStyle(
                color: canProceed ? Colors.white : AppColors.textSec,
                fontSize: 16, fontWeight: FontWeight.w700,
              )),
          ),
        ),
      ),
    );
  }
}

// ── Step indicator ─────────────────────────────────────────────────────────────
class _StepIndicator extends StatelessWidget {
  final int step;
  const _StepIndicator({required this.step});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(3, (i) {
          final done = i <= step;
          final isLast = i == 2;
          return Row(
            children: [
              Container(
                width: 28, height: 28,
                decoration: BoxDecoration(
                  color: done ? AppColors.primary : AppColors.border,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: done && i < step
                      ? const Icon(Icons.check, size: 14, color: Colors.white)
                      : Text('${i + 1}',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                            color: done ? Colors.white : AppColors.textSec)),
                ),
              ),
              if (!isLast)
                Container(
                  width: 48, height: 2,
                  color: i < step ? AppColors.primary : AppColors.border,
                ),
            ],
          );
        }),
      ),
    );
  }
}

// ── Helper widgets ─────────────────────────────────────────────────────────────
class _ReviewItemRow extends StatelessWidget {
  final LocalCartItem item;
  const _ReviewItemRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final p = item.product;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: AppColors.bg, borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: (p.imageUrl != null && p.imageUrl!.isNotEmpty)
                ? ClipRRect(borderRadius: BorderRadius.circular(8),
                    child: Image.network(p.imageUrl!, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Center(child: Text(p.nameAr[0]))))
                : Center(child: Text(p.nameAr.isNotEmpty ? p.nameAr[0] : '?',
                    style: const TextStyle(fontSize: 18))),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.nameAr, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
              Text(fmtIQD(p.effectivePrice), style: const TextStyle(fontSize: 11, color: AppColors.textSec)),
            ],
          )),
          Text('${item.quantity}×', style: const TextStyle(fontSize: 13, color: AppColors.textSec)),
          const SizedBox(width: 8),
          Text(fmtIQD(p.effectivePrice * item.quantity),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
        ],
      ),
    );
  }
}

class _PaymentOption extends StatelessWidget {
  final String icon;
  final String label;
  final String? subtitle;
  final String value;
  final bool selected;
  final VoidCallback onTap;
  const _PaymentOption({required this.icon, required this.label, this.subtitle, required this.value, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryPale : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? AppColors.primary : AppColors.border, width: selected ? 1.5 : 1),
        ),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                  color: selected ? AppColors.primary : AppColors.text)),
                if (subtitle != null)
                  Text(subtitle!, style: const TextStyle(fontSize: 12, color: AppColors.textSec)),
              ],
            )),
            if (selected)
              const Icon(Icons.check_circle, color: AppColors.primary, size: 20),
          ],
        ),
      ),
    );
  }
}

class _SummarySection extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _SummarySection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSec)),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSec)),
          Flexible(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text), textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}

// Private providers for checkout screen
final _checkoutCreditProvider = FutureProvider<Map<String, dynamic>>((ref) => ApiService.getCredit());
final _checkoutWalletProvider = FutureProvider<Map<String, dynamic>>((ref) => ApiService.getWallet());
