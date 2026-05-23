import { useEffect } from 'react'
import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom'
import { initFontSize } from './hooks/useFontSize'
import { ROUTES } from './constants/routes'
import { useAuthStore } from './store/authStore'
import { Layout } from './components/layout/Layout'
import { canAccessRoute } from './hooks/usePermissions'
import Login from './pages/Login'
import Overview from './pages/Overview'
import Orders from './pages/Orders'
import Disputes from './pages/Disputes'
import Support from './pages/Support'
import Merchants from './pages/Merchants'
import Retailers from './pages/Retailers'
import Catalog from './pages/Catalog'
import Finances from './pages/Finances'
import Exchange from './pages/Exchange'
import Referrals from './pages/Referrals'
import Promotions from './pages/Promotions'
import Reports from './pages/Reports'
import AuditLog from './pages/AuditLog'
import Team from './pages/Team'
import Settings from './pages/Settings'

function RequireAuth({ children }: { children: React.ReactNode }) {
  const isAuthenticated = useAuthStore((s) => s.isAuthenticated)
  if (!isAuthenticated) return <Navigate to={ROUTES.LOGIN} replace />
  return <>{children}</>
}

function Guarded({ path, element }: { path: string; element: React.ReactNode }) {
  return canAccessRoute(path) ? <>{element}</> : <Navigate to={ROUTES.OVERVIEW} replace />
}

export default function App() {
  useEffect(() => { initFontSize() }, [])
  return (
    <BrowserRouter>
      <Routes>
        <Route path={ROUTES.LOGIN} element={<Login />} />
        <Route
          element={
            <RequireAuth>
              <Layout />
            </RequireAuth>
          }
        >
          <Route path={ROUTES.OVERVIEW}   element={<Overview />} />
          <Route path={ROUTES.ORDERS}     element={<Guarded path={ROUTES.ORDERS}     element={<Orders />} />} />
          <Route path={ROUTES.DISPUTES}   element={<Guarded path={ROUTES.DISPUTES}   element={<Disputes />} />} />
          <Route path={ROUTES.SUPPORT}    element={<Guarded path={ROUTES.SUPPORT}    element={<Support />} />} />
          <Route path={ROUTES.MERCHANTS}  element={<Guarded path={ROUTES.MERCHANTS}  element={<Merchants />} />} />
          <Route path={ROUTES.RETAILERS}  element={<Guarded path={ROUTES.RETAILERS}  element={<Retailers />} />} />
          <Route path={ROUTES.CATALOG}    element={<Guarded path={ROUTES.CATALOG}    element={<Catalog />} />} />
          <Route path={ROUTES.FINANCES}   element={<Guarded path={ROUTES.FINANCES}   element={<Finances />} />} />
          <Route path={ROUTES.EXCHANGE}   element={<Guarded path={ROUTES.EXCHANGE}   element={<Exchange />} />} />
          <Route path={ROUTES.REFERRALS}  element={<Guarded path={ROUTES.REFERRALS}  element={<Referrals />} />} />
          <Route path={ROUTES.PROMOTIONS} element={<Guarded path={ROUTES.PROMOTIONS} element={<Promotions />} />} />
          <Route path={ROUTES.REPORTS}    element={<Guarded path={ROUTES.REPORTS}    element={<Reports />} />} />
          <Route path={ROUTES.AUDIT_LOG}  element={<Guarded path={ROUTES.AUDIT_LOG}  element={<AuditLog />} />} />
          <Route path={ROUTES.TEAM}       element={<Guarded path={ROUTES.TEAM}       element={<Team />} />} />
          <Route path={ROUTES.SETTINGS}   element={<Guarded path={ROUTES.SETTINGS}   element={<Settings />} />} />
          <Route path="*" element={<Navigate to={ROUTES.OVERVIEW} replace />} />
        </Route>
      </Routes>
    </BrowserRouter>
  )
}
