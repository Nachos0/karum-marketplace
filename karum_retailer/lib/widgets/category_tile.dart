import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../data/models.dart';
import '../theme.dart';
import 'cat_icon.dart';
import 'pressable.dart';

class CategoryTile extends StatelessWidget {
  final Category cat;
  final bool large;

  const CategoryTile({super.key, required this.cat, this.large = false});

  @override
  Widget build(BuildContext context) {
    final size = large ? 90.0 : 72.0;
    final iconSize = large ? 52.0 : 42.0;
    final radius = large ? 22.0 : 18.0;

    return Pressable(
      onTap: () => context.push('/categories', extra: {'catId': cat.id}),
      child: SizedBox(
        width: large ? null : size,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(radius),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.07),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Center(
                child: CatIcon(catId: cat.id, size: iconSize, fg: cat.fg),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              cat.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: AppTheme.cairo(
                fontSize: large ? 12 : 11,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
                height: 1.2,
              ),
            ),
            if (large) ...[
              const SizedBox(height: 2),
              Text(
                '${arnFormat(cat.count)} منتج',
                style: AppTheme.mono(fontSize: 10, color: AppTheme.ink3),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
