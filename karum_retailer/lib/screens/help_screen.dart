import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme.dart';
import '../widgets/pressable.dart';

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});
  @override State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  int? _openFaq;

  static const _faqs = [
    ('كيف أضع طلباً؟', 'اختر منتجاتك من أي موزّع، أضفها للسلة، ثم اضغط "تقديم طلب". ستصلك رسالة تأكيد خلال دقائق.'),
    ('ما الحد الأدنى للطلب؟', 'يختلف الحد الأدنى حسب الموزّع. يظهر في صفحة كل موزّع وفي السلة أسفل اسمه.'),
    ('كيف يتم التوصيل؟', 'يتواصل معك موزّع كارم هاتفياً لتحديد موعد التوصيل. عادةً خلال ٢٤ ساعة من تأكيد الطلب.'),
    ('هل يمكن إلغاء الطلب؟', 'يمكن إلغاء الطلب خلال ١٥ ثانية من التأكيد عبر زر "إلغاء" في شاشة المراجعة. بعدها لا يمكن الإلغاء.'),
    ('كيف أدفع؟', 'حالياً الدفع نقداً عند الاستلام. كارم Pay والدفع بالكي‑كارد قيد التطوير.'),
    ('هل يمكن إعادة الطلب؟', 'نعم. في صفحة "طلباتي" اضغط "إعادة الطلب" على أي طلب مكتمل لإضافة نفس المنتجات للسلة.'),
  ];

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
                  Text('المساعدة والدعم', style: AppTheme.cairo(fontSize: 15.5, fontWeight: FontWeight.w700)),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Contact cards
                    Row(
                      children: [
                        Expanded(child: _ContactCard(
                          icon: Icons.chat_bubble_outline_rounded,
                          label: 'واتساب',
                          sub: 'رد خلال دقائق',
                          color: const Color(0xFF25D366),
                          onTap: () {},
                        )),
                        const SizedBox(width: 10),
                        Expanded(child: _ContactCard(
                          icon: Icons.phone_outlined,
                          label: 'اتصل بنا',
                          sub: '٩ ص – ٦ م',
                          color: AppTheme.brand,
                          onTap: () {},
                        )),
                        const SizedBox(width: 10),
                        Expanded(child: _ContactCard(
                          icon: Icons.email_outlined,
                          label: 'بريد',
                          sub: 'رد خلال ٢٤ س',
                          color: AppTheme.blue,
                          onTap: () {},
                        )),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Ticket button
                    Pressable(
                      onTap: () => _showTicketSheet(context),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          border: Border.all(color: AppTheme.line),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38, height: 38,
                              decoration: BoxDecoration(color: AppTheme.brandTint, borderRadius: BorderRadius.circular(11)),
                              child: const Icon(Icons.support_agent_outlined, size: 20, color: AppTheme.brand),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('فتح تذكرة دعم', style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w800)),
                                Text('سيتواصل معك فريق الدعم خلال ٢٤ ساعة', style: AppTheme.cairo(fontSize: 10.5, color: AppTheme.ink3)),
                              ]),
                            ),
                            const Icon(Icons.arrow_back_ios, size: 13, color: AppTheme.ink4),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),

                    Text('الأسئلة الشائعة', style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),

                    // FAQ accordion
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        border: Border.all(color: AppTheme.line),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (int i = 0; i < _faqs.length; i++) ...[
                            if (i > 0) const Divider(height: 1, color: AppTheme.line),
                            _FaqTile(
                              question: _faqs[i].$1,
                              answer: _faqs[i].$2,
                              isOpen: _openFaq == i,
                              onTap: () => setState(() => _openFaq = _openFaq == i ? null : i),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    Center(
                      child: Text('كارم · فريق الدعم على مدار الساعة',
                          style: AppTheme.cairo(fontSize: 11, color: AppTheme.ink4)),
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

  void _showTicketSheet(BuildContext context) {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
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
              Text('فتح تذكرة دعم', style: AppTheme.cairo(fontSize: 14, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              TextField(
                controller: ctrl,
                maxLines: 4,
                style: AppTheme.cairo(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'صف مشكلتك بالتفصيل…',
                  hintStyle: AppTheme.cairo(fontSize: 13, color: AppTheme.ink4),
                  filled: true, fillColor: AppTheme.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.line)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.line)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.brand, width: 1.5)),
                  contentPadding: const EdgeInsets.all(14),
                ),
              ),
              const SizedBox(height: 14),
              Pressable(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(color: AppTheme.brand, borderRadius: BorderRadius.circular(23)),
                  child: Center(child: Text('إرسال التذكرة',
                      style: AppTheme.cairo(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white))),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  final Color color;
  final VoidCallback onTap;
  const _ContactCard({required this.icon, required this.label, required this.sub, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border.all(color: AppTheme.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(height: 8),
          Text(label, style: AppTheme.cairo(fontSize: 12, fontWeight: FontWeight.w800)),
          Text(sub, style: AppTheme.cairo(fontSize: 9.5, color: AppTheme.ink3)),
        ],
      ),
    ),
  );
}

class _FaqTile extends StatelessWidget {
  final String question;
  final String answer;
  final bool isOpen;
  final VoidCallback onTap;
  const _FaqTile({required this.question, required this.answer, required this.isOpen, required this.onTap});

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
          child: Row(
            children: [
              Expanded(child: Text(question,
                  style: AppTheme.cairo(fontSize: 12.5, fontWeight: FontWeight.w700,
                      color: isOpen ? AppTheme.brand : AppTheme.ink))),
              AnimatedRotation(
                turns: isOpen ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(Icons.keyboard_arrow_down_rounded, size: 20,
                    color: isOpen ? AppTheme.brand : AppTheme.ink3),
              ),
            ],
          ),
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Text(answer, style: AppTheme.cairo(fontSize: 12, color: AppTheme.ink2, height: 1.6)),
          ),
          crossFadeState: isOpen ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 220),
        ),
      ],
    ),
  );
}
