import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../utils/money_formatter.dart';
import 'press_scale.dart';
import 'qty_stepper.dart';
import 'soon_badge.dart';

/// Canonical item card — identical everywhere (home, search, category,
/// merchant page, product detail related strip).
/// variant='grid' (default) → 152×auto vertical card
/// variant='list' → full-width horizontal row
/// Never fork this widget — §2.5 of the design brief.
class ItemCard extends StatelessWidget {
  const ItemCard({
    super.key,
    required this.id,
    required this.name,
    required this.brand,
    required this.priceIQD,
    this.wasIQD,
    this.discountPct,
    this.imageUrl,
    this.emoji,
    this.unit = 'كرتون',
    this.stockStatus = 'متوفر',
    this.isNew = false,
    this.isHot = false,
    this.merchantName,
    this.merchantId,
    this.qty = 0,
    this.onAddToCart,
    this.onIncrement,
    this.onDecrement,
    this.onTap,
    this.merchantTag = false,
    this.variant = ItemCardVariant.grid,
  });

  final String id;
  final String name;
  final String brand;
  final int priceIQD;
  final int? wasIQD;
  final int? discountPct;
  final String? imageUrl;
  final String? emoji;
  final String unit;
  final String stockStatus;
  final bool isNew;
  final bool isHot;
  final String? merchantName;
  final String? merchantId;
  final int qty;
  final VoidCallback? onAddToCart;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;
  final VoidCallback? onTap;
  final bool merchantTag;
  final ItemCardVariant variant;

  @override
  Widget build(BuildContext context) {
    return variant == ItemCardVariant.grid ? _gridCard() : _listCard();
  }

  // ── Grid card (152px wide) ────────────────────────────────────
  Widget _gridCard() {
    return PressScale(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.allCard,
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image area
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.card),
                  ),
                  child: _image(height: 110),
                ),
                if (discountPct != null && discountPct! > 0)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: ProductBadge.discount(percent: discountPct!),
                  ),
                if (isNew && discountPct == null)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: const ProductBadge.isNew(),
                  ),
              ],
            ),
            // Info
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    brand,
                    style: GoogleFonts.ibmPlexMono(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brand,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                      height: 1.3,
                    ),
                  ),
                  if (merchantTag && merchantName != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      merchantName!,
                      style: GoogleFonts.cairo(
                        fontSize: 10,
                        color: AppColors.ink3,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                MoneyFormatter.fmtIQD(priceIQD),
                                style: GoogleFonts.ibmPlexMono(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                              const SizedBox(width: 2),
                              Text(
                                'د.ع',
                                style: GoogleFonts.cairo(
                                  fontSize: 10,
                                  color: AppColors.ink3,
                                ),
                              ),
                            ],
                          ),
                          if (wasIQD != null)
                            Text(
                              '${MoneyFormatter.fmtIQD(wasIQD!)} د.ع',
                              style: GoogleFonts.ibmPlexMono(
                                fontSize: 10,
                                color: AppColors.ink4,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                        ],
                      ),
                      _addButton(size: QtyStepperSize.sm),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── List card (full-width) ────────────────────────────────────
  Widget _listCard() {
    return PressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.allCard,
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            // Image
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: _image(width: 70, height: 70),
                ),
                if (discountPct != null && discountPct! > 0)
                  Positioned(
                    top: 4,
                    right: 4,
                    child: ProductBadge.discount(percent: discountPct!),
                  ),
              ],
            ),
            const SizedBox(width: 10),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    brand,
                    style: GoogleFonts.ibmPlexMono(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brand,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                      height: 1.3,
                    ),
                  ),
                  if (merchantTag && merchantName != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        merchantName!,
                        style: GoogleFonts.cairo(
                          fontSize: 10,
                          color: AppColors.ink3,
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                MoneyFormatter.fmtIQD(priceIQD),
                                style: GoogleFonts.ibmPlexMono(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                              const SizedBox(width: 2),
                              Text(
                                'د.ع',
                                style: GoogleFonts.cairo(
                                  fontSize: 10,
                                  color: AppColors.ink3,
                                ),
                              ),
                            ],
                          ),
                          if (wasIQD != null)
                            Text(
                              '${MoneyFormatter.fmtIQD(wasIQD!)} د.ع',
                              style: GoogleFonts.ibmPlexMono(
                                fontSize: 10,
                                color: AppColors.ink4,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                        ],
                      ),
                      _addButton(size: QtyStepperSize.sm),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Image or emoji fallback ───────────────────────────────────
  Widget _image({double? width, double? height}) {
    final url = imageUrl;
    return Container(
      width: width,
      height: height,
      color: AppColors.surface2,
      child: url != null && url.isNotEmpty
          ? CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              width: width,
              height: height,
              placeholder: (ctx, url) => const _ImageShimmer(),
              errorWidget: (ctx, url, err) => _emojiFallback(width, height),
            )
          : _emojiFallback(width, height),
    );
  }

  Widget _emojiFallback(double? width, double? height) {
    return SizedBox(
      width: width,
      height: height,
      child: Center(
        child: Text(
          emoji ?? '📦',
          style: TextStyle(fontSize: (height ?? 70) * 0.5),
        ),
      ),
    );
  }

  // ── Add / qty stepper button ──────────────────────────────────
  Widget _addButton({required QtyStepperSize size}) {
    if (qty > 0) {
      return QtyStepper(
        qty: qty,
        size: size,
        onDecrement: onDecrement ?? () {},
        onIncrement: onIncrement ?? () {},
      );
    }
    return GestureDetector(
      onTap: onAddToCart,
      child: Container(
        width: 30,
        height: 30,
        decoration: const BoxDecoration(
          color: AppColors.ink,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.add, color: Colors.white, size: 16),
      ),
    );
  }
}

enum ItemCardVariant { grid, list }

class _ImageShimmer extends StatelessWidget {
  const _ImageShimmer();
  @override
  Widget build(BuildContext context) {
    return Container(color: AppColors.surface3);
  }
}
