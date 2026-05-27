import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme.dart';

class KarumBottomNav extends StatelessWidget {
  final String location;
  final int cartCount;

  const KarumBottomNav({
    super.key,
    required this.location,
    required this.cartCount,
  });

  @override
  Widget build(BuildContext context) {
    final tabs = [
      _Tab(
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: 'الرئيسية',
        path: '/home',
      ),
      _Tab(
        icon: Icons.grid_view_outlined,
        activeIcon: Icons.grid_view_rounded,
        label: 'الفئات',
        path: '/categories',
      ),
      _Tab(icon: Icons.search_rounded, label: 'بحث', path: '/search'),
      _Tab(
        icon: Icons.shopping_cart_outlined,
        activeIcon: Icons.shopping_cart_rounded,
        label: 'السلة',
        path: '/cart',
        badge: cartCount,
      ),
      _Tab(
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        label: 'حسابي',
        path: '/account',
      ),
    ];

    return Container(
      height: 78,
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(top: BorderSide(color: AppTheme.line)),
        boxShadow: [
          BoxShadow(
            color: Color(0x121B294B),
            blurRadius: 12,
            offset: Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(
        AppTheme.spaceSm,
        AppTheme.spaceXs,
        AppTheme.spaceSm,
        AppTheme.spaceLg,
      ),
      child: Row(
        children: tabs.map((tab) {
          final isActive = location.startsWith(tab.path);
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (!isActive) context.go(tab.path);
              },
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  if (isActive)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 2.5,
                        margin: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spaceXl,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.brand,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: AppTheme.spaceXs),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Icon(
                            isActive ? (tab.activeIcon ?? tab.icon) : tab.icon,
                            size: 21,
                            color: isActive ? AppTheme.brand : AppTheme.ink3,
                          ),
                          if (tab.badge != null && tab.badge! > 0)
                            Positioned(
                              top: -5,
                              right: -9,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppTheme.spaceXs,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.brand,
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.radiusSm,
                                  ),
                                  border: Border.all(
                                    color: AppTheme.surface,
                                    width: 2,
                                  ),
                                ),
                                child: Text(
                                  arnFormat(tab.badge!),
                                  style: AppTheme.mono(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        tab.label,
                        style: AppTheme.cairo(
                          fontSize: 10,
                          fontWeight: isActive
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isActive ? AppTheme.brand : AppTheme.ink3,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _Tab {
  final IconData icon;
  final IconData? activeIcon;
  final String label;
  final String path;
  final int? badge;

  const _Tab({
    required this.icon,
    this.activeIcon,
    required this.label,
    required this.path,
    this.badge,
  });
}
