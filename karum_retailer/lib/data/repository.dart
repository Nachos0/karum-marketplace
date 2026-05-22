import 'package:flutter/material.dart';
import 'models.dart';

const List<Category> CATS = [
  Category(id: 'rice',   name: 'حبوب وأرز',       emoji: '🍚', tint: Color(0xFFF3E0D2), fg: Color(0xFFB85A2C), count: 142),
  Category(id: 'oil',    name: 'زيوت وسمن',        emoji: '🫒', tint: Color(0xFFE8EDD9), fg: Color(0xFF6B7C3C), count: 84),
  Category(id: 'cans',   name: 'معلبات',           emoji: '🥫', tint: Color(0xFFF1D6D3), fg: Color(0xFFA4221E), count: 96),
  Category(id: 'dairy',  name: 'ألبان وأجبان',     emoji: '🥛', tint: Color(0xFFDDE7FA), fg: Color(0xFF1F5FCF), count: 118),
  Category(id: 'tea',    name: 'شاي وقهوة',        emoji: '☕', tint: Color(0xFFE8D8C0), fg: Color(0xFF7A4A1A), count: 72),
  Category(id: 'sugar',  name: 'سكر وملح',         emoji: '🧂', tint: Color(0xFFF4E4C8), fg: Color(0xFFA6691A), count: 48),
  Category(id: 'clean',  name: 'منظفات',           emoji: '🧴', tint: Color(0xFFDCEDE2), fg: Color(0xFF177348), count: 104),
  Category(id: 'drinks', name: 'مشروبات',          emoji: '🥤', tint: Color(0xFFFBEFE3), fg: Color(0xFFB85A2C), count: 156),
  Category(id: 'snacks', name: 'وجبات خفيفة',      emoji: '🍫', tint: Color(0xFFEFD9CB), fg: Color(0xFF6B3A1A), count: 88),
  Category(id: 'baby',   name: 'مستلزمات الأطفال', emoji: '🍼', tint: Color(0xFFF1DDE8), fg: Color(0xFFA6286B), count: 54),
  Category(id: 'spice',  name: 'بهارات وتوابل',    emoji: '🌶️', tint: Color(0xFFF4D9D3), fg: Color(0xFF9A2A1E), count: 67),
  Category(id: 'paper',  name: 'ورقيات',           emoji: '🧻', tint: Color(0xFFEBE4D2), fg: Color(0xFF7A6A45), count: 38),
];

const List<Merchant> MERCHANTS = [
  Merchant(
    id: 'rashid', name: 'سبر الرشيد للتجارة', short: 'سبر الرشيد',
    initial: 'س', city: 'الكرادة، بغداد',
    rating: 4.8, reviews: 1240,
    delivery: '٢٤–٤٨ ساعة', minOrder: 75000,
    tags: ['أرز', 'زيت', 'سكر', 'معلبات'],
    verified: true, premier: true,
    deliveryFee: 0, freeDeliveryAt: 150000,
    color: Color(0xFFB85A2C),
  ),
  Merchant(
    id: 'najaf', name: 'مخازن النجف الكبرى', short: 'مخازن النجف',
    initial: 'م', city: 'النجف الأشرف',
    rating: 4.7, reviews: 982,
    delivery: '٤٨ ساعة', minOrder: 100000,
    tags: ['معلبات', 'توابل', 'بهارات'],
    verified: true, premier: false,
    deliveryFee: 5000, freeDeliveryAt: 200000,
    color: Color(0xFF177348),
  ),
  Merchant(
    id: 'basra', name: 'تموين البصرة المتحد', short: 'تموين البصرة',
    initial: 'ت', city: 'العشار، البصرة',
    rating: 4.6, reviews: 743,
    delivery: '٤٨–٧٢ ساعة', minOrder: 50000,
    tags: ['سكر', 'طحين', 'ألبان'],
    verified: true, premier: false,
    deliveryFee: 7500, freeDeliveryAt: 175000,
    color: Color(0xFF1F5FCF),
  ),
  Merchant(
    id: 'erbil', name: 'مطاحن أربيل المركزية', short: 'مطاحن أربيل',
    initial: 'أ', city: 'عينكاوة، أربيل',
    rating: 4.9, reviews: 512,
    delivery: '٧٢ ساعة', minOrder: 60000,
    tags: ['طحين', 'برغل', 'حبوب'],
    verified: true, premier: true,
    deliveryFee: 5000, freeDeliveryAt: 150000,
    color: Color(0xFFA6691A),
  ),
  Merchant(
    id: 'karbala', name: 'كربلاء للتوزيع', short: 'كربلاء للتوزيع',
    initial: 'ك', city: 'كربلاء المقدسة',
    rating: 4.5, reviews: 421,
    delivery: '٤٨ ساعة', minOrder: 80000,
    tags: ['منظفات', 'ورقيات', 'مشروبات'],
    verified: true, premier: false,
    deliveryFee: 4000, freeDeliveryAt: 160000,
    color: Color(0xFF9A4A21),
  ),
  Merchant(
    id: 'mosul', name: 'تجارة الموصل', short: 'تجارة الموصل',
    initial: 'ج', city: 'الجامعة، الموصل',
    rating: 4.4, reviews: 298,
    delivery: '٤٨–٧٢ ساعة', minOrder: 90000,
    tags: ['زيت', 'معلبات', 'بهارات'],
    verified: true, premier: false,
    deliveryFee: 6000, freeDeliveryAt: 180000,
    color: Color(0xFF7A3818),
  ),
];

