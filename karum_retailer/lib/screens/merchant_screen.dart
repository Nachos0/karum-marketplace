import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/models.dart';
import '../data/api_models.dart';
import '../providers/api_providers.dart';
import '../theme.dart';
import '../widgets/item_card.dart';
import '../widgets/merchant_card.dart';

class MerchantScreen extends ConsumerStatefulWidget {
  final String merchantId;
  const MerchantScreen({super.key, required this.merchantId});

  @override
  ConsumerState<MerchantScreen> createState() => _MerchantScreenState();
}

class _MerchantScreenState extends ConsumerState<MerchantScreen> {
  String _tab = 'items';

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(merchantDetailProvider(widget.merchantId));
    final detailData = detailAsync.valueOrNull;

    final apiMerchant = detailData != null && detailData['merchant'] != null
        ? ApiMerchant.fromJson(detailData['merchant'] as Map<String, dynamic>)
        : null;
    final m =
        apiMerchant?.toMerchant() ??
        Merchant(
          id: widget.merchantId,
          name: 'موزّع غير متاح',
          short: 'غير متاح',
          initial: '؟',
          city: '',
          rating: 0,
          reviews: 0,
          delivery: '',
          minOrder: 0,
          tags: const [],
          verified: false,
          premier: false,
          deliveryFee: 0,
          freeDeliveryAt: 0,
          color: const Color(0xFF14120F),
        );

