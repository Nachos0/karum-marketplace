export const EP = {
  // Auth
  SEND_OTP: '/auth/send-otp',
  VERIFY_OTP: '/auth/verify-otp',

  // Merchant Me
  OVERVIEW: '/merchants/me/overview',
  COUNTS: '/merchants/me/counts',
  ORDERS: '/merchants/me/orders',
  ORDER_STATUS: (id: string) => `/merchants/me/orders/${id}/status`,
  PRODUCTS: '/merchants/me/products',
  PRODUCT: (id: string) => `/merchants/me/products/${id}`,
  PRODUCT_PATCH: (id: string) => `/merchants/me/products/${id}`,
  PRODUCT_STOCK: (id: string) => `/merchants/me/products/${id}/stock`,
  PRODUCT_BULK: '/merchants/me/products/bulk-upload',
  ANALYTICS: '/merchants/me/analytics',
  INVENTORY_ALERTS: '/merchants/me/inventory-alerts',
  FINANCES: '/merchants/me/finances',
  CUSTOMERS: '/merchants/me/customers',
  PROMOTIONS: '/merchants/me/promotions',
  PROMOTION: (id: number) => `/merchants/me/promotions/${id}`,
  PROFILE: '/merchants/me/profile',
  VERIFICATION: '/merchants/me/verification',

  // Notifications
  NOTIFICATIONS: '/notifications/me',
  NOTIFICATIONS_READ_ALL: '/notifications/read-all',
} as const
