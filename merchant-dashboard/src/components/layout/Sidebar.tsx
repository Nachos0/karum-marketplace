import { useQueryClient } from '@tanstack/react-query'
import React from 'react'
import { useNavigate, useLocation } from 'react-router-dom'
import { AR } from '../../constants/arabic'
import { ROUTES } from '../../constants/routes'
import { useAuthStore } from '../../store/authStore'
import { useCounts } from '../../hooks/useCounts'

interface NavItem {
  path: string
  label: string
  icon: React.ReactNode
  countKey?: 'pendingOrders' | 'lowStockProducts' | 'unreadNotifications'
  countColor?: string
}

const IconOverview = () => (
  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8">
    <path d="M3 12l9-9 9 9" /><path d="M5 10v10h14V10" />
  </svg>
)
const IconOrders = () => (
  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8">
    <path d="M3 7h18l-2 12H5L3 7z" /><path d="M8 7V5a4 4 0 0 1 8 0v2" />
  </svg>
)
const IconProducts = () => (
  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8">
    <path d="M21 8L12 3 3 8l9 5 9-5z" /><path d="M3 8v8l9 5 9-5V8" />
  </svg>
)
const IconInventory = () => (
  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8">
    <rect x="3" y="3" width="18" height="18" rx="2" /><path d="M3 9h18M9 21V9" />
  </svg>
)
const IconCustomers = () => (
  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8">
    <path d="M17 20v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2" /><circle cx="9" cy="7" r="4" />
    <path d="M23 20v-2a4 4 0 0 0-3-3.87" /><path d="M16 3.13a4 4 0 0 1 0 7.75" />
  </svg>
)
const IconPromotions = () => (
  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8">
    <path d="M20 12V8H4l8 12 8-12V8" /><path d="M4 8l8-5 8 5" />
  </svg>
)
const IconPayments = () => (
  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8">
    <rect x="2" y="5" width="20" height="14" rx="2" /><path d="M2 10h20" />
  </svg>
)
const IconAnalytics = () => (
  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8">
    <path d="M3 3v18h18" /><path d="M7 14l4-4 4 4 6-6" />
  </svg>
)
const IconSettings = () => (
  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8">
    <circle cx="12" cy="12" r="3" />
    <path d="M19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.8-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1.1-1.5 1.7 1.7 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.8 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1A1.7 1.7 0 0 0 4.6 9a1.7 1.7 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.8.3H9a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.8V9a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z" />
  </svg>
)
const IconLogout = () => (
  <svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" strokeWidth="2">
    <path d="M6 9l-3 3 3 3M3 12h12M14 4h5a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2h-5" />
  </svg>
)

const storeNav: NavItem[] = [
  { path: ROUTES.OVERVIEW, label: AR.overview, icon: <IconOverview /> },
  { path: ROUTES.ORDERS, label: AR.orders, icon: <IconOrders />, countKey: 'pendingOrders' },
  { path: ROUTES.PRODUCTS, label: AR.products, icon: <IconProducts /> },
  { path: ROUTES.INVENTORY, label: AR.inventory, icon: <IconInventory />, countKey: 'lowStockProducts', countColor: 'var(--amber-soft)' },
  { path: ROUTES.CUSTOMERS, label: AR.customers, icon: <IconCustomers /> },
  { path: ROUTES.PROMOTIONS, label: AR.promotions, icon: <IconPromotions /> },
]

const financeNav: NavItem[] = [
  { path: ROUTES.PAYMENTS, label: AR.payments, icon: <IconPayments /> },
]

const insightsNav: NavItem[] = [
  { path: ROUTES.ANALYTICS, label: AR.analytics, icon: <IconAnalytics /> },
]

const accountNav: NavItem[] = [
  { path: ROUTES.SETTINGS, label: AR.settings, icon: <IconSettings /> },
]

