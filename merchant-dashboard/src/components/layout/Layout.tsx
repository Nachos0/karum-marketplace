import type { ReactNode } from 'react'
import { Sidebar } from './Sidebar'
import { TopBar } from './TopBar'
import { useRealtime } from '../../hooks/useRealtime'

interface LayoutProps {
  children: ReactNode
}

export function Layout({ children }: LayoutProps) {
  useRealtime()

  return (
    <div style={{ display: 'flex', height: '100vh', overflow: 'hidden', width: '100%' }}>
      <Sidebar />
      <main style={{ flex: 1, minWidth: 0, display: 'flex', flexDirection: 'column', height: '100vh', overflow: 'hidden' }}>
        <TopBar />
        <div
          style={{
            flex: 1,
            overflowY: 'auto',
            padding: '28px 28px 60px',
          }}
        >
          {children}
        </div>
      </main>
    </div>
  )
}
