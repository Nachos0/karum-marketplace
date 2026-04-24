import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/local_cart_item.dart';
import '../../core/services/api_service.dart';
import '../root/root_screen.dart';
import 'cart_provider.dart';

class MultiStepCheckoutScreen extends ConsumerStatefulWidget {
  final String merchantId;
  final String merchantName;
  final List<LocalCartItem> items;

  const MultiStepCheckoutScreen({
    super.key,
    required this.merchantId,
    required this.merchantName,
    required this.items,
  });

  @override
  ConsumerState<MultiStepCheckoutScreen> createState() => _MultiStepCheckoutScreenState();
}

class _MultiStepCheckoutScreenState extends ConsumerState<MultiStepCheckoutScreen> {
  int _currentStep = 0;
  String _paymentMethod = 'CashOnDelivery';
  bool _useWallet = false;
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  bool _isLoading = false;

  double get _totalIQD =>
      widget.items.fold(0.0, (sum, i) => sum + (i.priceIQD * i.quantity));

  Future<void> _submitOrder() async {
    setState(() => _isLoading = true);
    try {
      await ApiService.post('/orders', {
        'merchantId': widget.merchantId,
        'useWalletBalance': _useWallet,
        'paymentMethod': _paymentMethod,
        'deliveryAddress': _addressController.text,
        'notes': _notesController.text,
        'items': widget.items
            .map((i) => {'productId': i.productId, 'quantity': i.quantity})
            .toList(),
      });

      ref.read(cartProvider.notifier).clearCartForMerchant(widget.merchantId);

      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (c) => AlertDialog(
          contentPadding: const EdgeInsets.all(24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 80),
              const SizedBox(height: 16),
              const Text('تم الطلب بنجاح!',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('المجموع: ${_totalIQD.toInt().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} د.ع',
                  style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                  ref.read(rootNavProvider.notifier).state = 3;
                },
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFB87333)),
                child: const Text('تتبع طلبك', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('فشل الطلب: $e'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text('إتمام الطلب', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Color(0xFFB87333)),
      ),
      body: Stepper(
        type: StepperType.horizontal,
        currentStep: _currentStep,
        onStepContinue: () {
          if (_currentStep == 2) {
            _submitOrder();
          } else {
            setState(() => _currentStep += 1);
          }
        },
        onStepCancel: () {
          if (_currentStep > 0) setState(() => _currentStep -= 1);
        },
        controlsBuilder: (context, details) => Padding(
          padding: const EdgeInsets.only(top: 20),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: _isLoading ? null : details.onStepContinue,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFB87333),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(
                          _currentStep == 2 ? 'تأكيد الطلب' : 'التالي',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                ),
              ),
              if (_currentStep > 0) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: TextButton(
                    onPressed: details.onStepCancel,
                    child: const Text('رجوع', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ],
          ),
        ),
        steps: [
          // ── Step 1: Review ───────────────────────────────────────────────────
          Step(
            title: const Text('المراجعة'),
            isActive: _currentStep >= 0,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.store, color: Color(0xFFB87333), size: 18),
                    const SizedBox(width: 6),
                    Text(widget.merchantName,
                        style: const TextStyle(color: Color(0xFFB87333), fontWeight: FontWeight.bold, fontSize: 15)),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: widget.items.map((i) => ListTile(
                      dense: true,
                      leading: i.imageUrl.isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image.network(i.imageUrl, width: 44, height: 44, fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(Icons.shopping_bag)))
                          : const Icon(Icons.shopping_bag, color: Color(0xFFB87333)),
                      title: Text(i.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      subtitle: Text('${i.priceIQD.toInt()} د.ع × ${i.quantity} ${i.unit}',
                          style: const TextStyle(color: Color(0xFFB87333), fontSize: 12)),
                      trailing: Text('${(i.priceIQD * i.quantity).toInt()} د.ع',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                    )).toList(),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDF6EC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFF0E6DA)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('المجموع الإجمالي:', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                      Text('${_totalIQD.toInt()} د.ع',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFFB87333))),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Step 2: Payment ──────────────────────────────────────────────────
          Step(
            title: const Text('الدفع'),
            isActive: _currentStep >= 1,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('طريقة الدفع', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 8),
                _paymentOption('CashOnDelivery', 'الدفع عند الاستلام', Icons.payments_outlined),
                _paymentOption('Credit', 'آجل (استقطاع من الرصيد الائتماني)', Icons.credit_card_outlined),
                const Divider(height: 28),
                SwitchListTile(
                  title: const Text('استخدام رصيد المحفظة أولاً', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('يتم خصم رصيد المحفظة قبل الائتمان', style: TextStyle(fontSize: 12)),
                  activeColor: const Color(0xFFB87333),
                  value: _useWallet,
                  onChanged: (v) => setState(() => _useWallet = v),
                ),
              ],
            ),
          ),

          // ── Step 3: Address & Confirm ────────────────────────────────────────
          Step(
            title: const Text('التأكيد'),
            isActive: _currentStep >= 2,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('عنوان التوصيل', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 12),
                TextField(
                  controller: _addressController,
                  decoration: InputDecoration(
                    hintText: 'الحي، الشارع، أقرب نقطة دالة...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Icons.location_on, color: Color(0xFFB87333)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'ملاحظات للتاجر (اختياري)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDF6EC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFF0E6DA)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('ستدفع:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      Text('${_totalIQD.toInt()} د.ع',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFFB87333))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentOption(String value, String label, IconData icon) {
    final selected = _paymentMethod == value;
    return GestureDetector(
      onTap: () => setState(() => _paymentMethod = value),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFDF6EC) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? const Color(0xFFB87333) : Colors.grey.shade200, width: selected ? 2 : 1),
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? const Color(0xFFB87333) : Colors.grey, size: 20),
            const SizedBox(width: 10),
            Text(label, style: TextStyle(fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
            const Spacer(),
            if (selected) const Icon(Icons.check_circle, color: Color(0xFFB87333), size: 18),
          ],
        ),
      ),
    );
  }
}
