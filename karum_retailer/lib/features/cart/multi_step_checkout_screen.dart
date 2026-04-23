import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/models/local_cart_item.dart';
import '../../core/services/api_service.dart';
import '../../core/providers/exchange_rate_provider.dart';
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
  String _paymentMethod = 'COD';
  bool _useWallet = false;
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  bool _isLoading = false;

  Future<void> _submitOrder(double finalTotalIQD) async {
    setState(() => _isLoading = true);
    final prefs = await SharedPreferences.getInstance();
    final retailerId = prefs.getString('user_id') ?? '';

    final payload = {
      'retailerId': retailerId,
      'merchantId': widget.merchantId,
      'useWalletBalance': _useWallet,
      'paymentMethod': _paymentMethod,
      'deliveryAddress': _addressController.text,
      'notes': _notesController.text,
      'items': widget.items.map((i) => {
        'productId': i.productId,
        'quantity': i.quantity,
      }).toList(),
    };

    try {
      final response = await http.post(
        Uri.parse('${ApiService.baseUrl}/retailer/checkout'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      setState(() => _isLoading = false);

      if (response.statusCode == 200 || response.statusCode == 201) {
        ref.read(cartProvider.notifier).clearCartForMerchant(widget.merchantId);
        if (mounted) {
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
                  const Text('تم الطلب بنجاح!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, fontFamily: 'Cairo')),
                  const SizedBox(height: 8),
                  Text('المجموع: ${finalTotalIQD.toInt()} د.ع', style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFB87333)),
                    child: const Text('العودة للرئيسية', style: TextStyle(color: Colors.white, fontFamily: 'Cairo')),
                  )
                ],
              ),
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('فشل الطلب: ${response.body}'), backgroundColor: Colors.red));
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ في الاتصال: $e'), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    final rate = ref.watch(exchangeRateProvider).maybeWhen(data: (r) => r, orElse: () => 1320.0);
    double subtotalUSD = widget.items.fold(0, (sum, i) => sum + (i.basePriceUSD * i.quantity));
    double totalIQD = subtotalUSD * rate;

    return Scaffold(
      appBar: AppBar(
        title: const Text('إتمام الدفع', style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Cairo')),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: Stepper(
        type: StepperType.horizontal,
        currentStep: _currentStep,
        onStepContinue: () {
          if (_currentStep == 2) {
             _submitOrder(totalIQD);
          } else {
            setState(() => _currentStep += 1);
          }
        },
        onStepCancel: () {
          if (_currentStep > 0) setState(() => _currentStep -= 1);
        },
        controlsBuilder: (context, details) {
          return Padding(
            padding: const EdgeInsets.only(top: 24.0),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : details.onStepContinue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFB87333),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                    ),
                    child: _isLoading 
                        ? const CircularProgressIndicator(color: Colors.white) 
                        : Text(_currentStep == 2 ? 'تأكيد الطلب' : 'التالي', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'Cairo')),
                  ),
                ),
                if (_currentStep > 0) ...[
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextButton(
                      onPressed: details.onStepCancel,
                      child: const Text('رجوع', style: TextStyle(color: Colors.grey, fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
                    ),
                  ),
                ]
              ],
            ),
          );
        },
        steps: [
          // Step 1: Review
          Step(
            title: const Text('المراجعة'),
            isActive: _currentStep >= 0,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('منتجات التاجر', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Cairo')),
                Text(widget.merchantName, style: const TextStyle(color: Color(0xFFB87333), fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    children: widget.items.map((i) => ListTile(
                      title: Text(i.name, style: const TextStyle(fontFamily: 'Cairo')),
                      subtitle: Text('${(i.basePriceUSD * rate).toInt()} د.ع', style: const TextStyle(color: Color(0xFFB87333))),
                      trailing: Text('الكمية: ${i.quantity}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    )).toList(),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('المجموع الإجمالي:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Cairo')),
                    Text('${totalIQD.toInt()} د.ع', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFFB87333))),
                  ],
                )
              ],
            ),
          ),

          // Step 2: Payment
          Step(
            title: const Text('الدفع'),
            isActive: _currentStep >= 1,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('طريقة الدفع', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Cairo')),
                const SizedBox(height: 12),
                RadioListTile<String>(
                  title: const Text('الدفع عند الاستلام (COD)', style: TextStyle(fontFamily: 'Cairo')),
                  activeColor: const Color(0xFFB87333),
                  value: 'COD',
                  groupValue: _paymentMethod,
                  onChanged: (v) => setState(() => _paymentMethod = v!),
                ),
                RadioListTile<String>(
                  title: const Text('آجل / استقطاع من الرصيد الائتماني', style: TextStyle(fontFamily: 'Cairo')),
                  activeColor: const Color(0xFFB87333),
                  value: 'Credit',
                  groupValue: _paymentMethod,
                  onChanged: (v) => setState(() => _paymentMethod = v!),
                ),
                const Divider(height: 32),
                SwitchListTile(
                  title: const Text('استخدام رصيد المحفظة', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
                  subtitle: const Text('سوف يتم خصم المبلغ من المحفظة أولاً', style: TextStyle(fontFamily: 'Cairo', fontSize: 12)),
                  activeColor: const Color(0xFFB87333),
                  value: _useWallet,
                  onChanged: (v) => setState(() => _useWallet = v),
                )
              ],
            ),
          ),

          // Step 3: Address & Confirm
          Step(
            title: const Text('التأكيد'),
            isActive: _currentStep >= 2,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('تفاصيل التوصيل', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Cairo')),
                const SizedBox(height: 16),
                TextField(
                  controller: _addressController,
                  decoration: InputDecoration(
                    labelText: 'العنوان التفصيلي (أقرب نقطة دالة)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Icons.location_on, color: Color(0xFFB87333)),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _notesController,
                  decoration: InputDecoration(
                    labelText: 'ملاحظات إضافية للطلب (اختياري)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  maxLines: 3,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
