import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../core/constants/arabic.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/network/api_client.dart';
import '../../core/widgets/widgets.dart';
import '../home/home_providers.dart';

final _merchantsListProvider = FutureProvider<List<MerchantItem>>((ref) async {
  final res = await apiGet(ApiEndpoints.merchants, params: {'pageSize': '40'});
  final list = res['data'] as List? ?? [];
  return list.map((e) => MerchantItem.fromJson(e as Map<String, dynamic>)).toList();
});

class MerchantsScreen extends ConsumerWidget {
  const MerchantsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_merchantsListProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        centerTitle: false,
        leading: PressScale(
          onTap: () => Navigator.of(context).pop(),
          child: const Icon(Icons.arrow_forward_ios_rounded,
              color: AppColors.ink, size: 18),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(Ar.premierMerchants, style: AppTypography.h1),
            Text(Ar.premierSub, style: AppTypography.metaXs),
          ],
        ),
      ),
      body: async.when(
        loading: () => ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.screenH),
          itemCount: 5,
          separatorBuilder: (_, i) => const SizedBox(height: AppSpacing.cardGap),
          itemBuilder: (_, i) => KarumShimmer(
            width: double.infinity,
            height: 88,
            borderRadius: AppRadius.card,
          ),
        ),
        error: (e, st) => AppErrorState(
          message: Ar.networkErrorSub,
          onRetry: () => ref.invalidate(_merchantsListProvider),
        ),
        data: (merchants) => merchants.isEmpty
            ? const AppEmptyState(
                emoji: '🏪',
                title: Ar.premierMerchants,
                subtitle: Ar.premierSub,
              )
            : ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.screenH),
                itemCount: merchants.length,
                separatorBuilder: (_, i) =>
                    const SizedBox(height: AppSpacing.cardGap),
                itemBuilder: (_, i) => FadeInItem(
                  index: i,
                  child: _MerchantCard(merchant: merchants[i]),
                ),
              ),
      ),
    );
  }
}

class _MerchantCard extends StatelessWidget {
  const _MerchantCard({required this.merchant});
  final MerchantItem merchant;

  Color get _tint {
    try {
      final hex = merchant.tintHex?.replaceAll('#', '') ?? '';
      if (hex.isEmpty) return AppColors.surface;
      final base = Color(int.parse('FF$hex', radix: 16));
      return Color.alphaBlend(base.withValues(alpha: 0.08), AppColors.surface);
    } catch (_) {
      return AppColors.surface;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () => Navigator.of(context).pushNamed(
        '/merchant',
        arguments: {'merchantId': merchant.id},
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md12),
        decoration: BoxDecoration(
          color: _tint,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            MerchantLogo(
              logoUrl: merchant.logoUrl,
              name: merchant.name,
              size: 52,
              radius: 14,
            ),
            const SizedBox(width: AppSpacing.md12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          merchant.name,
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                            height: 1.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (merchant.isPremier) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.amber,
                            borderRadius:
                                BorderRadius.circular(AppRadius.badge),
                          ),
                          child: Text(
                            Ar.premierBadge,
                            style: GoogleFonts.ibmPlexMono(
                              fontSize: 7,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ] else if (merchant.isVerified) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.verified_rounded,
                            size: 14, color: AppColors.brand),
                      ],
                    ],
                  ),
                  if (merchant.tags.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      merchant.tags.take(3).join(' · '),
                      style: AppTypography.metaXs,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          size: 11, color: AppColors.amber),
                      const SizedBox(width: 2),
                      Text(
                        MoneyFormatter.arn(
                            merchant.rating.toStringAsFixed(1)),
                        style: GoogleFonts.ibmPlexMono(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink2,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.access_time_rounded,
                          size: 11, color: AppColors.ink4),
                      const SizedBox(width: 2),
                      Text(
                        merchant.deliveryLabel,
                        style: GoogleFonts.ibmPlexMono(
                          fontSize: 10,
                          color: AppColors.ink3,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${Ar.minOrderLabel}: ${MoneyFormatter.fmtIQDShort(merchant.minOrderIQD)}',
                        style: AppTypography.metaXs,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_ios_rounded,
                size: 12, color: AppColors.ink4),
          ],
        ),
      ),
    );
  }
}
