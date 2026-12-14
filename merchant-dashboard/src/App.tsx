import { lazy, Suspense, useEffect } from 'react'
import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom'
import { initFontSize } from './hooks/useFontSize'
import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { Toaster } from 'react-hot-toast'
import { useAuthStore } from './store/authStore'
import { Layout } from './components/layout/Layout'
import { Login } from './pages/Login'
import { Overview } from './pages/Overview'
import { ROUTES } from './constants/routes'

const Orders = lazy(() => import('./pages/Orders').then((module) => ({ default: module.Orders })))
const Products = lazy(() => import('./pages/Products').then((module) => ({ default: module.Products })))
const Inventory = lazy(() =>
  import('./pages/Inventory').then((module) => ({ default: module.Inventory })),
)
const Customers = lazy(() =>
  import('./pages/Customers').then((module) => ({ default: module.Customers })),
)
const Promotions = lazy(() =>
  import('./pages/Promotions').then((module) => ({ default: module.Promotions })),
)
const Finances = lazy(() => import('./pages/Finances').then((module) => ({ default: module.Finances })))
const Analytics = lazy(() =>
  import('./pages/Analytics').then((module) => ({ default: module.Analytics })),
)
const Settings = lazy(() => import('./pages/Settings').then((module) => ({ default: module.Settings })))

const qc = new QueryClient({
  defaultOptions: {
    queries: {
      retry: 1,
      refetchOnWindowFocus: false,
    },
  },
})

function AuthGuard({ children }: { children: React.ReactNode }) {
  const isAuthenticated = useAuthStore((s) => s.isAuthenticated)
  if (!isAuthenticated) return <Navigate to={ROUTES.LOGIN} replace />
  return <>{children}</>
}

export default function App() {
  useEffect(() => {
    initFontSize()
  }, [])
  return (
    <QueryClientProvider client={qc}>
      <BrowserRouter>
        <Routes>
          <Route path={ROUTES.LOGIN} element={<Login />} />
          <Route
            path="/*"
            element={
              <AuthGuard>
                <Layout>
                  <Suspense fallback={<p role="status">جارٍ التحميل…</p>}>
                    <Routes>
                      <Route path={ROUTES.OVERVIEW} element={<Overview />} />
                      <Route path={ROUTES.ORDERS} element={<Orders />} />
                      <Route path={ROUTES.PRODUCTS} element={<Products />} />
                      <Route path={ROUTES.INVENTORY} element={<Inventory />} />
                      <Route path={ROUTES.CUSTOMERS} element={<Customers />} />
                      <Route path={ROUTES.PROMOTIONS} element={<Promotions />} />
                      <Route path={ROUTES.PAYMENTS} element={<Finances />} />
                      <Route path={ROUTES.ANALYTICS} element={<Analytics />} />
                      <Route path={ROUTES.SETTINGS} element={<Settings />} />
                      <Route path="*" element={<Navigate to={ROUTES.OVERVIEW} replace />} />
                    </Routes>
                  </Suspense>
                </Layout>
              </AuthGuard>
            }
          />
        </Routes>
      </BrowserRouter>
      <Toaster
        position="bottom-center"
        toastOptions={{
          style: {
            fontFamily: 'Cairo, sans-serif',
            fontSize: 13.5,
            direction: 'rtl',
          },
          success: { iconTheme: { primary: '#22c55e', secondary: '#fff' } },
          error: { iconTheme: { primary: '#ef4444', secondary: '#fff' } },
        }}
      />
    </QueryClientProvider>
  )
}
