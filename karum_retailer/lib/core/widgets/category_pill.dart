import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import 'press_scale.dart';

class CategoryPill extends StatelessWidget {
  const CategoryPill({
    super.key,
    required this.id,
    required this.name,
    required this.fgColor,
    required this.tintColor,
    this.emoji,
    this.isActive = false,
    this.onTap,
  });

  final String id;
  final String name;
  final Color fgColor;
  final Color tintColor;
  final String? emoji;
  final bool isActive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: AnimatedScale(
        scale: isActive ? 1.04 : 1.0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        child: SizedBox(
          width: 68,
          child: Stack(
            alignment: Alignment.bottomCenter,
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Icon box
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: isActive ? fgColor : tintColor,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: isActive
                            ? [
                                BoxShadow(
                                  color: fgColor.withValues(alpha: 0.4),
                                  blurRadius: 18,
                                  offset: const Offset(0, 8),
                                  spreadRadius: -6,
                                )
                              ]
                            : null,
                      ),
                      child: Center(
                        child: Text(
                          emoji ?? '📦',
                          style: const TextStyle(fontSize: 22),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Label
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 250),
                      style: GoogleFonts.cairo(
                        fontSize: 9,
                        fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                        color: isActive ? fgColor : AppColors.ink3,
                        height: 1.15,
                      ),
                      child: Text(
                        name,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              // Active dot
              if (isActive)
                Positioned(
                  bottom: -3,
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: fgColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
