import { AR } from '../../constants/arabic'

interface TopBarProps {
  title: string
  actions?: React.ReactNode
}

export function TopBar({ title, actions }: TopBarProps) {
  return (
    <header style={{
      height: 'var(--topbar-h)', flexShrink: 0,
      borderBottom: '1px solid var(--line-2)',
      display: 'flex', alignItems: 'center',
      padding: '0 24px', gap: 12,
      background: 'var(--bg)',
      position: 'sticky', top: 0, zIndex: 100,
    }}>
      <h1 style={{ fontSize: 15, fontWeight: 700, margin: 0, flex: 1 }}>{title}</h1>

      {actions && <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>{actions}</div>}

      {/* Production badge */}
      <div style={{
        display: 'flex', alignItems: 'center', gap: 5,
        background: 'var(--green-soft)', color: 'var(--green)',
        borderRadius: 6, padding: '3px 8px', fontSize: 11, fontWeight: 700,
      }}>
        <span style={{
          width: 6, height: 6, borderRadius: '50%',
          background: 'var(--green)', display: 'inline-block',
          animation: 'pulse 2s infinite',
        }} />
        {AR.production}
      </div>
    </header>
  )
}
