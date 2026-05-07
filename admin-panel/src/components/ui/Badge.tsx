interface BadgeProps {
  variant?: 'default' | 'green' | 'red' | 'amber' | 'blue' | 'brand' | 'purple'
  dot?: boolean
  children: React.ReactNode
}

const styles: Record<string, React.CSSProperties> = {
  default: { background: 'var(--surface-2)', color: 'var(--ink-2)', border: '1px solid var(--line)' },
  green:   { background: 'var(--green-soft)', color: 'var(--green)', border: '1px solid transparent' },
  red:     { background: 'var(--red-soft)', color: 'var(--red)', border: '1px solid transparent' },
  amber:   { background: 'var(--amber-soft)', color: 'var(--amber)', border: '1px solid transparent' },
  blue:    { background: 'var(--blue-soft)', color: 'var(--blue)', border: '1px solid transparent' },
  brand:   { background: 'var(--brand-soft)', color: 'var(--brand)', border: '1px solid transparent' },
  purple:  { background: 'var(--purple-soft)', color: 'var(--purple)', border: '1px solid transparent' },
}

export function Badge({ variant = 'default', dot, children }: BadgeProps) {
  return (
    <span style={{
      ...styles[variant],
      display: 'inline-flex', alignItems: 'center', gap: 5,
      fontSize: 11.5, fontWeight: 600, padding: '3px 8px', borderRadius: 20,
      whiteSpace: 'nowrap', lineHeight: 1.4,
    }}>
      {dot && <span style={{ width: 5, height: 5, borderRadius: '50%', background: 'currentColor', flexShrink: 0 }} />}
      {children}
    </span>
  )
}
