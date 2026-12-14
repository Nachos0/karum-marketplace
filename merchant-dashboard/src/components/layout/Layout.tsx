import { type ReactNode, useEffect, useState } from 'react'
import { Sidebar } from './Sidebar'
import { TopBar } from './TopBar'
import { useRealtime } from '../../hooks/useRealtime'
import { useNavigate, useLocation } from 'react-router-dom'
import { ROUTES } from '../../constants/routes'

interface LayoutProps {
  children: ReactNode
}

export function Layout({ children }: LayoutProps) {
  useRealtime()
  const [mobile, setMobile] = useState(typeof window !== 'undefined' ? window.innerWidth < 960 : false)
  const navigate = useNavigate()
  const location = useLocation()

  useEffect(() => {
    const onResize = () => setMobile(window.innerWidth < 960)
    window.addEventListener('resize', onResize)
    return () => window.removeEventListener('resize', onResize)
  }, [])

  const mobileRoutes = [
    { path: ROUTES.OVERVIEW, label: 'الرئيسية' },
    { path: ROUTES.ORDERS, label: 'الطلبات' },
    { path: ROUTES.PRODUCTS, label: 'المنتجات' },
    { path: ROUTES.CUSTOMERS, label: 'العملاء' },
    { path: ROUTES.SETTINGS, label: 'الإعدادات' },
  ]

  return (
    <div style={{ display: 'flex', height: '100dvh', overflow: 'hidden', width: '100%' }}>
      {!mobile && <Sidebar />}
      <main style={{ flex: 1, minWidth: 0, display: 'flex', flexDirection: 'column', height: '100dvh', overflow: 'hidden' }}>
        <TopBar />
        <div
          style={{
            flex: 1,
            overflowY: 'auto',
            padding: mobile ? '16px 14px 30px' : '28px 28px 60px',
          }}
        >
          {children}
        </div>
        {mobile && (
          <nav style={{ minHeight: 60, paddingBottom: 'env(safe-area-inset-bottom)', flexShrink: 0, borderTop: '1px solid var(--line)', background: 'var(--surface)', display: 'grid', gridTemplateColumns: 'repeat(5, minmax(0, 1fr))' }}>
            {mobileRoutes.map((item) => {
              const active = location.pathname.startsWith(item.path)
              return (
                <button
                  key={item.path}
                  onClick={() => navigate(item.path)}
                  style={{
                    fontSize: 11.5,
                    color: active ? 'var(--ink)' : 'var(--ink-3)',
                    fontWeight: active ? 700 : 500,
                    borderTop: active ? '2px solid var(--brand)' : '2px solid transparent',
                  }}
                >
                  {item.label}
                </button>
              )
            })}
          </nav>
        )}
      </main>
    </div>
  )
}
