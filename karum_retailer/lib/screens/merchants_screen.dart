import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/models.dart';
import '../providers/api_providers.dart';
import '../theme.dart';
import '../widgets/merchant_card.dart';

class MerchantsScreen extends ConsumerStatefulWidget {
  const MerchantsScreen({super.key});

  @override
  ConsumerState<MerchantsScreen> createState() => _MerchantsScreenState();
}

class _MerchantsScreenState extends ConsumerState<MerchantsScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final merchantsAsync = ref.watch(merchantsProvider);
    final List<Merchant>? apiMerchants = merchantsAsync.valueOrNull
        ?.map((m) => m.toMerchant())
        .toList();
    final allMerchants = apiMerchants ?? <Merchant>[];
    final cities = <String>{
      'all',
      ...allMerchants
          .map((m) => m.city.split('،').last.trim())
          .where((c) => c.isNotEmpty),
    }.toList();
    final activeFilter = cities.contains(_filter) ? _filter : 'all';
    final list = activeFilter == 'all'
        ? allMerchants
        : allMerchants.where((m) => m.city.contains(activeFilter)).toList();

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              color: AppTheme.bg,
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        border: Border.all(color: AppTheme.line),
                        borderRadius: BorderRadius.circular(36 / 2.7),
                      ),
                      child: const Icon(
                        Icons.arrow_forward,
                        size: 16,
                        color: AppTheme.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'الموزّعون',
                          style: AppTheme.cairo(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                        Text(
                          '${arnFormat(allMerchants.length)} موزّعون موثّقون',
                          style: AppTheme.cairo(
                            fontSize: 10.5,
                            color: AppTheme.ink3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // City filter chips
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                itemCount: cities.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (context, i) {
                  final c = cities[i];
                  final isActive = activeFilter == c;
                  return GestureDetector(
                    onTap: () => setState(() => _filter = c),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isActive ? AppTheme.ink : AppTheme.surface,
                        border: Border.all(
                          color: isActive ? AppTheme.ink : AppTheme.line,
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        c == 'all'
                            ? 'الكل · ${arnFormat(allMerchants.length)}'
                            : c,
                        style: AppTheme.cairo(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: isActive ? Colors.white : AppTheme.ink2,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Merchants list
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) => MerchantCard(merchant: list[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
