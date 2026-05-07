import type { ReactNode } from 'react'

type BadgeVariant = 'default' | 'green' | 'red' | 'amber' | 'blue' | 'brand'

interface BadgeProps {
  variant?: BadgeVariant
  children: ReactNode
  dot?: boolean
}

const styles: Record<BadgeVariant, React.CSSProperties> = {
  default: { background: 'var(--surface-2)', color: 'var(--ink-2)' },
  green: { background: 'var(--green-soft)', color: 'var(--green)' },
  red: { background: 'var(--red-soft)', color: 'var(--red)' },
  amber: { background: 'var(--amber-soft)', color: 'var(--amber)' },
  blue: { background: 'var(--blue-soft)', color: 'var(--blue)' },
  brand: { background: 'var(--brand-soft)', color: 'var(--brand)' },
}

export function Badge({ variant = 'default', children, dot }: BadgeProps) {
  return (
    <span
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        gap: 5,
        fontSize: 11.5,
        fontWeight: 600,
        padding: '2px 8px',
        borderRadius: 20,
        ...styles[variant],
      }}
    >
      {dot && (
        <span
          style={{
            width: 6,
            height: 6,
            borderRadius: '50%',
            background: 'currentColor',
            flexShrink: 0,
          }}
        />
      )}
      {children}
    </span>
  )
}
