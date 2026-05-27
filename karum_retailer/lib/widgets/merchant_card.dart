import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../data/models.dart';
import '../theme.dart';
import 'merchant_logo.dart';
import 'pressable.dart';

class MerchantCard extends StatelessWidget {
  final Merchant merchant;
  final bool compact;

  const MerchantCard({super.key, required this.merchant, this.compact = false});

  @override
  Widget build(BuildContext context) {
    if (compact) return _CompactCard(merchant: merchant);
    return _FullCard(merchant: merchant);
  }
}

class _CompactCard extends StatelessWidget {
  final Merchant merchant;
  const _CompactCard({required this.merchant});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => context.push('/merchant/${merchant.id}'),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spaceMd),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          border: Border.all(color: AppTheme.line),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        child: Row(
          children: [
            MerchantLogo(merchant: merchant, size: 46),
            const SizedBox(width: AppTheme.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        merchant.short,
                        style: AppTheme.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (merchant.verified) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.verified,
                          size: 12,
                          color: AppTheme.blue,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppTheme.spaceXs),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 10,
                        color: AppTheme.ink3,
                      ),
                      const SizedBox(width: 2),
                      Flexible(
                        child: Text(
                          merchant.city,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.cairo(
                            fontSize: 10.5,
                            color: AppTheme.ink3,
                          ),
                        ),
                      ),
                      Container(
                        width: 2,
                        height: 2,
                        margin: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spaceXs,
                        ),
                        decoration: const BoxDecoration(
                          color: AppTheme.ink4,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const Icon(
                        Icons.schedule,
                        size: 10,
                        color: AppTheme.ink3,
                      ),
                      const SizedBox(width: 2),
                      Flexible(
                        child: Text(
                          merchant.delivery,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.cairo(
                            fontSize: 10.5,
                            color: AppTheme.ink3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Row(
              children: [
                const Icon(Icons.star_rounded, size: 12, color: AppTheme.gold),
                const SizedBox(width: 3),
                Text(
                  arnFormat(merchant.rating),
                  style: AppTheme.mono(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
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

class _FullCard extends StatelessWidget {
  final Merchant merchant;
  const _FullCard({required this.merchant});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => context.push('/merchant/${merchant.id}'),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spaceLg),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          border: Border.all(color: AppTheme.line),
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MerchantLogo(merchant: merchant, size: 56),
                    const SizedBox(width: AppTheme.spaceMd),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: merchant.premier ? 60.0 : 0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  merchant.short,
                                  style: AppTheme.cairo(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    height: 1.25,
                                  ),
                                ),
                                if (merchant.verified) ...[
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.verified,
                                    size: 13,
                                    color: AppTheme.blue,
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 10,
                                  color: AppTheme.ink3,
                                ),
                                const SizedBox(width: 2),
                                Flexible(
                                  child: Text(
                                    merchant.city,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.cairo(
                                      fontSize: 11,
                                      color: AppTheme.ink3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppTheme.spaceSm),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: merchant.tags
                                  .take(3)
                                  .map(
                                    (tag) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.surface3,
                                        borderRadius: BorderRadius.circular(
                                          AppTheme.radiusSm,
                                        ),
                                      ),
                                      child: Text(
                                        tag,
                                        style: AppTheme.cairo(
                                          fontSize: 10,
                                          color: AppTheme.ink2,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spaceMd),
                // Stats strip
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.surface2,
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                  child: Row(
                    children: [
                      _Stat(
                        label: 'التقييم',
                        value: arnFormat(merchant.rating),
                        icon: const Icon(
                          Icons.star_rounded,
                          size: 11,
                          color: AppTheme.gold,
                        ),
                        showBorder: true,
                      ),
                      _Stat(
                        label: 'التوصيل',
                        value: merchant.delivery,
                        showBorder: true,
                      ),
                      _Stat(
                        label: 'الحد الأدنى',
                        value: '${fmtIQD(merchant.minOrder ~/ 1000)}ك',
                        showBorder: false,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (merchant.premier)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
                  decoration: const BoxDecoration(
                    color: AppTheme.ink,
                    borderRadius: BorderRadius.only(
                      topRight: Radius.circular(AppTheme.radiusLg),
                      bottomLeft: Radius.circular(AppTheme.radiusSm),
                    ),
                  ),
                  child: Text(
                    'PREMIER ★',
                    style: AppTheme.mono(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.5,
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

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Widget? icon;
  final bool showBorder;

  const _Stat({
    required this.label,
    required this.value,
    this.icon,
    required this.showBorder,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        decoration: showBorder
            ? const BoxDecoration(
                border: Border(
                  right: BorderSide(color: AppTheme.line, width: 1),
                ),
              )
            : null,
        child: Column(
          children: [
            Text(
              label,
              style: AppTheme.cairo(
                fontSize: 9.5,
                color: AppTheme.ink3,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[icon!, const SizedBox(width: 3)],
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.center,
                    style: AppTheme.cairo(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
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