    // Also fetch products directly from merchant products endpoint as fallback
    final merchantProductsAsync = ref.watch(
      merchantProductsProvider(widget.merchantId),
    );
    final List<Product> items;
    if (detailData != null && detailData['products'] != null) {
      items = (detailData['products'] as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map((j) => ApiProduct.fromJson(j).toProduct())
          .toList();
    } else if (merchantProductsAsync.valueOrNull != null) {
      items = merchantProductsAsync.valueOrNull!
          .map((p) => p.toProduct())
          .toList();
    } else {
      items = [];
    }

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              color: AppTheme.bg,
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        border: Border.all(color: AppTheme.line),
                        borderRadius: BorderRadius.circular(36 / 2.7),
                      ),
                      child: const Icon(
                        Icons.arrow_forward,
                        size: 16,
                        color: AppTheme.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      m.short,
                      style: AppTheme.cairo(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      border: Border.all(color: AppTheme.line),
                      borderRadius: BorderRadius.circular(36 / 2.7),
                    ),
                    child: const Icon(
                      Icons.favorite_border,
                      size: 15,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      border: Border.all(color: AppTheme.line),
                      borderRadius: BorderRadius.circular(36 / 2.7),
                    ),
                    child: const Icon(
                      Icons.more_horiz,
                      size: 15,
                      color: AppTheme.ink,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: Column(
                  children: [
                    MerchantCard(merchant: m),
                    const SizedBox(height: 14),

                    // Tab bar
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        border: Border.all(color: AppTheme.line),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          _TabBtn(
                            label: 'المنتجات · ${arnFormat(items.length)}',
                            active: _tab == 'items',
                            onTap: () => setState(() => _tab = 'items'),
                          ),
                          _TabBtn(
                            label: 'عن الموزّع',
                            active: _tab == 'about',
                            onTap: () => setState(() => _tab = 'about'),
                          ),
                          _TabBtn(
                            label: 'التقييمات',
                            active: _tab == 'reviews',
                            onTap: () => setState(() => _tab = 'reviews'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    if (_tab == 'items') ...[
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 0.72,
                        children: items
                            .map((p) => ItemCard(product: p, merchant: m))
                            .toList(),
                      ),
                    ],

                    if (_tab == 'about') ...[_AboutMerchant(m: m)],

                    if (_tab == 'reviews') ...[_MerchantReviews(m: m)],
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

class _TabBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _TabBtn({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 34,
          decoration: BoxDecoration(
            color: active ? AppTheme.ink : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Center(
            child: Text(
              label,
              style: AppTheme.cairo(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : AppTheme.ink3,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AboutMerchant extends StatelessWidget {
  final dynamic m;
  const _AboutMerchant({required this.m});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _InfoRow(
          icon: Icons.location_on_outlined,
          label: 'العنوان',
          value: m.city,
        ),
        const SizedBox(height: 10),
        _InfoRow(icon: Icons.schedule, label: 'مدة التوصيل', value: m.delivery),
        const SizedBox(height: 10),
        _InfoRow(
          icon: Icons.local_shipping_outlined,
          label: 'رسوم التوصيل',
          value: m.deliveryFee == 0 ? 'مجاني' : '${fmtIQD(m.deliveryFee)} د.ع',
        ),
        const SizedBox(height: 10),
        _InfoRow(
          icon: Icons.tag,
          label: 'الحد الأدنى للطلب',
          value: '${fmtIQD(m.minOrder)} د.ع',
        ),
        const SizedBox(height: 10),
        _InfoRow(
          icon: Icons.card_giftcard,
          label: 'توصيل مجاني عند',
          value: '${fmtIQD(m.freeDeliveryAt)} د.ع',
        ),
        const SizedBox(height: 10),
        _InfoRow(
          icon: Icons.verified_outlined,
          label: 'الحالة',
          value: 'موزّع موثّق ✓',
          valueColor: AppTheme.green,
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border.all(color: AppTheme.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppTheme.brandTint,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 14, color: AppTheme.brand),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTheme.cairo(
                    fontSize: 10.5,
                    color: AppTheme.ink3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: AppTheme.cairo(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: valueColor ?? AppTheme.ink,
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

class _MerchantReviews extends StatelessWidget {
  final dynamic m;
  const _MerchantReviews({required this.m});

  @override
  Widget build(BuildContext context) {
    final reviews = [
      {
        'name': 'بقالة الفرات',
        'text': 'موزّع ممتاز، التوصيل دقيق والأسعار مناسبة.',
        'rating': 5,
        'date': 'منذ يومين',
      },
      {
        'name': 'سوبرماركت النور',
        'text': 'جودة المنتجات ثابتة وخدمة العملاء سريعة.',
        'rating': 5,
        'date': 'منذ أسبوع',
      },
      {
        'name': 'بقالة الجوادين',
        'text': 'توصيل سريع جداً وفريق محترم.',
        'rating': 4,
        'date': 'منذ أسبوعين',
      },
    ];

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            border: Border.all(color: AppTheme.line),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Column(
                children: [
                  Text(
                    arnFormat(m.rating),
                    style: AppTheme.mono(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1,
                    ),
                  ),
                  Row(
                    children: List.generate(
                      5,
                      (i) => const Icon(
                        Icons.star_rounded,
                        size: 11,
                        color: AppTheme.gold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${arnFormat(m.reviews)} تقييم',
                    style: AppTheme.mono(fontSize: 10, color: AppTheme.ink3),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  children: [5, 4, 3, 2, 1].map((s) {
                    final pct = s == 5
                        ? 78
                        : s == 4
                        ? 16
                        : s == 3
                        ? 4
                        : s == 2
                        ? 1
                        : 1;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Text(
                            arnFormat(s),
                            style: AppTheme.mono(
                              fontSize: 10,
                              color: AppTheme.ink3,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: pct / 100,
                                backgroundColor: AppTheme.surface3,
                                valueColor: const AlwaysStoppedAnimation(
                                  AppTheme.gold,
                                ),
                                minHeight: 5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          SizedBox(
                            width: 24,
                            child: Text(
                              '${arnFormat(pct)}٪',
                              textAlign: TextAlign.end,
                              style: AppTheme.mono(
                                fontSize: 9.5,
                                color: AppTheme.ink3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ...reviews.map(
          (r) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                border: Border.all(color: AppTheme.line),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        r['name'] as String,
                        style: AppTheme.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Row(
                        children: List.generate(
                          5,
                          (i) => Icon(
                            Icons.star_rounded,
                            size: 11,
                            color: i < (r['rating'] as int)
                                ? AppTheme.gold
                                : AppTheme.ink4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    r['text'] as String,
                    style: AppTheme.cairo(
                      fontSize: 11.5,
                      color: AppTheme.ink2,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    r['date'] as String,
                    style: AppTheme.cairo(fontSize: 10, color: AppTheme.ink3),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
