interface ButtonProps extends React.ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: 'default' | 'primary' | 'ghost' | 'danger' | 'success'
  size?: 'sm' | 'md'
}

const variantStyles: Record<string, React.CSSProperties> = {
  default:  { background: 'var(--surface)', color: 'var(--ink-2)', border: '1px solid var(--line)' },
  primary:  { background: 'var(--ink)', color: '#fff', border: '1px solid var(--ink)' },
  ghost:    { background: 'transparent', color: 'var(--ink-2)', border: '1px solid transparent' },
  danger:   { background: 'var(--red-soft)', color: 'var(--red)', border: '1px solid transparent' },
  success:  { background: 'var(--green-soft)', color: 'var(--green)', border: '1px solid transparent' },
}

export function Button({ variant = 'default', size = 'md', style, children, disabled, ...props }: ButtonProps) {
  const h = size === 'sm' ? 28 : 34
  const px = size === 'sm' ? 10 : 14
  const fs = size === 'sm' ? 12 : 13
  return (
    <button
      {...props}
      disabled={disabled}
      style={{
        ...variantStyles[variant],
        height: h, padding: `0 ${px}px`, borderRadius: 8,
        fontSize: fs, fontWeight: 600, cursor: disabled ? 'not-allowed' : 'pointer',
        display: 'inline-flex', alignItems: 'center', gap: 6,
        opacity: disabled ? .5 : 1, transition: 'opacity .15s',
        fontFamily: 'inherit',
        ...style,
      }}
    >
      {children}
    </button>
  )
}
