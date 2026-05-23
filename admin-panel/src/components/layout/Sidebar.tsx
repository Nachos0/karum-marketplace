import React from 'react'
import { useNavigate, useLocation } from 'react-router-dom'
import { AR } from '../../constants/arabic'
import { ROUTES } from '../../constants/routes'
import { useAuthStore } from '../../store/authStore'
import { useCounts } from '../../hooks/useCounts'
import { usePermissions } from '../../hooks/usePermissions'

interface NavItem {
  path: string
  label: string
  icon: React.ReactNode
  countKey?: keyof { activeDisputes: number; activeSupportTickets: number; pendingMerchantVerifications: number; pendingRetailers: number; pendingOrders: number; pendingProducts: number }
  countColor?: string
}

const navGroups: { section: string; items: NavItem[] }[] = [
  {
    section: AR.navPlatform,
    items: [
      { path: ROUTES.OVERVIEW,  label: AR.overview,  icon: <IconOverview /> },
      { path: ROUTES.ORDERS,    label: AR.orders,    icon: <IconOrders />,   countKey: 'pendingOrders' },
      { path: ROUTES.DISPUTES,  label: AR.disputes,  icon: <IconDisputes />, countKey: 'activeDisputes', countColor: 'var(--red)' },
      { path: ROUTES.SUPPORT,   label: 'الدعم الفني', icon: <IconSupport />, countKey: 'activeSupportTickets', countColor: 'var(--amber)' },
    ],
  },
  {
    section: AR.navUsers,
    items: [
      { path: ROUTES.MERCHANTS, label: AR.merchants, icon: <IconMerchants />, countKey: 'pendingMerchantVerifications', countColor: 'var(--amber)' },
      { path: ROUTES.RETAILERS, label: AR.retailers, icon: <IconRetailers />, countKey: 'pendingRetailers', countColor: 'var(--amber)' },
      { path: ROUTES.CATALOG,   label: AR.catalog,   icon: <IconCatalog />,  countKey: 'pendingProducts' },
    ],
  },
  {
    section: AR.navFinance,
    items: [
      { path: ROUTES.FINANCES,  label: AR.payments,  icon: <IconFinances /> },
      { path: ROUTES.EXCHANGE,  label: AR.exchange,  icon: <IconExchange /> },
      { path: ROUTES.REFERRALS, label: AR.referrals, icon: <IconReferrals /> },
    ],
  },
  {
    section: AR.navOps,
    items: [
      { path: ROUTES.PROMOTIONS,label: AR.promotions,icon: <IconPromos /> },
      { path: ROUTES.REPORTS,   label: AR.reports,   icon: <IconReports /> },
      { path: ROUTES.AUDIT_LOG, label: AR.auditLog,  icon: <IconLog /> },
    ],
  },
  {
    section: AR.navSystem,
    items: [
      { path: ROUTES.TEAM,      label: AR.team,      icon: <IconTeam /> },
      { path: ROUTES.SETTINGS,  label: AR.settings,  icon: <IconSettings /> },
    ],
  },
]

