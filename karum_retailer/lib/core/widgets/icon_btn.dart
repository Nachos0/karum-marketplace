import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import '../theme/app_shadows.dart';
import 'press_scale.dart';

/// Circular icon button used in app bars (bell, cart, back).
/// Shows a small numeric badge when [badgeCount] > 0.
class IconBtn extends StatelessWidget {
  const IconBtn({
    super.key,
    required this.icon,
    required this.onTap,
    this.badgeCount = 0,
    this.size = 40,
    this.iconSize = 20,
    this.bg,
    this.fg,
  });

  final IconData icon;
  final VoidCallback onTap;
  final int badgeCount;
  final double size;
  final double iconSize;
  final Color? bg;
  final Color? fg;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: bg ?? AppColors.surface,
              shape: BoxShape.circle,
              boxShadow: AppShadows.iconBtn,
            ),
            child: Icon(icon, size: iconSize, color: fg ?? AppColors.ink2),
          ),
          if (badgeCount > 0)
            Positioned(
              top: -2,
              left: 0,
              child: Container(
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: AppColors.red,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    badgeCount > 99 ? '99+' : '$badgeCount',
                    style: GoogleFonts.ibmPlexMono(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
