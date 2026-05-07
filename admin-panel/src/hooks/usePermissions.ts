const ROLE_KEY = 'karum_admin_display_role'

// Pages each role can access (SuperAdmin gets everything — not listed here)
const ALLOWED_ROUTES: Record<string, string[]> = {
  'مدير العمليات': ['/', '/orders', '/disputes', '/merchants', '/retailers', '/catalog', '/finances', '/exchange', '/referrals', '/promotions', '/reports', '/audit-log'],
  'دعم العملاء':   ['/', '/orders', '/disputes'],
  'المالية':        ['/', '/finances', '/exchange', '/referrals', '/reports'],
  'كتالوج المنتجات': ['/', '/catalog', '/merchants'],
}

// Granular action flags per role
const PERMISSIONS: Record<string, string[]> = {
  'SuperAdmin': [
    'team.invite', 'team.changeRole',
    'merchant.verify', 'merchant.suspend', 'merchant.create',
    'retailer.creditLimit', 'retailer.suspend',
    'dispute.resolve',
    'order.forceStatus',
    'catalog.approve',
    'exchange.setRate',
    'referral.credit',
    'promotion.manage',
    'settings.edit',
  ],
  'مدير العمليات': [
    'merchant.verify', 'merchant.suspend', 'merchant.create',
    'retailer.creditLimit', 'retailer.suspend',
    'dispute.resolve',
    'order.forceStatus',
    'catalog.approve',
    'referral.credit',
    'promotion.manage',
  ],
  'دعم العملاء': [
    'dispute.resolve',
    'order.forceStatus',
  ],
  'المالية': [
    'exchange.setRate',
    'referral.credit',
  ],
  'كتالوج المنتجات': [
    'catalog.approve',
    'merchant.create',
  ],
}

export function getDisplayRole(): string {
  return localStorage.getItem(ROLE_KEY) ?? 'SuperAdmin'
}

export function canAccessRoute(path: string): boolean {
  const role = getDisplayRole()
  if (role === 'SuperAdmin') return true
  const allowed = ALLOWED_ROUTES[role] ?? []
  return allowed.includes(path)
}

export function can(action: string): boolean {
  const role = getDisplayRole()
  const perms = PERMISSIONS[role] ?? PERMISSIONS['SuperAdmin']
  return perms.includes(action)
}

export function usePermissions() {
  const role = getDisplayRole()
  return { role, can, canAccessRoute }
}
