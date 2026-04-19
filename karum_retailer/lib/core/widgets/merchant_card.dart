import 'package:flutter/material.dart';
import '../../features/merchant/merchant_screen.dart';

class MerchantCard extends StatelessWidget {
  final String merchantId;
  final String name;
  final String bannerUrl;
  final String logoUrl;
  final double rating;

  const MerchantCard({
    super.key,
    required this.merchantId,
    required this.name,
    this.bannerUrl = '',
    this.logoUrl = '',
    this.rating = 4.5,
  });

  @override
  Widget build(BuildContext context) {
    final hasBanner = bannerUrl.isNotEmpty;
    final hasLogo = logoUrl.isNotEmpty;

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => MerchantScreen(
            merchantId: merchantId,
            merchantName: name,
            bannerUrl: bannerUrl,
            logoUrl: logoUrl,
          ),
        ));
      },
      child: Container(
        height: 200,
        margin: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFB87333),
          borderRadius: BorderRadius.circular(16),
          image: hasBanner
              ? DecorationImage(
                  image: NetworkImage(bannerUrl),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                      Colors.black.withOpacity(0.15), BlendMode.darken),
                )
              : null,
          gradient: hasBanner
              ? null
              : const LinearGradient(
                  colors: [Color(0xFFB87333), Color(0xFF7A4A1E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              offset: const Offset(0, 4),
              blurRadius: 12,
            ),
          ],
        ),
        child: Stack(
          children: [
            // Bottom blur gradient
            Positioned(
              bottom: 0, left: 0, right: 0, height: 90,
              child: Container(
                decoration: const BoxDecoration(
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Colors.black87, Colors.transparent],
                  ),
                ),
              ),
            ),
            // Rating badge
            Positioned(
              top: 12, right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.star, color: Colors.amber, size: 14),
                    const SizedBox(width: 3),
                    Text(rating.toStringAsFixed(1),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 12)),
                  ],
                ),
              ),
            ),
            // Logo badge
            if (hasLogo)
              Positioned(
                bottom: 40, right: 16,
                child: CircleAvatar(
                  radius: 20,
                  backgroundImage: NetworkImage(logoUrl),
                  backgroundColor: Colors.white,
                ),
              ),
            // Name
            Positioned(
              bottom: 12, right: hasLogo ? 68 : 16,
              child: Text(
                name,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    shadows: [Shadow(color: Colors.black, blurRadius: 4)]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
