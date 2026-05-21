import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import '../theme/app_shadows.dart';
import '../constants/arabic.dart';
import '../constants/app_constants.dart';

/// Tab data
class _Tab {
  const _Tab({required this.icon, required this.activeIcon, required this.label});
  final IconData icon;
  final IconData activeIcon;
  final String label;
}

const _tabs = [
  _Tab(icon: Icons.home_outlined,         activeIcon: Icons.home_rounded,          label: Ar.tabHome),
  _Tab(icon: Icons.grid_view_outlined,    activeIcon: Icons.grid_view_rounded,     label: Ar.tabCategories),
  _Tab(icon: Icons.search_outlined,       activeIcon: Icons.search_rounded,        label: Ar.tabSearch),
  _Tab(icon: Icons.shopping_bag_outlined, activeIcon: Icons.shopping_bag_rounded,  label: Ar.tabCart),
  _Tab(icon: Icons.person_outline,        activeIcon: Icons.person_rounded,        label: Ar.tabAccount),
];

class KarumBottomNav extends StatefulWidget {
  const KarumBottomNav({
    super.key,
    required this.activeIndex,
    required this.onTap,
    this.cartBadge = 0,
  });

  final int activeIndex;
  final ValueChanged<int> onTap;
  final int cartBadge;

  @override
  State<KarumBottomNav> createState() => _KarumBottomNavState();
}

class _KarumBottomNavState extends State<KarumBottomNav>
    with SingleTickerProviderStateMixin {
  late final AnimationController _badgeCtrl;
  late final Animation<double> _badgeScale;
  int _prevBadge = 0;

  @override
  void initState() {
    super.initState();
    _prevBadge = widget.cartBadge;
    _badgeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _badgeScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.45)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.45, end: 0.88)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.88, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 30,
      ),
    ]).animate(_badgeCtrl);
  }

  @override
  void didUpdateWidget(KarumBottomNav old) {
    super.didUpdateWidget(old);
    if (widget.cartBadge > _prevBadge) {
      _badgeCtrl.forward(from: 0);
    }
    _prevBadge = widget.cartBadge;
  }

  @override
  void dispose() {
    _badgeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppConstants.bottomNavHeight + MediaQuery.of(context).padding.bottom,
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: AppShadows.navBar,
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: AppConstants.bottomNavHeight,
          child: Row(
            children: List.generate(_tabs.length, (i) {
              return Expanded(child: _NavItem(
                tab: _tabs[i],
                active: i == widget.activeIndex,
                showBadge: i == 3, // cart is index 3
                badgeCount: i == 3 ? widget.cartBadge : 0,
                badgeScale: i == 3 ? _badgeScale : null,
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onTap(i);
                },
              ));
            }),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.tab,
    required this.active,
    required this.showBadge,
    required this.badgeCount,
    required this.onTap,
    this.badgeScale,
  });

  final _Tab tab;
  final bool active;
  final bool showBadge;
  final int badgeCount;
  final VoidCallback onTap;
  final Animation<double>? badgeScale;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Active indicator line at top
          AnimatedContainer(
            duration: Duration(milliseconds: AppConstants.pageTransMs),
            curve: Curves.easeOut,
            height: 2.5,
            width: active ? 20 : 0,
            margin: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
              color: AppColors.brand,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedSwitcher(
                duration: Duration(milliseconds: AppConstants.pressMs * 2),
                child: Icon(
                  active ? tab.activeIcon : tab.icon,
                  key: ValueKey(active),
                  size: 22,
                  color: active ? AppColors.brand : AppColors.ink4,
                ),
              ),
              if (showBadge && badgeCount > 0)
                Positioned(
                  top: -5,
                  left: 0,
                  child: _Badge(count: badgeCount, scaleAnim: badgeScale),
                ),
            ],
          ),
          const SizedBox(height: 3),
          AnimatedDefaultTextStyle(
            duration: Duration(milliseconds: AppConstants.pressMs * 2),
            style: GoogleFonts.cairo(
              fontSize: 10,
              fontWeight: active ? FontWeight.w800 : FontWeight.w500,
              color: active ? AppColors.brand : AppColors.ink4,
              height: 1,
            ),
            child: Text(tab.label),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.count, this.scaleAnim});
  final int count;
  final Animation<double>? scaleAnim;

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: AppColors.brand,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.surface, width: 1.5),
      ),
      child: Center(
        child: Text(
          count > 99 ? '٩٩+' : count.toString().replaceAllMapped(RegExp(r'[0-9]'), (m) => ['٠','١','٢','٣','٤','٥','٦','٧','٨','٩'][int.parse(m.group(0)!)]),
          style: GoogleFonts.ibmPlexMono(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            height: 1,
          ),
        ),
      ),
    );

    final anim = scaleAnim;
    if (anim == null) return badge;
    return AnimatedBuilder(
      animation: anim,
      builder: (context, child) => Transform.scale(scale: anim.value, child: child),
      child: badge,
    );
  }
}
