export interface ApiResponse<T> {
  success: boolean
  data: T
  message?: string
  pagination?: { total: number; page: number; pageSize: number; pages?: number }
}

export interface AdminOverview {
  kpis: {
    totalGMV: number
    gmvTrend: number
    totalCommission: number
    commissionTrend: number
    totalOrders: number
    ordersTrend: number
    activeMerchants: number
    merchantsTrend: number
    activeRetailers: number
    retailersTrend: number
  }
  gmvByDay: { date: string; currentIQD: number; previousIQD: number }[]
  orderDistribution: { status: string; count: number; percentage: number }[]
  topMerchants: TopMerchant[]
  todoItems: {
    pendingMerchantVerifications: number
    oldestVerificationDays: number
    activeDisputes: number
    slaBreachedDisputes: number
    pendingProductApprovals: number
    pendingProductMerchants: number
    scheduledPaymentsCount: number
    scheduledPaymentsTotal: number
    exchangeRate: number
    exchangeRateUpdatedAt: string | null
  }
}

export interface AdminCounts {
  pendingOrders: number
  activeDisputes: number
  activeSupportTickets?: number
  pendingMerchantVerifications: number
  pendingRetailers: number
  pendingProducts: number
}

export interface RealtimeMetrics {
  activeConnections: number
  totalConnections: number
  totalDisconnections: number
  totalEventsPublished: number
  eventsByType: Record<string, number>
  disconnectRatePerMinute?: number
  reconnectLatencyAvgMs?: number
  reconnectSamples?: number
}

export interface SupportTicket {
  id: string
  subject: string
  category: string
  priority: string
  status: string
  source: string
  orderId?: string | null
  orderNumber?: string | null
  createdAt: string
  updatedAt: string
  retailerName: string
  retailerPhone: string
  assignedToAdminId?: string | null
  assignedToAdminName?: string | null
  lastMessage?: string | null
  messagesCount: number
}

export interface SupportTicketMessage {
  id: string
  message: string
  isFromSupportAgent: boolean
  isInternalNote?: boolean
  createdAt: string
  senderName: string
}

export interface SupportMacro {
  id: string
  title: string
  body: string
  category: string
  isActive: boolean
  sortOrder: number
  updatedAt: string
}

export interface SupportOpsMetrics {
  firstResponseAvgMinutes: number
  firstResponseSamples: number
  resolutionAvgHours: number
  resolutionSamples: number
  reopenRatePercent: number
  reopenedResolvedCount: number
  activeTickets: number
}

export interface TopMerchant {
  id: string
  storeName: string
  avatarInitials: string
  city: string
  sector: string
  totalOrders: number
  totalVolumeIQD: number
  commissionIQD: number
}

export interface AdminOrder {
  id: string
  orderNumber: string
  orderDate: string
  finalTotalIQD: number
  status: string
  paymentMethod: string
  paymentStatus: string
  merchantName: string
  merchantId: string
  retailerName: string
  retailerId: string
  itemCount: number
}

export interface AdminOrderDetail extends AdminOrder {
  totalAmountIQD: number
  deliveryAddress: string
  notes: string
  cancellationReason: string
  merchantPhone: string
  retailerPhone: string
  items: {
    id: string
    productName: string
    quantity: number
    unitPriceIQD: number
    subtotalIQD: number
  }[]
}

export interface AdminMerchant {
  id: string
  fullName: string
  storeName: string
  email: string
  phoneNumber: string
  catalogSlug?: string
  catalogUrl?: string
  logoUrl: string
  city: string
  isActive: boolean
  isCatalogActive?: boolean
  verificationStatus: string
  verifiedAt: string | null
  createdAt: string
  licenseDocumentUrl: string
  orderCount: number
  totalVolumeIQD: number
}

export interface AdminRetailer {
  id: string
  fullName: string
  storeName: string
  phoneNumber: string
  city: string
  neighborhoodZoneId: number | null
  reputationScore: number
  totalOrdersCompleted: number
  disputeCount: number
  createdAt: string
  verificationStatus: string
  creditLimitIQD: number
  creditUsedIQD: number
  orderCount: number
  totalSpentIQD: number
}

export interface Dispute {
  id: number
  orderId: string
  orderNumber: string
  type: string
  description: string
  photoUrl: string
  status: string
  resolution: string | null
  resolvedAt: string | null
  createdAt: string
  raisedByName: string
  retailerName: string
  merchantName: string
  orderTotal: number
}

export interface AdminProduct {
  id: string
  nameAr: string
  nameEn: string
  category: string
  subCategory: string
  basePriceIQD: number
  stockQuantity: number
  isActive: boolean
  isFeatured: boolean
  imageUrl: string
  createdAt: string
  merchantName: string
  merchantId: string
}

export interface AdminFinances {
  month: number
  year: number
  totalGMV: number
  totalCommission: number
  pendingCollections: number
  netRevenue: number
  revenueByDay: { day: number; revenueIQD: number }[]
  byMerchant: {
    merchantId: string
    storeName: string
    gmvIQD: number
    commissionIQD: number
    orderCount: number
  }[]
}

export interface ExchangeRateData {
  current: { id: number; usDtoIQD: number; createdAt: string; setByAdminName: string } | null
  history: { id: number; usDtoIQD: number; createdAt: string }[]
}

export interface PlatformSettings {
  commissionRate: number
  minOrderIQD: number
  maintenanceMode: boolean
  exchangeRate: number
  lastUpdated: string
}

export interface ReferralReward {
  id: number
  referrerName: string
  referrerPhone: string
  referrerId: string
  referredName: string
  rewardAmountIQD: number
  triggerOrderCount: number
  createdAt: string
  status: string
}

export interface AdminPromotion {
  id: number
  productName: string
  discountType: string
  discountValue: number
  startsAt: string
  endsAt: string
  isActive: boolean
  redeemedCount: number
  merchantName: string
  merchantId: string
}

export interface AuditLogEntry {
  id: number
  timestamp: string
  method: string
  endpoint: string
  exceptionMessage: string
  userId: string | null
  durationMs: number
}

export interface TeamMember {
  id: string
  fullName: string
  email: string
  phoneNumber: string
  role: string
  isActive: boolean
  createdAt: string
}
