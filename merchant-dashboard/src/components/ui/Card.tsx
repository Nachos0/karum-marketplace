import type { ReactNode, CSSProperties } from 'react'

interface CardProps {
  children: ReactNode
  style?: CSSProperties
  className?: string
}

export function Card({ children, style, className }: CardProps) {
  return (
    <div
      className={className}
      style={{
        background: 'var(--surface)',
        border: '1px solid var(--line)',
        borderRadius: 'var(--radius-lg)',
        overflow: 'hidden',
        ...style,
      }}
    >
      {children}
    </div>
  )
}

interface CardHeaderProps {
  children: ReactNode
  style?: CSSProperties
}

export function CardHeader({ children, style }: CardHeaderProps) {
  return (
    <div
      style={{
        padding: '14px 18px',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'space-between',
        borderBottom: '1px solid var(--line-2)',
        ...style,
      }}
    >
      {children}
    </div>
  )
}

interface CardTitleProps {
  children: ReactNode
  sub?: string
}

export function CardTitle({ children, sub }: CardTitleProps) {
  return (
    <div>
      <div style={{ fontSize: 14, fontWeight: 600, letterSpacing: '-0.1px', display: 'flex', alignItems: 'center', gap: 8 }}>
        {children}
      </div>
      {sub && <div style={{ fontSize: 12.5, color: 'var(--ink-3)', marginTop: 2 }}>{sub}</div>}
    </div>
  )
}

interface CardBodyProps {
  children: ReactNode
  tight?: boolean
  style?: CSSProperties
}

export function CardBody({ children, tight, style }: CardBodyProps) {
  return (
    <div style={{ padding: tight ? 0 : 18, ...style }}>
      {children}
    </div>
  )
}
