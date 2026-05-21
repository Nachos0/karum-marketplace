import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import '../theme/app_shadows.dart';

/// Square merchant logo with fallback initial letter.
/// Used on merchant cards and merchant detail header.
class MerchantLogo extends StatelessWidget {
  const MerchantLogo({
    super.key,
    this.logoUrl,
    required this.name,
    this.size = 48,
    this.radius = 12,
  });

  final String? logoUrl;
  final String name;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: AppShadows.merchantLogo(AppColors.brand),
      ),
      clipBehavior: Clip.antiAlias,
      child: _content(),
    );
  }

  Widget _content() {
    final url = logoUrl;
    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (context2, err, stackTrace) => _fallback(),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    final letter = name.isNotEmpty ? name[0] : '؟';
    return Container(
      color: AppColors.brandSoft,
      child: Center(
        child: Text(
          letter,
          style: GoogleFonts.cairo(
            fontSize: size * 0.4,
            fontWeight: FontWeight.w900,
            color: AppColors.brand,
            height: 1,
          ),
        ),
      ),
    );
  }
}
