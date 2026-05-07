const BASE = import.meta.env.VITE_API_URL ?? '/api'

export const EP = {
  // Auth
  SEND_OTP:    `${BASE}/auth/send-otp`,
  VERIFY_OTP:  `${BASE}/auth/verify-otp`,

  // Admin — overview
  OVERVIEW:    (period: string) => `${BASE}/admin/overview?period=${period}`,
  COUNTS:      `${BASE}/admin/counts`,

  // Admin — orders
  ORDERS:      `${BASE}/admin/orders`,
  ORDER:       (id: string) => `${BASE}/admin/orders/${id}`,
  ORDER_STATUS:(id: string) => `${BASE}/admin/orders/${id}/status`,

  // Admin — merchants
  MERCHANTS:   `${BASE}/admin/merchants`,
  MERCHANT_CREATE:     `${BASE}/admin/merchants`,
  MERCHANT_VERIFY:     (id: string) => `${BASE}/admin/merchants/${id}/verify`,
  MERCHANT_DEACTIVATE: (id: string) => `${BASE}/admin/merchants/${id}/deactivate`,

  // Admin — retailers
  RETAILERS:   `${BASE}/admin/retailers`,
  RETAILER_CREDIT: (id: string) => `${BASE}/admin/retailers/${id}/credit-limit`,
  RETAILER_SUSPEND:(id: string) => `${BASE}/admin/retailers/${id}/suspend`,

  // Admin — disputes
  DISPUTES:    `${BASE}/admin/disputes`,
  DISPUTE_RESOLVE: (id: number) => `${BASE}/admin/disputes/${id}/resolve`,

  // Admin — catalog
  PRODUCTS:    `${BASE}/admin/products`,
  PRODUCT_APPROVE: (id: string) => `${BASE}/admin/products/${id}/approve`,

  // Admin — finances
  FINANCES:    (month: number, year: number) => `${BASE}/admin/finances?month=${month}&year=${year}`,

  // Admin — platform settings
  PLATFORM_SETTINGS: `${BASE}/admin/platform-settings`,

  // Admin — exchange rate
  EXCHANGE_RATE: `${BASE}/admin/exchange-rate`,

  // Admin — referrals
  REFERRALS:   `${BASE}/admin/referral-rewards/pending`,
  REFERRAL_CREDIT: (id: number) => `${BASE}/admin/referral-rewards/${id}/credit`,

  // Admin — promotions
  PROMOTIONS:  `${BASE}/admin/promotions`,

  // Admin — audit log
  AUDIT_LOG:   `${BASE}/admin/audit-log`,

  // Admin — team
  TEAM:        `${BASE}/admin/team`,
  TEAM_INVITE: `${BASE}/admin/team`,
  TEAM_ROLE:   (id: string) => `${BASE}/admin/team/${id}/role`,
} as const
