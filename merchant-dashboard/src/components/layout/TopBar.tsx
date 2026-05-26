import { useLocation, useNavigate } from 'react-router-dom'
import { useEffect, useState } from 'react'
import { AR } from '../../constants/arabic'
import { ROUTES } from '../../constants/routes'
import { useCounts } from '../../hooks/useCounts'

const routeLabels: Record<string, string> = {
  [ROUTES.OVERVIEW]: AR.overview,
  [ROUTES.ORDERS]: AR.orders,
  [ROUTES.PRODUCTS]: AR.products,
  [ROUTES.INVENTORY]: AR.inventory,
  [ROUTES.CUSTOMERS]: AR.customers,
  [ROUTES.PROMOTIONS]: AR.promotions,
  [ROUTES.PAYMENTS]: AR.payments,
  [ROUTES.ANALYTICS]: AR.analytics,
  [ROUTES.SETTINGS]: AR.settings,
}

export function TopBar() {
  const location = useLocation()
  const navigate = useNavigate()
  const { data: counts } = useCounts()
  const label = routeLabels[location.pathname] ?? 'kārum'
  const hasNotifs = (counts?.unreadNotifications ?? 0) > 0
  const [mobile, setMobile] = useState(typeof window !== 'undefined' ? window.innerWidth < 960 : false)

  useEffect(() => {
    const onResize = () => setMobile(window.innerWidth < 960)
    window.addEventListener('resize', onResize)
    return () => window.removeEventListener('resize', onResize)
  }, [])

  return (
    <header
      style={{
        height: 'var(--topbar)',
        borderBottom: '1px solid var(--line)',
        background: 'var(--surface)',
        display: 'flex',
        alignItems: 'center',
        padding: mobile ? '0 12px' : '0 28px',
        gap: 14,
        flexShrink: 0,
      }}
    >
      <div style={{ display: 'flex', alignItems: 'center', gap: 8, color: 'var(--ink-3)', fontSize: 13 }}>
        <span>kārum</span>
        <span style={{ color: 'var(--ink-4)' }}>/</span>
        <span style={{ color: 'var(--ink)', fontWeight: 600 }}>{label}</span>
      </div>

      <div style={{ flex: 1 }} />

      {!mobile && <button
        style={{
          display: 'inline-flex', alignItems: 'center', gap: 7,
          height: 34, padding: '0 12px', borderRadius: 8,
          fontSize: 13, fontWeight: 500, color: 'var(--ink-2)',
          border: '1px solid var(--line)', background: 'var(--surface)',
          cursor: 'pointer', fontFamily: 'inherit',
        }}
      >
        <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
          <path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4" />
          <path d="M7 10l5 5 5-5" /><path d="M12 15V3" />
        </svg>
        {AR.export}
      </button>}

      <button
        title="الإشعارات"
        style={{
          width: 34, height: 34, borderRadius: 8,
          display: 'grid', placeItems: 'center',
          border: '1px solid var(--line)', background: 'var(--surface)',
          position: 'relative', color: 'var(--ink-2)',
          cursor: 'pointer', fontFamily: 'inherit',
        }}
      >
        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
          <path d="M18 8a6 6 0 0 0-12 0c0 7-3 9-3 9h18s-3-2-3-9" />
          <path d="M13.7 21a2 2 0 0 1-3.4 0" />
        </svg>
        {hasNotifs && (
          <span
            style={{
              position: 'absolute', top: 7, right: 7,
              width: 6, height: 6, borderRadius: '50%',
              background: 'var(--red)',
            }}
          />
        )}
      </button>

      {!mobile && <button
        onClick={() => navigate(ROUTES.PRODUCTS)}
        style={{
          display: 'inline-flex', alignItems: 'center', gap: 7,
          height: 34, padding: '0 12px', borderRadius: 8,
          fontSize: 13, fontWeight: 500, color: '#fff',
          border: '1px solid var(--ink)', background: 'var(--ink)',
          cursor: 'pointer', fontFamily: 'inherit',
        }}
      >
        <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2">
          <path d="M12 5v14M5 12h14" />
        </svg>
        {AR.newProduct}
      </button>}
    </header>
  )
}
