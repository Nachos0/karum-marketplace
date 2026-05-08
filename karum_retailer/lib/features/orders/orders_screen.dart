import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/api_service.dart';
import '../../core/models/order_model.dart';
import '../../core/widgets/karum_widgets.dart';
import '../../constants/app_strings.dart';
import 'order_detail_screen.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  List<OrderModel> _orders = [];
  bool _loading = true;
  String? _error;
  String? _activeFilter;

  static const _tabs = ['الكل', 'جارية', 'مكتملة', 'ملغية'];
  static const _filters = [null, 'Pending,Accepted,Preparing,OutForDelivery', 'Delivered', 'Cancelled'];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _tabs.length, vsync: this);
    _tabCtrl.addListener(() {
      if (!_tabCtrl.indexIsChanging) {
        setState(() => _activeFilter = _filters[_tabCtrl.index]);
        _load();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() { _loading = true; _error = null; });
    try {
      final raw = await ApiService.getMyOrders(status: _activeFilter?.split(',').first);
      if (!mounted) return;
      final orders = (raw as List).map((j) => OrderModel.fromJson(j as Map<String, dynamic>)).toList();
      final filtered = _activeFilter == null ? orders : orders.where((o) {
        return _activeFilter!.split(',').contains(o.status);
      }).toList();
      setState(() { _orders = filtered; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final statsAsync = ref.watch(orderStatsProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // App bar row
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text('الطلبات',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh, color: AppColors.textSec),
                    onPressed: _load,
                  ),
                ],
              ),
            ),

            // Stats row
            statsAsync.when(
              data: (stats) => _StatsRow(stats: stats),
              loading: () => const _StatsRowShimmer(),
              error: (_, __) => const SizedBox.shrink(),
            ),

            // Tab bar
            TabBar(
              controller: _tabCtrl,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              labelPadding: const EdgeInsets.symmetric(horizontal: 16),
              indicatorSize: TabBarIndicatorSize.label,
              indicator: const UnderlineTabIndicator(
                borderSide: BorderSide(color: AppColors.primary, width: 3),
                borderRadius: BorderRadius.all(Radius.circular(2)),
              ),
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSec,
              labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              unselectedLabelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              tabs: _tabs.map((t) => Tab(text: t)).toList(),
            ),
            const Divider(height: 1, color: AppColors.border),

            // Body
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                color: AppColors.primary,
                backgroundColor: AppColors.surface,
                child: _buildBody(lang),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(String lang) {
    if (_loading) {
      return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 4,
        itemBuilder: (_, i) => const _OrderCardShimmer(),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: AppColors.error, size: 40),
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSec)),
            const SizedBox(height: 16),
            TextButton(onPressed: _load, child: const Text('إعادة المحاولة')),
          ],
        ),
      );
    }

    if (_orders.isEmpty) {
      return _EmptyState(tabIndex: _tabCtrl.index);
    }

    // Group by time
    final groups = _groupOrders(_orders);

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 100),
      itemCount: groups.length,
      itemBuilder: (ctx, i) {
        final group = groups[i];
        if (group is String) {
          return _GroupHeader(label: group);
        }
        final order = group as OrderModel;
        return _SwipeableOrderCard(
          order: order,
          onTap: () => _openDetail(order),
          onReorder: () => _reorder(order),
        );
      },
    );
  }

  List<dynamic> _groupOrders(List<OrderModel> orders) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final weekStart = todayStart.subtract(Duration(days: now.weekday - 1));
    final monthStart = DateTime(now.year, now.month, 1);

    final groups = <dynamic>[];
    String? lastLabel;

    for (final order in orders) {
      final date = order.orderDate;
      String label;
      if (date.isAfter(todayStart)) {
        label = 'اليوم';
      } else if (date.isAfter(weekStart)) {
        label = 'هذا الأسبوع';
      } else if (date.isAfter(monthStart)) {
        label = 'هذا الشهر';
      } else {
        label = 'أقدم';
      }
      if (label != lastLabel) {
        groups.add(label);
        lastLabel = label;
      }
      groups.add(order);
    }
    return groups;
  }

  void _openDetail(OrderModel order) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, animation, __) => OrderDetailScreen(orderId: order.id, order: order),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0.05, 0), end: Offset.zero)
                .animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
            child: child,
          ),
        ),
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  void _reorder(OrderModel order) {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تصفح ${order.merchantName ?? 'التاجر'} لإضافة المنتجات'),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

// ── Stats Row ──────────────────────────────────────────────────────────────────
class _StatsRow extends StatelessWidget {
  final Map<String, dynamic> stats;
  const _StatsRow({required this.stats});

  @override
  Widget build(BuildContext context) {
    final total = stats['totalOrders'] as int? ?? 0;
    final month = stats['thisMonthOrders'] as int? ?? 0;
    final savings = (stats['totalSavingsIQD'] as num?)?.toDouble() ?? 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          _StatMini(label: 'إجمالي الطلبات', value: '$total'),
          const SizedBox(width: 8),
          _StatMini(label: 'هذا الشهر', value: '$month'),
          const SizedBox(width: 8),
          _StatMini(label: 'وفرت', value: fmtIQD(savings), isHighlight: true),
        ],
      ),
    );
  }
}

