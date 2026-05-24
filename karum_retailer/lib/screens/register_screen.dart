import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/network/api_client.dart';
import '../core/constants/api_endpoints.dart';
import '../providers/api_providers.dart';
import '../theme.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  final String phone;
  const RegisterScreen({super.key, this.phone = ''});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  String _shopName = '';
  String _ownerName = '';
  String _city = '';
  int? _zoneId;
  String _district = '';
  String _area = '';
  String _shopType = 'grocery';
  bool _agree = false;
  bool _saving = false;
  String? _error;

  static const _fallbackLocations = {
    'بغداد': ['الرصافة', 'الكرخ', 'الكرادة'],
    'البصرة': ['العشار', 'الزبير', 'أبو الخصيب'],
    'نينوى': ['الموصل', 'تلعفر'],
    'أربيل': ['مركز أربيل', 'شقلاوة'],
    'النجف': ['مركز النجف', 'الكوفة'],
    'كربلاء': ['مركز كربلاء', 'الهندية'],
    'السليمانية': ['مركز السليمانية', 'جمجمال'],
    'كركوك': ['مركز كركوك', 'الحويجة'],
    'الأنبار': ['الرمادي', 'الفلوجة'],
    'بابل': ['الحلة', 'المسيب'],
  };

  static const _types = [
    {'id': 'grocery', 'label': 'بقالة', 'icon': Icons.store_outlined},
    {'id': 'super', 'label': 'سوبرماركت', 'icon': Icons.shopping_bag_outlined},
    {'id': 'restaurant', 'label': 'مطعم', 'icon': Icons.restaurant_outlined},
    {'id': 'other', 'label': 'أخرى', 'icon': Icons.more_horiz_rounded},
  ];

  bool get _valid =>
      _shopName.trim().length >= 2 &&
      _ownerName.trim().length >= 2 &&
      _city.isNotEmpty &&
      _district.isNotEmpty &&
      _area.trim().length >= 5 &&
      _agree &&
      !_saving;

  Future<void> _submit() async {
    if (!_valid) return;
    setState(() { _saving = true; _error = null; });
    try {
      await apiPatch(ApiEndpoints.retailerMe, body: {
        'shopName': _shopName.trim(),
        'fullName': _ownerName.trim(),
        'city': _city,
        if (_zoneId != null) 'neighborhoodZoneId': _zoneId,
        'address': _area.trim(),
        'shopType': _shopType,
      });
      ref.invalidate(retailerMeProvider);
      if (mounted) context.go('/home');
    } catch (e) {
      setState(() { _saving = false; _error = 'فشل حفظ البيانات، حاول مجدداً'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final iraqLocations = ref.watch(iraqLocationsProvider).valueOrNull ?? const <IraqCityLocations>[];
    final cityNames = iraqLocations.isNotEmpty
        ? iraqLocations.map((c) => c.city).toList()
        : _fallbackLocations.keys.toList();
    final selectedCity = iraqLocations.firstWhere(
      (c) => c.city == _city,
      orElse: () => const IraqCityLocations(city: '', districts: []),
    );
    final districts = iraqLocations.isNotEmpty
        ? selectedCity.districts.map((d) => ({'id': d.id, 'name': d.district})).toList()
        : (_fallbackLocations[_city] ?? const <String>[])
            .asMap()
            .entries
            .map((e) => ({'id': 0, 'name': e.value}))
            .toList();

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 14, 20, 16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFB85A2C), Color(0xFF7A3818)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => context.pop(),
                      child: Container(
                        width: 34, height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(Icons.arrow_forward, color: Colors.white, size: 16),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'خطوة ٣ من ٣',
                            style: AppTheme.mono(
                              fontSize: 10, color: Colors.white.withOpacity(0.75),
                              letterSpacing: 1.8, fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'أكمل ملف محلك',
                            style: AppTheme.cairo(
                              fontSize: 18, fontWeight: FontWeight.w900,
                              color: Colors.white, letterSpacing: -0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Progress bar
                Row(
                  children: [
                    _ProgressDash(done: true),
                    const SizedBox(width: 5),
                    _ProgressDash(done: true),
                    const SizedBox(width: 5),
                    _ProgressDash(active: true),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'هذه المعلومات تساعد الموزّعين على تجهيز طلبك وتوصيله للعنوان الصحيح.',
                  style: AppTheme.cairo(
                    fontSize: 11.5, color: Colors.white.withOpacity(0.85), height: 1.6,
                  ),
                ),
              ],
            ),
          ),

          // Form
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _FormField(
                    label: 'اسم المحل التجاري',
                    required: true,
                    child: _RegInput(
                      value: _shopName,
                      onChanged: (v) => setState(() => _shopName = v),
                      placeholder: 'مثال: بقالة الرشيد',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _FormField(
                    label: 'اسم صاحب المحل',
                    required: true,
                    child: _RegInput(
                      value: _ownerName,
                      onChanged: (v) => setState(() => _ownerName = v),
                      placeholder: 'الاسم الثلاثي',
                    ),
                  ),
                  const SizedBox(height: 14),
                  _FormField(
                    label: 'نوع النشاط',
                    child: GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 3.2,
                      children: _types.map((t) {
                        final selected = _shopType == t['id'];
                        return GestureDetector(
                          onTap: () => setState(() => _shopType = t['id'] as String),
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                            decoration: BoxDecoration(
                              color: selected ? AppTheme.brandTint : AppTheme.surface,
                              border: Border.all(
                                color: selected ? AppTheme.brand : AppTheme.line,
                                width: 1.5,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 26, height: 26,
                                  decoration: BoxDecoration(
                                    color: selected ? AppTheme.brand : AppTheme.surface2,
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  child: Icon(
                                    t['icon'] as IconData,
                                    size: 14,
                                    color: selected ? Colors.white : AppTheme.ink2,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  t['label'] as String,
                                  style: AppTheme.cairo(
                                    fontSize: 12.5, fontWeight: FontWeight.w700,
                                    color: selected ? AppTheme.brand2 : AppTheme.ink2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _FormField(
                    label: 'المحافظة',
                    required: true,
                    child: SizedBox(
                      height: 42,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        itemCount: cityNames.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 6),
                        itemBuilder: (context, i) {
                          final c = cityNames[i];
                          final selected = _city == c;
                          return GestureDetector(
                            onTap: () => setState(() {
                              _city = c;
                              _district = '';
                              _zoneId = null;
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              decoration: BoxDecoration(
                                color: selected ? AppTheme.ink : AppTheme.surface,
                                border: Border.all(
                                  color: selected ? AppTheme.ink : AppTheme.line,
                                ),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Center(
                                child: Text(
                                  c,
                                  style: AppTheme.cairo(
                                    fontSize: 12.5, fontWeight: FontWeight.w700,
                                    color: selected ? Colors.white : AppTheme.ink2,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _FormField(
                    label: 'القضاء / المنطقة',
                    required: true,
                    child: SizedBox(
                      height: 42,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        itemCount: districts.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 6),
                        itemBuilder: (context, i) {
                          final d = districts[i];
                          final name = d['name'] as String;
                          final selected = _district == name;
                          return GestureDetector(
                            onTap: () => setState(() {
                              _district = name;
                              final zid = d['id'] as int;
                              _zoneId = zid > 0 ? zid : null;
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              decoration: BoxDecoration(
                                color: selected ? AppTheme.ink : AppTheme.surface,
                                border: Border.all(
                                  color: selected ? AppTheme.ink : AppTheme.line,
                                ),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Center(
                                child: Text(
                                  name,
                                  style: AppTheme.cairo(
                                    fontSize: 12.5, fontWeight: FontWeight.w700,
                                    color: selected ? Colors.white : AppTheme.ink2,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _FormField(
                    label: 'عنوان المحل بالتفصيل',
                    required: true,
                    child: Column(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            border: Border.all(color: AppTheme.line, width: 1.5),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: TextField(
                            maxLines: 3,
                            style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w500),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.all(14),
                              hintText: 'الحي، الشارع، أقرب نقطة دالة، رقم العمارة…',
                              hintStyle: AppTheme.cairo(fontSize: 13, color: AppTheme.ink4),
                            ),
                            onChanged: (v) => setState(() => _area = v),
                          ),
                        ),
                        const SizedBox(height: 8),
                        GestureDetector(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppTheme.surface,
                              border: Border.all(color: AppTheme.line, style: BorderStyle.none),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.location_on_outlined, size: 13, color: AppTheme.brand),
                                const SizedBox(width: 6),
                                Text(
                                  'تحديد على الخريطة',
                                  style: AppTheme.cairo(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.brand),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: () => setState(() => _agree = !_agree),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        border: Border.all(color: AppTheme.line),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 18, height: 18,
                            margin: const EdgeInsets.only(top: 1),
                            decoration: BoxDecoration(
                              color: _agree ? AppTheme.brand : Colors.transparent,
                              border: Border.all(
                                color: _agree ? AppTheme.brand : AppTheme.line,
                                width: 2,
                              ),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: _agree
                                ? const Icon(Icons.check, size: 12, color: Colors.white)
                                : null,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: RichText(
                              text: TextSpan(
                                style: AppTheme.cairo(fontSize: 11.5, color: AppTheme.ink2, height: 1.5),
                                children: const [
                                  TextSpan(text: 'أوافق على '),
                                  TextSpan(
                                    text: 'الشروط والأحكام',
                                    style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.ink),
                                  ),
                                  TextSpan(text: ' و'),
                                  TextSpan(
                                    text: 'سياسة الخصوصية',
                                    style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.ink),
                                  ),
                                  TextSpan(text: ' لتطبيق كارم.'),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF0EE),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.red.withOpacity(0.3)),
                      ),
                      child: Text(_error!, style: AppTheme.cairo(fontSize: 12, color: AppTheme.red)),
                    ),
                    const SizedBox(height: 10),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _valid ? _submit : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _valid ? AppTheme.brand : AppTheme.surface3,
                        foregroundColor: _valid ? Colors.white : AppTheme.ink4,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                        elevation: 0,
                      ),
                      child: _saving
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                          : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.check, size: 16),
                          const SizedBox(width: 8),
                          Text(
                            'إنشاء الحساب وبدء التسوّق',
                            style: AppTheme.cairo(
                              fontSize: 14, fontWeight: FontWeight.w800,
                              color: _valid ? Colors.white : AppTheme.ink4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton(
                      onPressed: _saving ? null : () => context.go('/home'),
                      child: Text(
                        'إكمال لاحقاً',
                        style: AppTheme.cairo(fontSize: 11.5, color: AppTheme.ink3, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressDash extends StatelessWidget {
  final bool done;
  final bool active;

  const _ProgressDash({this.done = false, this.active = false});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 4,
        decoration: BoxDecoration(
          color: (done || active) ? Colors.white : Colors.white.withOpacity(0.25),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class _FormField extends StatelessWidget {
  final String label;
  final bool required;
  final Widget child;

  const _FormField({required this.label, this.required = false, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: AppTheme.cairo(
                fontSize: 11.5, fontWeight: FontWeight.w700,
                color: AppTheme.ink2, letterSpacing: 0.1,
              ),
            ),
            if (required) ...[
              const SizedBox(width: 4),
              Text('*', style: AppTheme.cairo(fontSize: 11, color: AppTheme.brand, fontWeight: FontWeight.w800)),
            ],
          ],
        ),
        const SizedBox(height: 7),
        child,
      ],
    );
  }
}

class _RegInput extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  final String placeholder;

  const _RegInput({required this.value, required this.onChanged, required this.placeholder});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border.all(
          color: value.isNotEmpty ? AppTheme.ink : AppTheme.line,
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: TextField(
        style: AppTheme.cairo(fontSize: 14, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14),
          hintText: placeholder,
          hintStyle: AppTheme.cairo(fontSize: 13, color: AppTheme.ink4),
        ),
        onChanged: onChanged,
      ),
    );
  }
}
