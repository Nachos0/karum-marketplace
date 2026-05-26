// All types derived from actual API responses

export interface ApiResponse<T> {
  success: boolean
  data: T
  message?: string
  pagination?: Pagination
}

export interface Pagination {
  page: number
  pageSize: number
  total: number
}

// ─── Overview ───────────────────────────────────────────
export interface OverviewData {
  merchantName: string
  storeName: string
  avatarInitials: string
  isVerified: boolean
  kpis: {
    totalSalesIQD: number
    totalSalesTrend: number
    totalOrders: number
    ordersTrend: number
    avgOrderValueIQD: number
    avgOrderTrend: number
    activeCustomers: number
    customersTrend: number
  }
  salesByDay: SalesByDay[]
  recentOrders: RecentOrder[]
  todoItems: TodoItems
  topProducts: TopProduct[]
}

export interface SalesByDay {
  date: string
  currentIQD: number
  previousIQD: number
}

export interface RecentOrder {
  orderNumber: string
  retailerName: string
  retailerInitials: string
  neighborhood: string
  productCount: number
  status: OrderStatus
  totalIQD: number
}

export interface TodoItems {
  pendingOrdersCount: number
  oldestPendingMinutes: number
  lowStockCount: number
  lowStockNames: string[]
  newReviewsCount: number
  avgRating: number
  scheduledPaymentIQD: number
  scheduledPaymentDate: string | null
}

export interface TopProduct {
  nameAr: string
  totalSalesIQD: number
  unitsSold: number
  salesPercentage: number
}

// ─── Counts ────────────────────────────────────────────
export interface CountsData {
  pendingOrders: number
  lowStockProducts: number
  unreadNotifications: number
}

// ─── Orders ─────────────────────────────────────────────
export type OrderStatus =
  | 'Pending'
  | 'Accepted'
  | 'Preparing'
  | 'OutForDelivery'
  | 'Delivered'
  | 'Cancelled'
  | 'Disputed'

export type PaymentMethod = 'COD' | 'Credit' | 'Wallet'
export type PaymentStatus = 'Pending' | 'Paid' | 'Overdue'

export interface Order {
  id: string
  orderNumber: string
  orderDate: string
  totalAmountIQD: number
  finalTotalIQD: number
  status: OrderStatus
  statusUpdatedAt: string
  source?: 'RetailerApp' | 'PrivateLink' | 'MarketplaceApp'
  paymentMethod: PaymentMethod
  paymentStatus: PaymentStatus
  retailerName: string
  retailerPhone: string
  retailerFullName: string
  retailerNeighborhood: string
  retailerReputationScore: number
  guestArea?: string
  guestRetailerName?: string
  guestShopName?: string
  guestRetailerPhone?: string
  deliveryAddress: string
  notes: string
  itemCount: number
  items: OrderItem[]
}

export interface OrderItem {
  id: string
  productId: string
  productName: string
  unit: string
  quantity: number
  fulfilledQuantity: number
  unitPriceIQD: number
  subtotalIQD: number
}

// ─── Products ───────────────────────────────────────────
export interface Product {
  id: string
  nameAr: string
  nameEn: string
  category: string
  subCategory: string
  basePriceIQD: number
  basePriceUSD: number
  imageUrl: string
  unit: string
  stockQuantity: number
  minOrderQuantity: number
  reorderPoint: number
  isActive: boolean
  isFeatured: boolean
  createdAt: string
  priceTiers: PriceTier[]
}

export interface PriceTier {
  id: string
  minQuantity: number
  priceIQD: number
}

// ─── Inventory ──────────────────────────────────────────
export interface InventoryAlert {
  id: string
  nameAr: string
  stockQuantity: number
  reorderPoint: number
  averageDailySales: number
  daysRemaining: number
}

// ─── Analytics ──────────────────────────────────────────
export interface AnalyticsData {
  period: string
  totalOrders: number
  deliveredOrders: number
  totalRevenueIQD: number
  commissionIQD: number
  netProfitIQD: number
  uniqueRetailers: number
  topProducts: AnalyticsTopProduct[]
  revenueByDay: RevenueByDay[]
}

export interface AnalyticsTopProduct {
  productId: string
  productName: string
  totalQuantity: number
  totalRevenueIQD: number
}

export interface RevenueByDay {
  date: string
  revenueIQD: number
}

// ─── Finances ───────────────────────────────────────────
export interface FinancesData {
  month: number
  year: number
  totalOrders: number
  totalRevenueIQD: number
  platformCommissionIQD: number
  netProfitIQD: number
  pendingCreditCollections: number
  revenueByDay: { day: number; revenueIQD: number }[]
  topProducts: { productId: string; productName: string; totalRevenueIQD: number }[]
}

// ─── Customers ──────────────────────────────────────────
export interface Customer {
  retailerId: string
  retailerName: string
  phoneNumber: string
  neighborhoodZoneId: number | null
  reputationScore: number
  totalSpentIQD: number
  orderCount: number
  firstOrderDate: string
  lastOrderDate: string
  creditLimitIQD: number
  usedCreditIQD: number
  creditStatus: 'none' | 'clear' | 'active' | 'maxed'
}

// ─── Promotions ─────────────────────────────────────────
export interface Promotion {
  id: number
  productId: string
  productName: string
  discountType: string
  discountValue: number
  startsAt: string
  endsAt: string
  maxRedemptions: number | null
  redeemedCount: number
  isActive: boolean
}

// ─── Profile ────────────────────────────────────────────
export interface MerchantProfile {
  id: string
  storeName: string
  email: string
  fullName: string
  phoneNumber: string
  whatsAppNumber: string
  logoUrl: string
  bannerUrl: string
  city: string
  minimumOrderValueIQD: number
  deliveryZones: number[]
  catalogSlug?: string
  catalogMode?: 'Private' | 'Public' | 'Hybrid'
  isCatalogActive?: boolean
  verificationStatus: string
  verifiedAt: string | null
}

// ─── Auth ───────────────────────────────────────────────
export interface AuthState {
  token: string | null
  merchantId: string | null
  storeName: string | null
  isAuthenticated: boolean
}