export function Sidebar() {
  const navigate = useNavigate()
  const { pathname } = useLocation()
  const clearAuth = useAuthStore((s) => s.clearAuth)
  const adminName = useAuthStore((s) => s.adminName) ?? AR.superAdmin
  const displayRole = localStorage.getItem('karum_admin_display_role') ?? AR.superAdmin
  const { data: counts } = useCounts()
  const { canAccessRoute } = usePermissions()

  return (
    <aside style={{
      width: 'var(--sidebar-w)', flexShrink: 0, height: '100vh',
      background: 'var(--surface)', borderInlineStart: '1px solid var(--line)',
      display: 'flex', flexDirection: 'column', overflow: 'hidden',
      position: 'sticky', top: 0,
    }}>
      {/* Brand */}
      <div style={{ padding: '18px 16px 14px', borderBottom: '1px solid var(--line-2)', flexShrink: 0 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: 12 }}>
          <div style={{
            width: 28, height: 28, borderRadius: 7, background: 'var(--ink)', color: '#fff',
            display: 'grid', placeItems: 'center', fontSize: 13, fontWeight: 800, letterSpacing: '-1px', flexShrink: 0,
          }}>ك</div>
          <div>
            <div style={{ fontSize: 13, fontWeight: 700, letterSpacing: '-.3px' }}>kārum</div>
            <div style={{ fontSize: 10.5, color: 'var(--ink-3)' }}>{AR.adminPanel}</div>
          </div>
        </div>
        {/* Search stub */}
        <div style={{ display: 'flex', alignItems: 'center', gap: 8, height: 32, border: '1px solid var(--line)', borderRadius: 7, padding: '0 10px', background: 'var(--bg)' }}>
          <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="var(--ink-4)" strokeWidth="2"><circle cx="11" cy="11" r="7"/><path d="M21 21l-4.3-4.3"/></svg>
          <span style={{ fontSize: 12, color: 'var(--ink-4)', flex: 1 }}>بحث في كل شيء…</span>
          <span style={{ fontSize: 10, color: 'var(--ink-4)', background: 'var(--surface-2)', border: '1px solid var(--line)', borderRadius: 4, padding: '1px 4px' }}>⌘K</span>
        </div>
      </div>

      {/* Nav */}
      <nav style={{ flex: 1, overflowY: 'auto', padding: '8px 8px' }}>
        {navGroups.map((group) => {
          const visibleItems = group.items.filter(item => canAccessRoute(item.path))
          if (!visibleItems.length) return null
          return (
          <div key={group.section} style={{ marginBottom: 4 }}>
            <div style={{ fontSize: 10.5, fontWeight: 700, color: 'var(--ink-4)', letterSpacing: '.6px', textTransform: 'uppercase', padding: '10px 8px 4px' }}>
              {group.section}
            </div>
            {visibleItems.map((item) => {
              const active = pathname === item.path
              const count = item.countKey ? (counts?.[item.countKey] ?? 0) : 0
              return (
                <button
                  key={item.path}
                  onClick={() => navigate(item.path)}
                  style={{
                    width: '100%', display: 'flex', alignItems: 'center', gap: 9,
                    height: 34, padding: '0 8px', borderRadius: 7, border: 'none', cursor: 'pointer',
                    background: active ? 'var(--surface-2)' : 'transparent',
                    color: active ? 'var(--ink)' : 'var(--ink-2)',
                    fontSize: 13, fontWeight: active ? 600 : 500,
                    fontFamily: 'inherit', textAlign: 'start', marginBottom: 1,
                  }}
                >
                  <span style={{ color: active ? 'var(--ink)' : 'var(--ink-3)', flexShrink: 0, display: 'flex' }}>{item.icon}</span>
                  <span style={{ flex: 1 }}>{item.label}</span>
                  {count > 0 && (
                    <span style={{
                      fontSize: 10.5, fontWeight: 700, minWidth: 18, height: 18,
                      borderRadius: 9, display: 'grid', placeItems: 'center', padding: '0 4px',
                      background: item.countColor === 'var(--red)' ? 'var(--red-soft)' : item.countColor === 'var(--amber)' ? 'var(--amber-soft)' : 'var(--surface-2)',
                      color: item.countColor ?? 'var(--ink-3)',
                    }}>
                      {count.toLocaleString('ar-IQ')}
                    </span>
                  )}
                </button>
              )
            })}
          </div>
          )
        })}
      </nav>

      {/* Footer */}
      <div style={{ padding: '12px 14px', borderTop: '1px solid var(--line-2)', flexShrink: 0 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
          <div style={{
            width: 32, height: 32, borderRadius: 8, background: 'var(--brand-soft)', color: 'var(--brand)',
            display: 'grid', placeItems: 'center', fontWeight: 700, fontSize: 14, flexShrink: 0,
          }}>
            {adminName.substring(0, 1)}
          </div>
          <div style={{ flex: 1, minWidth: 0 }}>
            <div style={{ fontSize: 12.5, fontWeight: 600, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>{adminName}</div>
            <div style={{ fontSize: 11, color: 'var(--ink-3)' }}>{displayRole}</div>
          </div>
          <button
            onClick={() => { clearAuth(); localStorage.removeItem('karum_admin_display_role'); window.location.href = '/login' }}
            title={AR.logout}
            style={{ background: 'none', border: 'none', cursor: 'pointer', color: 'var(--ink-3)', padding: 4, display: 'flex', borderRadius: 6 }}
          >
            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M9 21H5a2 2 0 01-2-2V5a2 2 0 012-2h4M16 17l5-5-5-5M21 12H9"/></svg>
          </button>
        </div>
      </div>
    </aside>
  )
}

// Icons
function IconOverview()  { return <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><rect x="3" y="3" width="7" height="7"/><rect x="14" y="3" width="7" height="7"/><rect x="3" y="14" width="7" height="7"/><rect x="14" y="14" width="7" height="7"/></svg> }
function IconOrders()    { return <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M6 2L3 6v14a2 2 0 002 2h14a2 2 0 002-2V6l-3-4zM3 6h18M16 10a4 4 0 01-8 0"/></svg> }
function IconDisputes()  { return <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M10.29 3.86L1.82 18a2 2 0 001.71 3h16.94a2 2 0 001.71-3L13.71 3.86a2 2 0 00-3.42 0zM12 9v4M12 17h.01"/></svg> }
function IconSupport()   { return <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M21 15a2 2 0 01-2 2H7l-4 4V5a2 2 0 012-2h14a2 2 0 012 2z"/></svg> }
function IconMerchants() { return <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M3 9l9-7 9 7v11a2 2 0 01-2 2H5a2 2 0 01-2-2z"/><polyline points="9 22 9 12 15 12 15 22"/></svg> }
function IconRetailers() { return <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M17 21v-2a4 4 0 00-4-4H5a4 4 0 00-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 00-3-3.87M16 3.13a4 4 0 010 7.75"/></svg> }
function IconCatalog()   { return <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M21 16V8a2 2 0 00-1-1.73l-7-4a2 2 0 00-2 0l-7 4A2 2 0 003 8v8a2 2 0 001 1.73l7 4a2 2 0 002 0l7-4A2 2 0 0021 16z"/></svg> }
function IconFinances()  { return <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><rect x="1" y="4" width="22" height="16" rx="2"/><line x1="1" y1="10" x2="23" y2="10"/></svg> }
function IconExchange()  { return <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><polyline points="17 1 21 5 17 9"/><path d="M3 11V9a4 4 0 014-4h14M7 23l-4-4 4-4"/><path d="M21 13v2a4 4 0 01-4 4H3"/></svg> }
function IconReferrals() { return <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><polyline points="22 12 18 12 15 21 9 3 6 12 2 12"/></svg> }
function IconPromos()    { return <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M21 15a2 2 0 01-2 2H7l-4 4V5a2 2 0 012-2h14a2 2 0 012 2z"/></svg> }
function IconReports()   { return <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><line x1="18" y1="20" x2="18" y2="10"/><line x1="12" y1="20" x2="12" y2="4"/><line x1="6" y1="20" x2="6" y2="14"/></svg> }
function IconLog()       { return <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M14 2H6a2 2 0 00-2 2v16a2 2 0 002 2h12a2 2 0 002-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/><polyline points="10 9 9 9 8 9"/></svg> }
function IconTeam()      { return <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M17 21v-2a4 4 0 00-4-4H5a4 4 0 00-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 00-3-3.87M16 3.13a4 4 0 010 7.75"/></svg> }
function IconSettings()  { return <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 00.33 1.82l.06.06a2 2 0 010 2.83 2 2 0 01-2.83 0l-.06-.06a1.65 1.65 0 00-1.82-.33 1.65 1.65 0 00-1 1.51V21a2 2 0 01-4 0v-.09A1.65 1.65 0 009 19.4a1.65 1.65 0 00-1.82.33l-.06.06a2 2 0 01-2.83-2.83l.06-.06A1.65 1.65 0 004.68 15a1.65 1.65 0 00-1.51-1H3a2 2 0 010-4h.09A1.65 1.65 0 004.6 9a1.65 1.65 0 00-.33-1.82l-.06-.06a2 2 0 012.83-2.83l.06.06A1.65 1.65 0 009 4.68a1.65 1.65 0 001-1.51V3a2 2 0 014 0v.09a1.65 1.65 0 001 1.51 1.65 1.65 0 001.82-.33l.06-.06a2 2 0 012.83 2.83l-.06.06A1.65 1.65 0 0019.4 9a1.65 1.65 0 001.51 1H21a2 2 0 010 4h-.09a1.65 1.65 0 00-1.51 1z"/></svg> }