export function Sidebar() {
  const navigate = useNavigate()
  const location = useLocation()
  const storeName = useAuthStore((s) => s.storeName) ?? ''
  const avatarInitials = useAuthStore((s) => s.avatarInitials) ?? 'م'
  const queries = useQueryClient()
  const clearAuth = useAuthStore((s) => s.clearAuth)
  const { data: counts } = useCounts()

  const isActive = (path: string) =>
    path === '/' ? location.pathname === '/' : location.pathname.startsWith(path)

  const renderNav = (items: NavItem[]) =>
    items.map((item) => {
      const active = isActive(item.path)
      const count = item.countKey && counts ? counts[item.countKey] : 0
      return (
        <button
          key={item.path}
          onClick={() => navigate(item.path)}
          style={{
            display: 'flex',
            alignItems: 'center',
            gap: 10,
            padding: '7px 10px',
            borderRadius: 7,
            fontSize: 13.5,
            fontWeight: 500,
            color: active ? '#fff' : 'var(--ink-2)',
            background: active ? 'var(--ink)' : 'transparent',
            width: '100%',
            textAlign: 'start',
            transition: '.12s',
            cursor: 'pointer',
            border: 'none',
            fontFamily: 'inherit',
          }}
          onMouseEnter={(e) => { if (!active) (e.currentTarget as HTMLButtonElement).style.background = 'var(--surface-2)' }}
          onMouseLeave={(e) => { if (!active) (e.currentTarget as HTMLButtonElement).style.background = 'transparent' }}
        >
          <span style={{ opacity: active ? 1 : 0.85, flexShrink: 0 }}>{item.icon}</span>
          <span style={{ flex: 1 }}>{item.label}</span>
          {count > 0 && (
            <span
              style={{
                background: active ? 'rgba(255,255,255,.15)' : item.countColor ?? 'var(--surface-2)',
                color: active ? '#fff' : item.countColor ? 'var(--amber)' : 'var(--ink-3)',
                fontSize: 11,
                fontWeight: 600,
                padding: '1px 7px',
                borderRadius: 20,
                minWidth: 20,
                textAlign: 'center',
              }}
            >
              {count.toLocaleString('ar-IQ')}
            </span>
          )}
        </button>
      )
    })

  return (
    <aside
      style={{
        width: 'var(--sidebar)',
        height: '100vh',
        background: 'var(--surface)',
        borderInlineStart: '1px solid var(--line)',
        display: 'flex',
        flexDirection: 'column',
        flexShrink: 0,
      }}
    >
      {/* Brand */}
      <div
        style={{
          height: 'var(--topbar)',
          padding: '0 18px',
          display: 'flex',
          alignItems: 'center',
          gap: 10,
          borderBottom: '1px solid var(--line)',
          flexShrink: 0,
        }}
      >
        <div
          style={{
            width: 28, height: 28, borderRadius: 7,
            background: 'var(--ink)', color: '#fff',
            display: 'grid', placeItems: 'center',
            fontWeight: 700, fontSize: 13, letterSpacing: '-.5px',
          }}
        >
          ك
        </div>
        <div>
          <div style={{ fontWeight: 700, fontSize: 15, letterSpacing: '-.2px' }}>كارم</div>
          <div style={{ fontSize: 11, color: 'var(--ink-3)', fontWeight: 500, marginTop: -2 }}>{AR.storeDashboard}</div>
        </div>
      </div>

      {/* Nav */}
      <nav
        style={{
          flex: 1,
          padding: '10px 10px 6px',
          overflowY: 'auto',
          display: 'flex',
          flexDirection: 'column',
          gap: 1,
        }}
      >
        <div style={{ fontSize: 11, fontWeight: 600, color: 'var(--ink-4)', textTransform: 'uppercase', letterSpacing: '.7px', padding: '14px 10px 6px' }}>
          المتجر
        </div>
        {renderNav(storeNav)}

        <div style={{ fontSize: 11, fontWeight: 600, color: 'var(--ink-4)', textTransform: 'uppercase', letterSpacing: '.7px', padding: '14px 10px 6px' }}>
          المالية
        </div>
        {renderNav(financeNav)}

        <div style={{ fontSize: 11, fontWeight: 600, color: 'var(--ink-4)', textTransform: 'uppercase', letterSpacing: '.7px', padding: '14px 10px 6px' }}>
          رؤى
        </div>
        {renderNav(insightsNav)}

        <div style={{ fontSize: 11, fontWeight: 600, color: 'var(--ink-4)', textTransform: 'uppercase', letterSpacing: '.7px', padding: '14px 10px 6px' }}>
          الحساب
        </div>
        {renderNav(accountNav)}
      </nav>

      {/* Footer */}
      <div
        style={{
          padding: 10,
          borderTop: '1px solid var(--line)',
          display: 'flex',
          alignItems: 'center',
          gap: 10,
          flexShrink: 0,
        }}
      >
        <div
          style={{
            width: 32, height: 32, borderRadius: 8,
            background: 'var(--brand)', color: '#fff',
            display: 'grid', placeItems: 'center',
            fontWeight: 700, fontSize: 13, flexShrink: 0,
          }}
        >
          {avatarInitials}
        </div>
        <div style={{ flex: 1, minWidth: 0 }}>
          <div
            style={{
              fontSize: 13, fontWeight: 600, color: 'var(--ink)',
              whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis',
            }}
          >
            {storeName}
          </div>
          <div style={{ fontSize: 11.5, color: 'var(--ink-3)' }}>
            {AR.iraq}
          </div>
        </div>
        <button
          title={AR.logout}
          onClick={() => { clearAuth(); queries.clear(); navigate('/login', { replace: true }) }}
          style={{
            width: 28, height: 28, borderRadius: 6,
            color: 'var(--ink-3)', display: 'grid', placeItems: 'center',
            background: 'none', border: 'none', cursor: 'pointer',
            fontFamily: 'inherit',
          }}
        >
          <IconLogout />
        </button>
      </div>
    </aside>
  )
}
