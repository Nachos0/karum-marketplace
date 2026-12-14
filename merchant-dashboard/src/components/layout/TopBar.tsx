import { useQueryClient } from '@tanstack/react-query'
import { useAuthStore } from '../../store/authStore'
import { useLocation, useNavigate } from 'react-router-dom'
import { useEffect, useState } from 'react'
import { AR } from '../../constants/arabic'
import { ROUTES } from '../../constants/routes'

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
  const queries = useQueryClient()
  const clearAuth = useAuthStore(s => s.clearAuth)
  const location = useLocation()
  const navigate = useNavigate()
  const label = routeLabels[location.pathname] ?? 'kārum'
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
        <span>كارم</span>
        <span style={{ color: 'var(--ink-4)' }}>/</span>
        <span style={{ color: 'var(--ink)', fontWeight: 600 }}>{label}</span>
      </div>

      <div style={{ flex: 1 }} />

      {mobile && <button onClick={() => { clearAuth(); queries.clear(); navigate(ROUTES.LOGIN, {replace:true}) }}>{AR.logout}</button>}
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
        {AR.products}
      </button>}
    </header>
  )
}