const List<Product> PRODUCTS = [
  Product(
    id: 'p1', name: 'أرز بسمتي هندي ١١٢١ — ٢٠ كغم', brand: 'الوادي',
    cat: 'rice', merchant: 'rashid', unit: 'كيس', emoji: '🍚',
    price: 42000, was: 47500, discount: 12, stock: 240, hot: true, rating: 4.8,
    desc: 'أرز بسمتي فاخر طويل الحبة، منشأ الهند. مناسب للبيع بالقطعة أو الجملة.',
    sku: 'RIC-IND-20',
    tiers: [
      PriceTier(qty: '١–٤', price: 42000),
      PriceTier(qty: '٥–١٩', price: 39500, best: true),
      PriceTier(qty: '+٢٠', price: 37200),
    ],
  ),
  Product(
    id: 'p2', name: 'أرز عنبر عراقي درجة أولى — ١٠ كغم', brand: 'عنبر النجف',
    cat: 'rice', merchant: 'najaf', unit: 'كيس', emoji: '🍚',
    price: 28500, stock: 180, rating: 4.7,
    desc: 'أرز عنبر عراقي أصلي من حقول النجف.', sku: 'RIC-NJF-10',
    tiers: [
      PriceTier(qty: '١–٤', price: 28500),
      PriceTier(qty: '+٥', price: 26800, best: true),
    ],
  ),
  Product(
    id: 'p3', name: 'زيت دوار الشمس ٥ لتر × ٤', brand: 'الحبيب',
    cat: 'oil', merchant: 'rashid', unit: 'كرتون', emoji: '🫒',
    price: 18500, was: 21000, discount: 12, stock: 96, hot: true, rating: 4.6,
    desc: 'زيت دوار الشمس نقي، كرتون ٤ علب × ٥ لتر.', sku: 'OIL-SUN-5L',
    tiers: [
      PriceTier(qty: '١–٩', price: 18500),
      PriceTier(qty: '+١٠', price: 17000, best: true),
    ],
  ),
  Product(
    id: 'p4', name: 'معجون طماطم ٤٠٠غ × ٢٤', brand: 'الزعيم',
    cat: 'cans', merchant: 'najaf', unit: 'كرتون', emoji: '🍅',
    price: 14200, stock: 60, isNew: true, rating: 4.5,
    desc: 'معجون طماطم مركّز، كرتون ٢٤ علبة.', sku: 'CAN-TOM-24',
    tiers: [
      PriceTier(qty: '١–٤', price: 14200),
      PriceTier(qty: '+٥', price: 13000, best: true),
    ],
  ),
  Product(
    id: 'p5', name: 'سكر أبيض مكرر — ٥٠ كغم', brand: 'كريستال',
    cat: 'sugar', merchant: 'basra', unit: 'كيس', emoji: '🍬',
    price: 72000, stock: 120, rating: 4.7,
    desc: 'سكر أبيض مكرر درجة أولى، كيس ٥٠ كغم.', sku: 'SUG-WHT-50',
    tiers: [
      PriceTier(qty: '١–٤', price: 72000),
      PriceTier(qty: '+٥', price: 68000, best: true),
    ],
  ),
  Product(
    id: 'p6', name: 'طحين فاخر — ٥٠ كغم', brand: 'أبو الفلاح',
    cat: 'rice', merchant: 'erbil', unit: 'كيس', emoji: '🌾',
    price: 48000, was: 52000, discount: 8, stock: 200, rating: 4.9,
    desc: 'طحين قمح فاخر للخبز والمعجنات.', sku: 'FLR-FXR-50',
    tiers: [
      PriceTier(qty: '١–٩', price: 48000),
      PriceTier(qty: '+١٠', price: 45000, best: true),
    ],
  ),
  Product(
    id: 'p7', name: 'شاي السيلان أحمر — ٤٥٠غ × ١٢', brand: 'شاي الكيتلي',
    cat: 'tea', merchant: 'rashid', unit: 'كرتون', emoji: '☕',
    price: 38000, stock: 72, hot: true, rating: 4.8,
    desc: 'شاي سيلاني أحمر فاخر، كرتون ١٢ علبة.', sku: 'TEA-SIL-12',
    tiers: [
      PriceTier(qty: '١–٤', price: 38000),
      PriceTier(qty: '+٥', price: 35500, best: true),
    ],
  ),
  Product(
    id: 'p8', name: 'حليب مجفف كامل الدسم ٢٫٢٥ كغم × ٦', brand: 'نيدو',
    cat: 'dairy', merchant: 'basra', unit: 'كرتون', emoji: '🥛',
    price: 96000, stock: 48, rating: 4.9,
    desc: 'حليب مجفف كامل الدسم.', sku: 'MLK-PWD-225',
    tiers: [
      PriceTier(qty: '١–٤', price: 96000),
      PriceTier(qty: '+٥', price: 91000, best: true),
    ],
  ),
  Product(
    id: 'p9', name: 'مسحوق غسيل ٥ كغم × ٤', brand: 'أرييل',
    cat: 'clean', merchant: 'karbala', unit: 'كرتون', emoji: '🧴',
    price: 54000, was: 60000, discount: 10, stock: 84, rating: 4.7,
    desc: 'مسحوق غسيل عالي الجودة.', sku: 'CLN-PWD-5KG',
    tiers: [
      PriceTier(qty: '١–٤', price: 54000),
      PriceTier(qty: '+٥', price: 50000, best: true),
    ],
  ),
  Product(
    id: 'p10', name: 'مياه معدنية ١٫٥ لتر × ٦', brand: 'صافي',
    cat: 'drinks', merchant: 'karbala', unit: 'كرتون', emoji: '💧',
    price: 4500, stock: 540, rating: 4.6,
    desc: 'مياه معدنية طبيعية معبأة.', sku: 'WTR-15L-6',
    tiers: [
      PriceTier(qty: '١–٩', price: 4500),
      PriceTier(qty: '+١٠', price: 4200, best: true),
    ],
  ),
  Product(
    id: 'p11', name: 'قهوة عربية مطحونة ٢٥٠غ × ٢٠', brand: 'الحرمين',
    cat: 'tea', merchant: 'najaf', unit: 'كرتون', emoji: '☕',
    price: 62000, stock: 42, hot: true, rating: 4.8,
    desc: 'قهوة عربية مطحونة بالهيل.', sku: 'COF-ARB-250',
    tiers: [
      PriceTier(qty: '١–٤', price: 62000),
      PriceTier(qty: '+٥', price: 58000, best: true),
    ],
  ),
  Product(
    id: 'p12', name: 'شيبس بطاطا متنوّع ١٥غ × ٣٠', brand: 'لايز',
    cat: 'snacks', merchant: 'rashid', unit: 'كرتون', emoji: '🍟',
    price: 9000, stock: 180, isNew: true, rating: 4.5,
    desc: 'كرتون متنوع من رقائق البطاطا.', sku: 'SNK-CHP-30',
    tiers: [
      PriceTier(qty: '١–٩', price: 9000),
      PriceTier(qty: '+١٠', price: 8200, best: true),
    ],
  ),
  Product(
    id: 'p13', name: 'حليب أطفال مرحلة ٢ — ٤٠٠غ × ١٢', brand: 'بيبيلاك',
    cat: 'baby', merchant: 'basra', unit: 'كرتون', emoji: '🍼',
    price: 138000, stock: 24, rating: 4.9,
    desc: 'حليب أطفال مرحلة ٢.', sku: 'BBY-MLK-2',
    tiers: [
      PriceTier(qty: '١–٤', price: 138000),
      PriceTier(qty: '+٥', price: 130000, best: true),
    ],
  ),
  Product(
    id: 'p14', name: 'بهارات مشكلة فاخرة ١٠٠غ × ٢٤', brand: 'الدرة',
    cat: 'spice', merchant: 'najaf', unit: 'كرتون', emoji: '🌶️',
    price: 18000, stock: 96, rating: 4.6,
    desc: 'مجموعة بهارات مشكلة عراقية.', sku: 'SPC-MIX-100',
    tiers: [
      PriceTier(qty: '١–٤', price: 18000),
      PriceTier(qty: '+٥', price: 16500, best: true),
    ],
  ),
  Product(
    id: 'p15', name: 'مناديل ورقية ١٥٠ × ٢٠', brand: 'فاين',
    cat: 'paper', merchant: 'karbala', unit: 'كرتون', emoji: '🧻',
    price: 21000, stock: 144, rating: 4.7,
    desc: 'مناديل ورقية ناعمة.', sku: 'PPR-TIS-150',
    tiers: [
      PriceTier(qty: '١–٩', price: 21000),
      PriceTier(qty: '+١٠', price: 19500, best: true),
    ],
  ),
  Product(
    id: 'p16', name: 'زيت زيتون بكر ممتاز ٣ لتر × ٤', brand: 'الجوف',
    cat: 'oil', merchant: 'mosul', unit: 'كرتون', emoji: '🫒',
    price: 84000, was: 92000, discount: 9, stock: 36, hot: true, rating: 4.9,
    desc: 'زيت زيتون بكر ممتاز من جبال الجوف.', sku: 'OIL-OLV-3L',
    tiers: [
      PriceTier(qty: '١–٤', price: 84000),
      PriceTier(qty: '+٥', price: 79000, best: true),
    ],
  ),
];

