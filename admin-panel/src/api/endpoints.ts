export const EP = {
  // Auth
  SEND_OTP:    '/auth/send-otp',
  VERIFY_OTP:  '/auth/verify-otp',
  LOCATIONS: '/locations/iraq',

  // Admin — overview
  OVERVIEW:    (period: string) => `/admin/overview?period=${period}`,
  COUNTS:      '/admin/counts',
  REALTIME_METRICS: '/admin/realtime/metrics',

  // Admin — orders
  ORDERS:      '/admin/orders',
  ORDER:       (id: string) => `/admin/orders/${id}`,
  ORDER_STATUS:(id: string) => `/admin/orders/${id}/status`,

  // Admin — merchants
  MERCHANTS:   '/admin/merchants',
  MERCHANT_CREATE:     '/admin/merchants',
  MERCHANT_VERIFY:     (id: string) => `/admin/merchants/${id}/verify`,
  MERCHANT_DEACTIVATE: (id: string) => `/admin/merchants/${id}/deactivate`,

  // Admin — retailers
  RETAILERS:   '/admin/retailers',
  RETAILER_CREDIT: (id: string) => `/admin/retailers/${id}/credit-limit`,
  RETAILER_SUSPEND:(id: string) => `/admin/retailers/${id}/suspend`,

  // Admin — disputes
  DISPUTES:    '/admin/disputes',
  DISPUTE_RESOLVE: (id: number) => `/admin/disputes/${id}/resolve`,
  SUPPORT_TICKETS: '/admin/support/tickets',
  SUPPORT_TICKET: (id: string) => `/admin/support/tickets/${id}`,
  SUPPORT_TICKET_CLAIM: (id: string) => `/admin/support/tickets/${id}/claim`,
  SUPPORT_TICKET_STATUS: (id: string) => `/admin/support/tickets/${id}/status`,
  SUPPORT_TICKET_MESSAGES: (id: string) => `/admin/support/tickets/${id}/messages`,
  SUPPORT_METRICS: '/admin/support/metrics',
  SUPPORT_MACROS: '/admin/support/macros',
  SUPPORT_MACRO: (id: string) => `/admin/support/macros/${id}`,

  // Admin — catalog
  PRODUCTS:    '/admin/products',
  PRODUCT_APPROVE: (id: string) => `/admin/products/${id}/approve`,

  // Admin — finances
  FINANCES:    (month: number, year: number) => `/admin/finances?month=${month}&year=${year}`,

  // Admin — platform settings
  PLATFORM_SETTINGS: '/admin/platform-settings',

  // Admin — exchange rate
  EXCHANGE_RATE: '/admin/exchange-rate',

  // Admin — referrals
  REFERRALS:   '/admin/referral-rewards/pending',
  REFERRAL_CREDIT: (id: number) => `/admin/referral-rewards/${id}/credit`,

  // Admin — promotions
  PROMOTIONS:  '/admin/promotions',

  // Admin — audit log
  AUDIT_LOG:   '/admin/audit-log',

  // Admin — team
  TEAM:        '/admin/team',
  TEAM_INVITE: '/admin/team',
  TEAM_ROLE:   (id: string) => `/admin/team/${id}/role`,
} as const
