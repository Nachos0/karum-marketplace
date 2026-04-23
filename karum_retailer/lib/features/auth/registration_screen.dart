import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'auth_service.dart';
import '../../core/services/api_service.dart';

class RegistrationScreen extends ConsumerStatefulWidget {
  final String phoneNumber;
  const RegistrationScreen({super.key, required this.phoneNumber});

  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  final _fullNameCtrl = TextEditingController();
  final _shopNameCtrl = TextEditingController();
  final _referralCtrl = TextEditingController();
  String? _selectedZoneId;
  bool _loading = false;
  String? _error;

  // Basra delivery zones — loaded from API or seeded locally
  List<Map<String, dynamic>> _zones = const [
    {'id': '1', 'name': 'العشار'},
    {'id': '2', 'name': 'الجزائر'},
    {'id': '3', 'name': 'أبو الخصيب'},
    {'id': '4', 'name': 'الزبير'},
    {'id': '5', 'name': 'المعقل'},
    {'id': '6', 'name': 'القبلة'},
    {'id': '7', 'name': 'الحيانية'},
    {'id': '8', 'name': 'الشط'},
  ];

  @override
  void initState() {
    super.initState();
    _loadZones();
  }

  Future<void> _loadZones() async {
    try {
      final res = await ApiService.get('/delivery-zones');
      final data = res['data'];
      if (data is List && data.isNotEmpty) {
        setState(() {
          _zones = data
              .map((z) => {'id': z['id'].toString(), 'name': z['neighborhoodName'].toString()})
              .toList();
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _shopNameCtrl.dispose();
    _referralCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final fullName = _fullNameCtrl.text.trim();
    final shopName = _shopNameCtrl.text.trim();

    if (fullName.isEmpty) {
      setState(() => _error = 'أدخل اسمك الكامل');
      return;
    }
    if (shopName.isEmpty) {
      setState(() => _error = 'أدخل اسم المحل');
      return;
    }
    if (_selectedZoneId == null) {
      setState(() => _error = 'اختر منطقتك');
      return;
    }

    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(authProvider.notifier).verifyOtp(
        widget.phoneNumber,
        '', // OTP already verified — this call updates profile
        fullName: fullName,
        storeName: shopName,
        zoneId: _selectedZoneId,
        referralCode: _referralCtrl.text.trim().isEmpty ? null : _referralCtrl.text.trim(),
      );
      if (!mounted) return;
      context.go('/home');
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white60),
        title: const Text('إنشاء حساب', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              const Text(
                'مرحباً! أكمل بياناتك',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'هذه المعلومات تساعد التجار على معرفتك بشكل أفضل',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54, fontSize: 13),
              ),
              const SizedBox(height: 32),

              _fieldLabel('الاسم الكامل *'),
              const SizedBox(height: 8),
              _textField(_fullNameCtrl, 'محمد علي الحسن', TextInputType.name),
              const SizedBox(height: 20),

              _fieldLabel('اسم المحل *'),
              const SizedBox(height: 8),
              _textField(_shopNameCtrl, 'بقالة السعادة', TextInputType.text),
              const SizedBox(height: 20),

              _fieldLabel('المنطقة في البصرة *'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withOpacity(0.12)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedZoneId,
                    hint: const Text('اختر منطقتك', style: TextStyle(color: Colors.white38)),
                    dropdownColor: const Color(0xFF1A1A2E),
                    icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white60),
                    isExpanded: true,
                    items: _zones.map((z) => DropdownMenuItem<String>(
                      value: z['id'] as String,
                      child: Text(z['name'] as String, style: const TextStyle(color: Colors.white)),
                    )).toList(),
                    onChanged: (v) => setState(() => _selectedZoneId = v),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              _fieldLabel('كود الإحالة (اختياري)'),
              const SizedBox(height: 8),
              _textField(_referralCtrl, 'KARUM01', TextInputType.text),
              const SizedBox(height: 8),
              const Text(
                'إذا دعاك صديق، أدخل كوده هنا وستحصل على مكافأة ترحيبية',
                textAlign: TextAlign.right,
                style: TextStyle(color: Colors.white38, fontSize: 11),
              ),

              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(_error!, textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFFFF6B6B), fontSize: 13)),
              ],

              const SizedBox(height: 32),
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _loading ? null : _register,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFB87333),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: _loading
                      ? const SizedBox(width: 22, height: 22,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                      : const Text('إنشاء الحساب', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String label) => Text(label,
      textAlign: TextAlign.right,
      style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600, fontSize: 14));

  Widget _textField(TextEditingController ctrl, String hint, TextInputType type) {
    return TextFormField(
      controller: ctrl,
      keyboardType: type,
      textAlign: TextAlign.right,
      style: const TextStyle(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white24),
        filled: true,
        fillColor: Colors.white.withOpacity(0.08),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFB87333), width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}
