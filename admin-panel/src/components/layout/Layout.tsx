import { Outlet } from 'react-router-dom'
import { Sidebar } from './Sidebar'
import { useRealtime } from '../../hooks/useRealtime'

export function Layout() {
  useRealtime()

  return (
    <div style={{ display: 'flex', minHeight: '100vh', background: 'var(--bg)' }}>
      <Sidebar />
      <main style={{ flex: 1, minWidth: 0, display: 'flex', flexDirection: 'column', overflow: 'hidden' }}>
        <Outlet />
      </main>
    </div>
  )
}