class _StatMini extends StatelessWidget {
  final String label, value;
  final bool isHighlight;
  const _StatMini({required this.label, required this.value, this.isHighlight = false});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.07), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
              style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w800,
                color: isHighlight ? AppColors.primary : AppColors.text,
              ),
              maxLines: 1, overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSec)),
          ],
        ),
      ),
    );
  }
}

class _StatsRowShimmer extends StatelessWidget {
  const _StatsRowShimmer();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
    child: Row(children: List.generate(3, (_) => Expanded(
      child: Container(
        height: 56, margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(12)),
      ),
    ))),
  );
}

// ── Group Header ───────────────────────────────────────────────────────────────
class _GroupHeader extends StatelessWidget {
  final String label;
  const _GroupHeader({required this.label});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.primaryPale,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
        ),
      ],
    ),
  );
}

// ── Swipeable Order Card ───────────────────────────────────────────────────────
class _SwipeableOrderCard extends StatefulWidget {
  final OrderModel order;
  final VoidCallback onTap;
  final VoidCallback onReorder;

  const _SwipeableOrderCard({required this.order, required this.onTap, required this.onReorder});

  @override
  State<_SwipeableOrderCard> createState() => _SwipeableOrderCardState();
}

class _SwipeableOrderCardState extends State<_SwipeableOrderCard> with SingleTickerProviderStateMixin {
  late final AnimationController _enterCtrl;
  late final Animation<double> _enterFade;
  late final Animation<double> _enterScale;

  @override
  void initState() {
    super.initState();
    _enterCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
    _enterFade = CurvedAnimation(parent: _enterCtrl, curve: Curves.easeOut);
    _enterScale = Tween<double>(begin: 0.97, end: 1.0)
        .animate(CurvedAnimation(parent: _enterCtrl, curve: Curves.easeOut));
    _enterCtrl.forward();
  }

