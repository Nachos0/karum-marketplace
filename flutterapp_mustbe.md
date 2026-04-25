KĀRUM — FLUTTER UI/UX REDESIGN DIRECTIVE
For: Claude Code + UI/UX Pro Max Plugin
Target: Flutter (Riverpod, RTL, Arabic-first)

══════════════════════════════════════
PLUGIN USAGE INSTRUCTIONS
══════════════════════════════════════
1. Open Claude Code in your project root
2. Activate UI/UX Pro Max plugin
3. Paste this entire prompt into the plugin's
   "Design Brief" field
4. Set Mode: "Redesign Existing Screens"
5. Enable: RTL Preview + Dark Mode Toggle
6. Reference screenshots: attach Talabat &
   Toters screenshots from your phone for
   visual anchoring

══════════════════════════════════════
MISSION
══════════════════════════════════════
Redesign the Kārum Flutter app to feel like
a premium Iraqi consumer product — not a
business tool. Every screen must be faster,
warmer, and more delightful than WhatsApp.

══════════════════════════════════════
VISUAL DNA — NON-NEGOTIABLE
══════════════════════════════════════
Primary:    #B87333  (Basra copper)
Light:      #D4956A  (copper glow)
Dark:       #8B5A2B  (copper shadow)
Surface:    #FDF6EC  (warm white — NOT pure white)
Ink:        #1C1C1E  (charcoal)
Success:    #3A7D44
Danger:     #C0392B

Font: Cairo (headings) + Tajawal (body)
All weights: 400 regular / 700 bold only
Radius: 16px cards / 24px hero cards / 50px pills
Direction: RTL throughout — swap all paddings

Style: Glassmorphism ONLY for merchant banner
cards and flash deal overlays. Everything else
is clean flat surfaces. No gradients on UI chrome.

══════════════════════════════════════
ENGAGEMENT PATTERNS — STEAL THESE
══════════════════════════════════════
From Talabat:
- Flash deal cards: red countdown badge
  top-right, animated pulse every second
- Merchant cards: full-bleed banner image
  with gradient overlay, logo circle bottom-left
- Add-to-cart: button morphs to quantity
  stepper on tap (no separate bottom sheet
  for simple products)

From Getir:
- Product card: image dominates 65% of card
- Cart badge: spring-bounce animation on +1
- Checkout: single scroll, no step wizard
  for simple orders

From Careem:
- Order status: fullscreen timeline with
  pulsing copper dot for current step
- ETA prominent — bigger than order number

From Zid/Salla:
- Tier pricing: visual table with savings
  highlighted in green chips
- Reorder: one-tap "same as last time" CTA
  at top of merchant page

══════════════════════════════════════
SCREEN-BY-SCREEN SPECS
══════════════════════════════════════

HOME SCREEN — make it feel alive:
□ Header: frosted copper gradient, 60px tall
  "صباح الخير، [Name]" — Cairo 20px bold
  Notification bell + cart icon right side (RTL = left)
□ Search: 48px tall, warm shadow, icon inside
□ Flash deals: horizontal scroll
  Card: 200×130px, product image background,
  dark overlay, price in white, countdown bottom
  Auto-scroll every 5s (pause on touch)
□ Reorder: "🔄 حان وقت الطلب" section
  Card: 160×80px landscape, product + merchant
  Overdue items: copper left border + pulse dot
□ Merchant cards: 280×170px
  Full-bleed banner, glassmorphism strip bottom
  Merchant logo 48px circle, name + badge
□ Product rows: 150×200px portrait cards
  Image 65% height, name 2-line clip,
  price copper bold, circular + button

PRODUCT DETAIL — conversion screen:
□ Hero image: 50% of screen height
  Frosted back button top-left
  Heart toggle top-right (fills on tap + haptic)
□ Price section: white card floating over image
  (negative margin, rounded top corners)
□ Tier table: styled like a comparison table
  Active row: copper background, white text
  Savings chip: green pill badge per row
□ Quantity: large stepper (44px buttons)
  Price updates live with slide-in animation
□ "Saved X د.ع" toast: appears below stepper,
  copper accent, slides up and fades out
□ Add to cart: 56px tall, full width, copper
  Morphs to "✓ في السلة" for 1.5s then resets

CART — conversion-critical:
□ Each merchant group: rounded card, slight shadow
  Header: logo + name + min-order progress bar
  Progress bar: copper fill, shows X/50,000 د.ع
  At 100%: bar turns green + subtle confetti burst
□ Swipe to delete: reveals red delete zone
□ Checkout button: per-group, disabled + tooltip
  until min order met

CHECKOUT — speed matters:
□ Single-page layout (no wizard steps)
  All fields visible, scroll to confirm
□ Payment selector: large radio cards, not dropdown
  COD: truck icon / Credit: clock icon / Wallet: coin
□ Address: landmark-based text input
  Placeholder: "مثال: قرب مسجد الرحمن، الجزائر"
□ CTA: 60px copper button, pinned to bottom
  Slight copper glow shadow (one exception)

ORDER TRACKING — make it feel premium:
□ Full-screen timeline (no cards, no boxes)
  Vertical line, copper for completed steps
  Grey for upcoming steps
□ Current step: 20px pulsing copper circle
  Status name: Cairo 22px bold
  Timestamp: Tajawal 14px muted
□ Merchant contact: floating bottom bar
  WhatsApp button + phone button
□ "فتح نزاع": ghost button, red text, bottom

══════════════════════════════════════
MICRO-INTERACTIONS — EVERY ONE MATTERS
══════════════════════════════════════
□ Add to cart: HapticFeedback.mediumImpact()
□ Favorite toggle: scale 1→1.3→1 + color fill
□ Cart badge: spring curve on increment
□ Flash deal countdown: color shifts
  >60s: white → 30-60s: amber → <30s: red pulse
□ Order success: Lottie animation (copper checkmark)
  Confetti burst in copper + gold particles
□ Skeleton loading: shimmer direction RTL (←)
  matches reading direction
□ Page transitions: 200ms slide-in from right
  (RTL = right is "back", left is "forward")
□ Pull to refresh: copper spinner, not default

══════════════════════════════════════
RTL CHECKLIST — VERIFY EVERY SCREEN
══════════════════════════════════════
□ All padding: left/right swapped
□ All icons with direction (arrows, chevrons):
  mirrored with Directionality.RTL
□ Text alignment: right for Arabic
□ List items: leading icon on RIGHT side
□ Swipe-to-delete: swipe RIGHT to reveal
□ Progress bars: fill from RIGHT to LEFT
□ Shimmer direction: right to left
□ Horizontal scrolls: start from RIGHT

══════════════════════════════════════
ACCESSIBILITY & PERFORMANCE
══════════════════════════════════════
□ Minimum touch target: 44×44px
□ All Arabic strings in constants file —
  never hardcoded in widgets
□ Const constructors on all stateless widgets
□ No setState except AnimationController
□ Image loading: cached_network_image with
  shimmer placeholder
□ App must feel instant: skeleton loading
  before ANY network response arrives
□ Error state: Arabic message + retry button
  every single screen, no exceptions