import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../data/api_models.dart';
import '../providers/api_providers.dart';
import '../theme.dart';
import '../widgets/pressable.dart';

class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addressesAsync = ref.watch(addressesProvider);
    final locations =
        ref.watch(iraqLocationsProvider).valueOrNull ??
        const <IraqCityLocations>[];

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
                  Expanded(
                    child: Text(
                      'العناوين المحفوظة',
                      style: AppTheme.cairo(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Pressable(
                    onTap: () => _openEditor(context, ref, null, locations),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.brand,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'إضافة',
                        style: AppTheme.cairo(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: addressesAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppTheme.brand),
                ),
                error: (_, __) => Center(
                  child: Text(
                    'تعذر تحميل العناوين',
                    style: AppTheme.cairo(fontSize: 12),
                  ),
                ),
                data: (addresses) => ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: addresses.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final a = addresses[i];
                    return _AddressCard(
                      address: a,
                      onSetDefault: () async {
                        await apiPatch(
                          ApiEndpoints.retailerAddressDefault(a.id),
                        );
                        ref.invalidate(addressesProvider);
                      },
                      onEdit: () => _openEditor(context, ref, a, locations),
                      onDelete: () async {
                        await apiDelete(ApiEndpoints.retailerAddress(a.id));
                        ref.invalidate(addressesProvider);
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openEditor(
    BuildContext context,
    WidgetRef ref,
    ApiAddress? address,
    List<IraqCityLocations> locations,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditAddressSheet(
        address: address,
        locations: locations,
        onSaved: () {
          ref.invalidate(addressesProvider);
          ref.invalidate(retailerMeProvider);
        },
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  final ApiAddress address;
  final VoidCallback onSetDefault;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AddressCard({
    required this.address,
    required this.onSetDefault,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border.all(
          color: address.isDefault ? AppTheme.brand : AppTheme.line,
          width: address.isDefault ? 1.5 : 1,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  address.label,
                  style: AppTheme.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (address.isDefault)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.brandTint,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'الافتراضي',
                    style: AppTheme.cairo(
                      fontSize: 10.5,
                      color: AppTheme.brand,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (!address.isDefault)
                Pressable(
                  onTap: onSetDefault,
                  child: Text(
                    'جعله افتراضي',
                    style: AppTheme.cairo(
                      fontSize: 11,
                      color: AppTheme.brand,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            address.fullAddress,
            style: AppTheme.cairo(fontSize: 11.5, color: AppTheme.ink2),
          ),
          const SizedBox(height: 4),
          Text(
            address.contactPhone,
            style: AppTheme.mono(fontSize: 10.5, color: AppTheme.ink3),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Pressable(
                onTap: onEdit,
                child: Text(
                  'تعديل',
                  style: AppTheme.cairo(
                    fontSize: 11.5,
                    color: AppTheme.ink2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Pressable(
                onTap: onDelete,
                child: Text(
                  'حذف',
                  style: AppTheme.cairo(
                    fontSize: 11.5,
                    color: AppTheme.red,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EditAddressSheet extends StatefulWidget {
  final ApiAddress? address;
  final List<IraqCityLocations> locations;
  final VoidCallback onSaved;
  const _EditAddressSheet({
    required this.address,
    required this.locations,
    required this.onSaved,
  });

  @override
  State<_EditAddressSheet> createState() => _EditAddressSheetState();
}

class _EditAddressSheetState extends State<_EditAddressSheet> {
  late final TextEditingController _label;
  late final TextEditingController _detail;
  late final TextEditingController _phone;
  bool _isDefault = false;
  bool _saving = false;
  String _city = '';
  int? _zoneId;

  @override
  void initState() {
    super.initState();
    _label = TextEditingController(text: widget.address?.label ?? '');
    _detail = TextEditingController(text: widget.address?.addressLine ?? '');
    _phone = TextEditingController(text: widget.address?.contactPhone ?? '');
    _isDefault = widget.address?.isDefault ?? false;
    _city =
        widget.address?.city ??
        (widget.locations.isNotEmpty ? widget.locations.first.city : '');
    final cityEntry = widget.locations.where((c) => c.city == _city);
    if (cityEntry.isNotEmpty && cityEntry.first.districts.isNotEmpty) {
      _zoneId = cityEntry.first.districts.first.id;
    }
  }

  @override
  void dispose() {
    _label.dispose();
    _detail.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_label.text.trim().isEmpty ||
        _detail.text.trim().isEmpty ||
        _city.trim().isEmpty)
      return;
    final cityEntry = widget.locations.where((c) => c.city == _city);
    final hasDistricts =
        cityEntry.isNotEmpty && cityEntry.first.districts.isNotEmpty;
    if (hasDistricts && _zoneId == null) return;
    setState(() => _saving = true);
    final body = {
      'label': _label.text.trim(),
      'city': _city.trim(),
      'addressLine': _detail.text.trim(),
      'contactPhone': _phone.text.trim(),
      'isDefault': _isDefault,
      if (_zoneId != null) 'neighborhoodZoneId': _zoneId,
    };
    if (widget.address == null) {
      await apiPost(ApiEndpoints.retailerAddresses, body: body);
    } else {
      await apiPatch(
        ApiEndpoints.retailerAddress(widget.address!.id),
        body: body,
      );
    }
    if (_zoneId != null) {
      await apiPatch(
        ApiEndpoints.retailerMe,
        body: {'city': _city.trim(), 'neighborhoodZoneId': _zoneId},
      );
    }
    if (!mounted) return;
    widget.onSaved();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final cityOptions = widget.locations.map((e) => e.city).toList();
    final cityEntry = widget.locations.where((c) => c.city == _city);
    final districtOptions = cityEntry.isNotEmpty
        ? cityEntry.first.districts
        : const <IraqDistrict>[];
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.line,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              widget.address == null ? 'إضافة عنوان جديد' : 'تعديل العنوان',
              style: AppTheme.cairo(fontSize: 14, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'اكتب عنواناً واضحاً ليسهل الوصول إليك بسرعة.',
              style: AppTheme.cairo(fontSize: 11, color: AppTheme.ink3),
            ),
            const SizedBox(height: 12),
            _F('الاسم', _label),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.line),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _city.isEmpty ? null : _city,
                  isExpanded: true,
                  hint: Text(
                    'اختر المدينة',
                    style: AppTheme.cairo(fontSize: 12, color: AppTheme.ink3),
                  ),
                  items: cityOptions
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(
                            c,
                            style: AppTheme.cairo(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() {
                    _city = v ?? '';
                    final selected = widget.locations.where(
                      (x) => x.city == _city,
                    );
                    if (selected.isEmpty || selected.first.districts.isEmpty) {
                      _zoneId = null;
                    } else {
                      _zoneId = selected.first.districts.first.id;
                    }
                  }),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.line),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: _zoneId,
                  isExpanded: true,
                  hint: Text(
                    'اختر القضاء / المنطقة',
                    style: AppTheme.cairo(fontSize: 12, color: AppTheme.ink3),
                  ),
                  items: districtOptions
                      .map(
                        (d) => DropdownMenuItem(
                          value: d.id,
                          child: Text(
                            d.district,
                            style: AppTheme.cairo(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: districtOptions.isEmpty
                      ? null
                      : (v) => setState(() => _zoneId = v),
                ),
              ),
            ),
            const SizedBox(height: 8),
            _F('العنوان التفصيلي', _detail),
            const SizedBox(height: 8),
            _F('الهاتف', _phone),
            const SizedBox(height: 6),
            Row(
              children: [
                Checkbox(
                  value: _isDefault,
                  onChanged: (v) => setState(() => _isDefault = v == true),
                ),
                Text('تعيين كافتراضي', style: AppTheme.cairo(fontSize: 11.5)),
              ],
            ),
            const SizedBox(height: 10),
            Pressable(
              onTap: _saving ? null : _save,
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  color: AppTheme.brand,
                  borderRadius: BorderRadius.circular(23),
                ),
                child: Center(
                  child: _saving
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          'حفظ',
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
    );
  }
}

class _F extends StatelessWidget {
  final String label;
  final TextEditingController c;
  const _F(this.label, this.c);

  @override
  Widget build(BuildContext context) => TextField(
    controller: c,
    decoration: InputDecoration(
      labelText: label,
      filled: true,
      fillColor: AppTheme.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppTheme.brand, width: 1.2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    ),
  );
}
