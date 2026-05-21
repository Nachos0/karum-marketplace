import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import '../utils/money_formatter.dart';
import 'merchant_logo.dart';
import 'press_scale.dart';

class MerchantCard extends StatelessWidget {
  const MerchantCard({
    super.key,
    required this.id,
    required this.name,
    this.logoUrl,
    this.city,
    this.isVerified = false,
    this.isPremier = false,
    this.rating,
    this.deliveryTime,
    this.minimumOrderIQD,
    this.tags = const [],
    this.onTap,
    this.compact = false,
  });

  final String id;
  final String name;
  final String? logoUrl;
  final String? city;
  final bool isVerified;
  final bool isPremier;
  final double? rating;
  final String? deliveryTime;
  final int? minimumOrderIQD;
  final List<String> tags;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return compact ? _compactCard() : _fullCard();
  }

  Widget _compactCard() {
    return PressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            MerchantLogo(logoUrl: logoUrl, name: name, size: 46, radius: 10),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                            height: 1.2,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isVerified) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.verified, color: AppColors.blue, size: 13),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      if (city != null) ...[
                        const Icon(Icons.location_on_outlined, size: 10, color: AppColors.ink3),
                        const SizedBox(width: 2),
                        Text(city!, style: GoogleFonts.cairo(fontSize: 10.5, color: AppColors.ink3)),
                      ],
                      if (city != null && deliveryTime != null) ...[
                        const SizedBox(width: 5),
                        Container(width: 2, height: 2, decoration: const BoxDecoration(color: AppColors.ink4, shape: BoxShape.circle)),
                        const SizedBox(width: 5),
                      ],
                      if (deliveryTime != null) ...[
                        const Icon(Icons.access_time_outlined, size: 10, color: AppColors.ink3),
                        const SizedBox(width: 2),
                        Text(deliveryTime!, style: GoogleFonts.cairo(fontSize: 10.5, color: AppColors.ink3)),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (rating != null) ...[
              const SizedBox(width: 6),
              Row(
                children: [
                  const Icon(Icons.star_rounded, size: 12, color: AppColors.gold),
                  const SizedBox(width: 3),
                  Text(
                    MoneyFormatter.arn(rating!.toStringAsFixed(1)),
                    style: GoogleFonts.ibmPlexMono(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _fullCard() {
    return PressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Logo + name + tags row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MerchantLogo(logoUrl: logoUrl, name: name, size: 56, radius: 12),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: isPremier ? 60 : 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                name,
                                style: GoogleFonts.cairo(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                  height: 1.25,
                                ),
                              ),
                            ),
                            if (isVerified) ...[
                              const SizedBox(width: 6),
                              const Icon(Icons.verified, color: AppColors.blue, size: 13),
                            ],
                          ],
                        ),
                        if (city != null) ...[
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              const Icon(Icons.location_on_outlined, size: 10, color: AppColors.ink3),
                              const SizedBox(width: 2),
                              Text(city!, style: GoogleFonts.cairo(fontSize: 11, color: AppColors.ink3)),
                            ],
                          ),
                        ],
                        if (tags.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: tags.take(3).map((t) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.surface3,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                t,
                                style: GoogleFonts.cairo(
                                  fontSize: 10,
                                  color: AppColors.ink2,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
            // PREMIER badge
            if (isPremier)
              Align(
                alignment: AlignmentDirectional.topEnd,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
                  decoration: const BoxDecoration(
                    color: AppColors.ink,
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(8),
                    ),
                  ),
                  child: Text(
                    'PREMIER ★',
                    style: GoogleFonts.ibmPlexMono(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            // Stats row
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface2,
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Row(
                children: [
                  _StatCell(
                    label: 'التقييم',
                    value: rating != null ? MoneyFormatter.arn(rating!.toStringAsFixed(1)) : '—',
                    icon: const Icon(Icons.star_rounded, size: 11, color: AppColors.gold),
                  ),
                  _StatCell(
                    label: 'التوصيل',
                    value: deliveryTime ?? '—',
                  ),
                  _StatCell(
                    label: 'الحد الأدنى',
                    value: minimumOrderIQD != null
                        ? '${MoneyFormatter.fmtIQD(minimumOrderIQD! ~/ 1000)}ك'
                        : '—',
                    last: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.label,
    required this.value,
    this.icon,
    this.last = false,
  });

  final String label;
  final String value;
  final Widget? icon;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        decoration: last
            ? null
            : const BoxDecoration(
                border: Border(right: BorderSide(color: AppColors.line)),
              ),
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Column(
          children: [
            Text(
              label,
              style: GoogleFonts.cairo(fontSize: 9.5, color: AppColors.ink3, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[icon!, const SizedBox(width: 3)],
                Text(
                  value,
                  style: GoogleFonts.ibmPlexMono(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