const List<HeroBanner> BANNERS = [
  HeroBanner(
    id: 'b1', eyebrow: 'عرض رمضان',
    title: 'كرتون أرز عنبر بسعر الجملة المباشر',
    sub: 'من المخازن إلى محلك خلال ٢٤ ساعة', cta: 'تسوّق الآن',
    gradientColors: [Color(0xFFB85A2C), Color(0xFF7A3818)], icon: '🍚',
  ),
  HeroBanner(
    id: 'b2', eyebrow: 'دفع آجل ٣٠ يوم',
    title: 'اشتر اليوم، ادفع بعد ثلاثين يوماً',
    sub: 'حد ائتماني حتى ٥ ملايين دينار', cta: 'فعّل الآن',
    gradientColors: [Color(0xFF177348), Color(0xFF0E4A2D)], icon: '💳',
  ),
  HeroBanner(
    id: 'b3', eyebrow: 'توصيل مجاني',
    title: 'اطلب بـ١٥٠ ألف وفوق وتوصيلك علينا',
    sub: 'لكل أنحاء بغداد · سارٍ هذا الأسبوع', cta: 'استكشف',
    gradientColors: [Color(0xFFA6691A), Color(0xFF6B4210)], icon: '🚚',
  ),
];

const List<Order> ORDERS = [
  Order(
    id: 'KR-10481', merchant: 'rashid', items: 3, total: 285705,
    status: OrderStatus.ontheway, statusLabel: 'في الطريق',
    date: 'اليوم · ٤–٦ مساءً',
    products: [
      OrderProduct(productId: 'p1', qty: 5, lineTotal: 210000),
      OrderProduct(productId: 'p3', qty: 2, lineTotal: 37000),
      OrderProduct(productId: 'p7', qty: 1, lineTotal: 38000),
    ],
  ),
  Order(
    id: 'KR-10479', merchant: 'najaf', items: 7, total: 142400,
    status: OrderStatus.preparing, statusLabel: 'قيد التجهيز',
    date: 'توصيل غداً', products: [],
  ),
  Order(
    id: 'KR-10477', merchant: 'basra', items: 4, total: 98200,
    status: OrderStatus.pending, statusLabel: 'قيد التأكيد',
    date: 'بانتظار قبول الموزّع', products: [],
  ),
  Order(
    id: 'KR-10468', merchant: 'rashid', items: 5, total: 312000,
    status: OrderStatus.delivered, statusLabel: 'تم التسليم',
    date: '٢٨ أبريل · ٢:١٠ مساءً',
    products: [
      OrderProduct(productId: 'p1', qty: 5, lineTotal: 210000),
      OrderProduct(productId: 'p3', qty: 2, lineTotal: 37000),
      OrderProduct(productId: 'p7', qty: 1, lineTotal: 38000),
    ],
  ),
  Order(
    id: 'KR-10455', merchant: 'erbil', items: 8, total: 184500,
    status: OrderStatus.delivered, statusLabel: 'تم التسليم',
    date: '٢١ أبريل · ١١:٣٠ صباحاً', products: [],
  ),
];

