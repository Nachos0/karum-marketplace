// Non-string, non-color constants.
abstract final class AppConstants {
  // ── Animation durations (ms) ──────────────────────────────────
  static const int pressMs        = 80;
  static const int pageTransMs    = 250;
  static const int staggerMs      = 40;   // per list item
  static const int shimmerMs      = 1600;
  static const int pulseMs        = 2000;
  static const int cartBounceMs   = 300;
  static const int addMorphMs     = 1500;

  // ── Carousel ──────────────────────────────────────────────────
  static const int carouselAutoplayMs = 5000;

  // ── Confirm order countdown ───────────────────────────────────
  static const int confirmCountdownSec  = 15;
  static const int confirmCoralThreshold = 5; // seconds ≤ this → coral

  // ── OTP ───────────────────────────────────────────────────────
  static const int otpDigits       = 4;
  static const int otpResendSec    = 45;
  static const int otpLength       = 4;

  // ── Search ────────────────────────────────────────────────────
  static const int searchDebounceMs = 400;
  static const int recentSearchMax  = 5;

  // ── Cart ──────────────────────────────────────────────────────
  static const double taxRate       = 0.05;   // 5%

  // ── Points ────────────────────────────────────────────────────
  static const int pointsPerOrder   = 100;    // per 50,000 IQD
  static const int pointsThreshold  = 50000;  // IQD spend per earn

  // ── Referral ──────────────────────────────────────────────────
  static const int referralRewardIQD = 10000;

  // ── Pagination ────────────────────────────────────────────────
  static const int pageSize         = 20;

  // ── Flash deals countdown start (seconds) ────────────────────
  static const int flashDealInitialSec = 8 * 3600 + 24 * 60 + 12;

  // ── Category strip ────────────────────────────────────────────
  static const double categoryPillWidth = 68;
  static const int    categoryRows      = 2;

  // ── Bottom nav height ─────────────────────────────────────────
  static const double bottomNavHeight = 78;

  // ── Active-order progress simulation step ─────────────────────
  static const double progressStep = 0.002;
  static const int    progressIntervalMs = 800;
}
