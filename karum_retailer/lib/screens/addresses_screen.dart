import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../data/repository.dart';
import '../theme.dart';
import '../widgets/pressable.dart';

class _Address {
  final String label;
  final String detail;
  final String phone;
  final bool isDefault;
  _Address({required this.label, required this.detail, required this.phone, this.isDefault = false});
}

class AddressesScreen extends StatefulWidget {
  const AddressesScreen({super.key});
  @override State<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends State<AddressesScreen> {
  final List<_Address> _addresses = [
    _Address(label: USER.shopName, detail: USER.address, phone: USER.phone, isDefault: true),
    _Address(label: 'مستودع الكرخ', detail: 'بغداد، الكرخ، شارع الصناعة، بناية ٤', phone: '+964 770 555 1234'),
  ];

  void _addAddress() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddAddressSheet(
        onSave: (label, detail, phone) {
          setState(() => _addresses.add(_Address(label: label, detail: detail, phone: phone)));
        },
      ),
    );
  }

  void _delete(int i) {
    setState(() => _addresses.removeAt(i));
  }

  void _setDefault(int i) {
    setState(() {
      for (int j = 0; j < _addresses.length; j++) {
        _addresses[j] = _Address(
          label: _addresses[j].label,
          detail: _addresses[j].detail,
          phone: _addresses[j].phone,
          isDefault: j == i,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              color: AppTheme.bg,
              child: Row(
                children: [
                  Pressable(
                    onTap: () => context.pop(),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(color: AppTheme.surface, border: Border.all(color: AppTheme.line), borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.arrow_forward, size: 16, color: AppTheme.ink),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text('العناوين المحفوظة', style: AppTheme.cairo(fontSize: 15.5, fontWeight: FontWeight.w700))),
                  Pressable(
                    onTap: _addAddress,
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(color: AppTheme.brand, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.add, size: 18, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: _addresses.isEmpty
                  ? Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.location_off_outlined, size: 48, color: AppTheme.ink4),
                        const SizedBox(height: 12),
                        Text('لا توجد عناوين محفوظة', style: AppTheme.cairo(fontSize: 13, color: AppTheme.ink3)),
                        const SizedBox(height: 16),
                        Pressable(
                          onTap: _addAddress,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(color: AppTheme.brand, borderRadius: BorderRadius.circular(20)),
                            child: Text('إضافة عنوان', style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
                          ),
                        ),
                      ]),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: _addresses.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => _AddressCard(
                        address: _addresses[i],
                        onDelete: () => _delete(i),
                        onSetDefault: () => _setDefault(i),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  final _Address address;
  final VoidCallback onDelete;
  final VoidCallback onSetDefault;
  const _AddressCard({required this.address, required this.onDelete, required this.onSetDefault});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border.all(color: address.isDefault ? AppTheme.brand : AppTheme.line,
            width: address.isDefault ? 1.5 : 1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34, height: 34,
                decoration: BoxDecoration(
                  color: address.isDefault ? AppTheme.brandTint : AppTheme.surface2,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.location_on_outlined, size: 17,
                    color: address.isDefault ? AppTheme.brand : AppTheme.ink3),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text(address.label, style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w800)),
                    if (address.isDefault) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(color: AppTheme.brandTint, borderRadius: BorderRadius.circular(5)),
                        child: Text('افتراضي', style: AppTheme.cairo(fontSize: 9.5, fontWeight: FontWeight.w700, color: AppTheme.brand)),
                      ),
                    ],
                  ]),
                  Text(address.phone, style: AppTheme.mono(fontSize: 11, color: AppTheme.ink3)),
                ]),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz, size: 18, color: AppTheme.ink3),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                onSelected: (v) {
                  if (v == 'default') onSetDefault();
                  if (v == 'delete') onDelete();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'default',
                      child: Text('تعيين كافتراضي', style: AppTheme.cairo(fontSize: 12))),
                  PopupMenuItem(value: 'delete',
                      child: Text('حذف', style: AppTheme.cairo(fontSize: 12, color: AppTheme.red))),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(address.detail, style: AppTheme.cairo(fontSize: 11.5, color: AppTheme.ink2, height: 1.5)),
        ],
      ),
    );
  }
}

class _AddAddressSheet extends StatefulWidget {
  final void Function(String label, String detail, String phone) onSave;
  const _AddAddressSheet({required this.onSave});
  @override State<_AddAddressSheet> createState() => _AddAddressSheetState();
}

class _AddAddressSheetState extends State<_AddAddressSheet> {
  final _label  = TextEditingController();
  final _detail = TextEditingController();
  final _phone  = TextEditingController();

  @override
  void dispose() { _label.dispose(); _detail.dispose(); _phone.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 36, height: 4,
                decoration: BoxDecoration(color: AppTheme.line, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 16),
            Text('إضافة عنوان جديد', style: AppTheme.cairo(fontSize: 14, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            _SheetField(label: 'اسم العنوان (مثل: المحل الرئيسي)', controller: _label),
            const SizedBox(height: 10),
            _SheetField(label: 'العنوان التفصيلي', controller: _detail, maxLines: 2),
            const SizedBox(height: 10),
            _SheetField(label: 'رقم الهاتف', controller: _phone, keyboardType: TextInputType.phone),
            const SizedBox(height: 20),
            Pressable(
              onTap: () {
                if (_label.text.trim().isEmpty || _detail.text.trim().isEmpty) return;
                widget.onSave(_label.text.trim(), _detail.text.trim(), _phone.text.trim());
                Navigator.of(context).pop();
              },
              child: Container(
                height: 46,
                decoration: BoxDecoration(color: AppTheme.brand, borderRadius: BorderRadius.circular(23)),
                child: Center(child: Text('حفظ العنوان',
                    style: AppTheme.cairo(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final int maxLines;
  const _SheetField({required this.label, required this.controller, this.keyboardType, this.maxLines = 1});

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    keyboardType: keyboardType,
    maxLines: maxLines,
    style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w600),
    decoration: InputDecoration(
      labelText: label,
      labelStyle: AppTheme.cairo(fontSize: 11.5, color: AppTheme.ink3),
      filled: true,
      fillColor: AppTheme.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.brand, width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
  );
}
