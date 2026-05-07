interface CardProps { children: React.ReactNode; style?: React.CSSProperties }
interface CardBodyProps { children: React.ReactNode; tight?: boolean; style?: React.CSSProperties }
interface CardTitleProps { children: React.ReactNode; sub?: string }

export function Card({ children, style }: CardProps) {
  return (
    <div style={{
      background: 'var(--surface)', border: '1px solid var(--line)',
      borderRadius: 'var(--radius-lg)', overflow: 'hidden',
      boxShadow: 'var(--shadow-1)', ...style,
    }}>
      {children}
    </div>
  )
}

export function CardHeader({ children }: { children: React.ReactNode }) {
  return (
    <div style={{
      display: 'flex', alignItems: 'center', justifyContent: 'space-between',
      padding: '14px 18px', borderBottom: '1px solid var(--line-2)',
    }}>
      {children}
    </div>
  )
}

export function CardTitle({ children, sub }: CardTitleProps) {
  return (
    <div>
      <div style={{ fontWeight: 700, fontSize: 14, letterSpacing: '-.2px' }}>{children}</div>
      {sub && <div style={{ fontSize: 12, color: 'var(--ink-3)', marginTop: 2 }}>{sub}</div>}
    </div>
  )
}

export function CardBody({ children, tight, style }: CardBodyProps) {
  return (
    <div style={tight ? style : { padding: 18, ...style }}>
      {children}
    </div>
  )
}