const List<Map<String, dynamic>> INITIAL_CART = [
  {'productId': 'p1', 'qty': 5},
  {'productId': 'p3', 'qty': 2},
  {'productId': 'p4', 'qty': 3},
];

const List<String> TRENDING = [
  'أرز بسمتي', 'زيت دوار الشمس', 'سكر ٥٠ كغم',
  'شاي السيلان', 'حليب نيدو', 'مياه صافي',
];
const List<String> RECENT_SEARCHES = ['معجون طماطم', 'سبر الرشيد', 'زيت زيتون'];

const User USER = User(
  shopName: 'بقالة الرشيد',
  ownerName: 'أحمد الرشيد',
  phone: '٠٧٧٠١٢٣٤٥٦٧',
  city: 'الكرادة، بغداد',
  address: 'الكرادة الشرقية، شارع ٦٢، عمارة ١٤',
  creditLimit: 2000000,
  creditUsed: 430000,
  totalOrders: 42,
  totalSaved: 184000,
  loyaltyPoints: 2840,
  tier: 'ذهبي',
);

const Map<String, List<String>> SUBCATS = {
  'rice':   ['الكل', 'أرز بسمتي', 'أرز عنبر', 'طحين', 'شعيرية', 'برغل'],
  'oil':    ['الكل', 'زيت دوار شمس', 'زيت زيتون', 'سمن نباتي'],
  'cans':   ['الكل', 'معجون طماطم', 'فاصوليا', 'حمص', 'تونة'],
  'dairy':  ['الكل', 'حليب', 'جبن', 'لبن', 'قشطة'],
  'tea':    ['الكل', 'شاي سيلاني', 'شاي أكياس', 'قهوة عربية'],
  'sugar':  ['الكل', 'سكر أبيض', 'سكر بني', 'ملح طعام'],
  'clean':  ['الكل', 'مسحوق غسيل', 'صابون', 'منظف أرضيات'],
  'drinks': ['الكل', 'مياه', 'عصائر', 'مشروبات غازية'],
  'snacks': ['الكل', 'شوكولاتة', 'بسكويت', 'شيبس'],
  'baby':   ['الكل', 'حليب أطفال', 'حفاضات', 'أغذية'],
  'spice':  ['الكل', 'بهارات مشكلة', 'فلفل', 'كمون'],
  'paper':  ['الكل', 'مناديل', 'محارم', 'أكواب ورقية'],
};

Merchant? merchantById(String id) {
  try { return MERCHANTS.firstWhere((m) => m.id == id); } catch (_) { return null; }
}

Product? productById(String id) {
  try { return PRODUCTS.firstWhere((p) => p.id == id); } catch (_) { return null; }
}

Category? catById(String id) {
  try { return CATS.firstWhere((c) => c.id == id); } catch (_) { return null; }
}

List<Product> productsByMerchant(String mid) =>
    PRODUCTS.where((p) => p.merchant == mid).toList();

List<Product> productsByCat(String cid) =>
    PRODUCTS.where((p) => p.cat == cid).toList();

Order? orderById(String id) {
  try { return ORDERS.firstWhere((o) => o.id == id); } catch (_) { return null; }
}