  @override
  void dispose() { _enterCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _enterFade,
      child: ScaleTransition(
        scale: _enterScale,
        child: Dismissible(
          key: Key(widget.order.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            padding: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.replay, color: Colors.white, size: 24),
                SizedBox(height: 4),
                Text('كرر الطلب', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          confirmDismiss: (_) async {
            HapticFeedback.mediumImpact();
            widget.onReorder();
            return false;
          },
          child: _OrderCard(order: widget.order, onTap: widget.onTap, onReorder: widget.onReorder),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final OrderModel order;
  final VoidCallback onTap;
  final VoidCallback onReorder;

  const _OrderCard({required this.order, required this.onTap, required this.onReorder});

  @override
  Widget build(BuildContext context) {
    final statusInfo = _statusInfo(order.status);
    final timeAgo = _timeAgo(order.orderDate);
    final imageUrl = order.orderItems.isNotEmpty ? order.orderItems.first.imageUrl : null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.08), blurRadius: 16, offset: const Offset(0, 4))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Background image + overlay header
            SizedBox(
              height: 80,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (imageUrl != null && imageUrl.isNotEmpty)
                    Image.network(imageUrl, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(color: AppColors.primaryPale))
                  else
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.primary, AppColors.primaryLight],
                          begin: Alignment.topLeft, end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter, end: Alignment.bottomCenter,
                        colors: [Colors.black.withOpacity(0.55), Colors.black.withOpacity(0.2)],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        // Merchant logo
                        Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4)],
                          ),
                          child: (order.merchantLogoUrl != null && order.merchantLogoUrl!.isNotEmpty)
                              ? ClipOval(child: Image.network(order.merchantLogoUrl!, fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => _merchantInitial()))
                              : _merchantInitial(),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                order.merchantName ?? 'تاجر',
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                              ),
                              Text(timeAgo, style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.8))),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: statusInfo.color.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(statusInfo.label,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Card body
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${order.orderItems.length} منتج',
                        style: const TextStyle(fontSize: 13, color: AppColors.textSec)),
                      Text(fmtIQD(order.finalTotalIQD),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(order.orderNumber,
                        style: const TextStyle(fontSize: 11, color: AppColors.textTer)),
                      _actionButton(context),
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

  Widget _merchantInitial() {
    final name = order.merchantName ?? '';
    return Center(
      child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'م',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.primary)),
    );
  }

  Widget _actionButton(BuildContext context) {
    if (order.status == 'Pending' || order.status == 'Accepted' || order.status == 'Preparing' || order.status == 'OutForDelivery') {
      return _SmallButton(label: 'تتبع', color: AppColors.amber, onTap: onTap);
    } else if (order.status == 'Delivered') {
      return _SmallButton(label: 'كرر الطلب', color: AppColors.primary, onTap: onReorder);
    } else if (order.status == 'Cancelled') {
      return _SmallButton(label: 'اطلب مجدداً', color: AppColors.textSec, onTap: onReorder);
    }
    return const SizedBox.shrink();
  }

  _StatusInfo _statusInfo(String status) {
    switch (status) {
      case 'Delivered': return _StatusInfo('مكتملة', AppColors.success);
      case 'OutForDelivery': return _StatusInfo('في الطريق', AppColors.amber);
      case 'Preparing': return _StatusInfo('قيد التجهيز', AppColors.blue);
      case 'Accepted': return _StatusInfo('تم القبول', AppColors.blue);
      case 'Cancelled': return _StatusInfo('ملغية', AppColors.error);
      case 'Disputed': return _StatusInfo('نزاع', AppColors.error);
      default: return _StatusInfo('جارية', AppColors.amber);
    }
  }

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
    if (diff.inDays == 1) return 'أمس';
    if (diff.inDays < 7) return 'منذ ${diff.inDays} أيام';
    if (diff.inDays < 30) return 'منذ ${(diff.inDays / 7).floor()} أسابيع';
    return 'منذ ${(diff.inDays / 30).floor()} شهر';
  }
}

class _StatusInfo {
  final String label;
  final Color color;
  const _StatusInfo(this.label, this.color);
}

class _SmallButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _SmallButton({required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
    ),
  );
}

// ── Empty State ────────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final int tabIndex;
  const _EmptyState({required this.tabIndex});

  @override
  Widget build(BuildContext context) {
    final messages = [
      ('لا توجد طلبات بعد', '📦', true),
      ('لا توجد طلبات جارية ✓', '✅', false),
      ('لا توجد طلبات مكتملة بعد', '📋', true),
      ('لا توجد طلبات ملغية ✓', '✅', false),
    ];
    final msg = messages[tabIndex.clamp(0, messages.length - 1)];

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(msg.$2, style: const TextStyle(fontSize: 56)),
          const SizedBox(height: 16),
          Text(msg.$1, style: const TextStyle(fontSize: 15, color: AppColors.textSec, fontWeight: FontWeight.w600)),
          if (msg.$3) ...[
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {},
              child: const Text('ابدأ تسوقك الآن'),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Order Card Shimmer ─────────────────────────────────────────────────────────
class _OrderCardShimmer extends StatelessWidget {
  const _OrderCardShimmer();
  @override
  Widget build(BuildContext context) => Container(
    height: 160, margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(16)),
  );
}

