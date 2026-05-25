import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/network/api_client.dart';
import '../core/constants/api_endpoints.dart';
import '../providers/api_providers.dart';
import '../theme.dart';
import '../widgets/pressable.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});
  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final TextEditingController _shopName;
  late final TextEditingController _ownerName;
  late final TextEditingController _phone;
  late final TextEditingController _city;
  late final TextEditingController _address;
  bool _saving = false;
  bool _saved = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _shopName = TextEditingController();
    _ownerName = TextEditingController();
    _phone = TextEditingController();
    _city = TextEditingController();
    _address = TextEditingController();
  }

  @override
  void dispose() {
    _shopName.dispose();
    _ownerName.dispose();
    _phone.dispose();
    _city.dispose();
    _address.dispose();
    super.dispose();
  }

  void _populate(retailer) {
    if (_initialized) return;
    _initialized = true;
    _shopName.text = retailer.shopName;
    _ownerName.text = retailer.fullName;
    _phone.text = retailer.phone;
    _city.text = retailer.city ?? '';
    _address.text = retailer.address ?? '';
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await apiPatch(
        ApiEndpoints.retailerMe,
        body: {
          'shopName': _shopName.text.trim(),
          'fullName': _ownerName.text.trim(),
          'city': _city.text.trim(),
          'address': _address.text.trim(),
          if (_phone.text.trim().isNotEmpty) 'phoneNumber': _phone.text.trim(),
        },
      );
      ref.invalidate(retailerMeProvider);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saved = true;
      });
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) context.pop();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'فشل الحفظ، حاول مجدداً',
            style: AppTheme.cairo(fontSize: 12, color: Colors.white),
          ),
          backgroundColor: AppTheme.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final retailerAsync = ref.watch(retailerMeProvider);
    if (retailerAsync.valueOrNull != null) _populate(retailerAsync.value!);
    final initial = _shopName.text.isNotEmpty
        ? _shopName.text.substring(0, 1)
        : '؟';

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              color: AppTheme.bg,
              child: Row(
                children: [
                  Pressable(
                    onTap: () => context.pop(),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        border: Border.all(color: AppTheme.line),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.arrow_forward,
                        size: 16,
                        color: AppTheme.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'تعديل الملف الشخصي',
                    style: AppTheme.cairo(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Stack(
                        children: [
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFB85A2C), Color(0xFF7A3818)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Center(
                              child: Text(
                                initial,
                                style: AppTheme.cairo(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: AppTheme.brand,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.camera_alt_outlined,
                                size: 12,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (retailerAsync.isLoading)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          'جاري تحميل بيانات الحساب...',
                          style: AppTheme.cairo(
                            fontSize: 11,
                            color: AppTheme.ink3,
                          ),
                        ),
                      ),
                    if (retailerAsync.hasError)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          'تعذر تحميل بيانات الحساب. يمكنك إدخالها يدوياً ثم الحفظ.',
                          style: AppTheme.cairo(
                            fontSize: 11,
                            color: AppTheme.red,
                          ),
                        ),
                      ),

                    _SectionLabel('معلومات المحل'),
                    const SizedBox(height: 10),
                    _Field(
                      label: 'اسم المحل',
                      controller: _shopName,
                      icon: Icons.store_outlined,
                    ),
                    const SizedBox(height: 10),
                    _Field(
                      label: 'اسم صاحب المحل',
                      controller: _ownerName,
                      icon: Icons.person_outline,
                    ),
                    const SizedBox(height: 20),

                    _SectionLabel('بيانات التواصل'),
                    const SizedBox(height: 10),
                    _Field(
                      label: 'رقم الهاتف',
                      controller: _phone,
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 10),
                    _Field(
                      label: 'المدينة',
                      controller: _city,
                      icon: Icons.location_city_outlined,
                    ),
                    const SizedBox(height: 10),
                    _Field(
                      label: 'العنوان التفصيلي',
                      controller: _address,
                      icon: Icons.location_on_outlined,
                      maxLines: 2,
                    ),
                    const SizedBox(height: 28),

                    Pressable(
                      onTap: (_saving || _saved) ? null : _save,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: 48,
                        decoration: BoxDecoration(
                          color: _saved ? AppTheme.green : AppTheme.brand,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Center(
                          child: _saving
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : _saved
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.check_rounded,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'تم الحفظ',
                                      style: AppTheme.cairo(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                )
                              : Text(
                                  'حفظ التغييرات',
                                  style: AppTheme.cairo(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTheme.cairo(
      fontSize: 12,
      fontWeight: FontWeight.w800,
      color: AppTheme.ink3,
    ),
  );
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final IconData icon;
  final TextInputType? keyboardType;
  final int maxLines;
  const _Field({
    required this.label,
    required this.controller,
    required this.icon,
    this.keyboardType,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border.all(color: AppTheme.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 14, 0, 14),
            child: Icon(icon, size: 18, color: AppTheme.ink3),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Text(
                  label,
                  style: AppTheme.cairo(fontSize: 10, color: AppTheme.ink3),
                ),
                TextField(
                  controller: controller,
                  keyboardType: keyboardType,
                  maxLines: maxLines,
                  style: AppTheme.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.only(bottom: 10),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
