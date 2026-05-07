import type { ButtonHTMLAttributes, ReactNode } from 'react'

type BtnVariant = 'default' | 'primary' | 'ghost' | 'danger' | 'accept'

interface ButtonProps extends ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: BtnVariant
  size?: 'sm' | 'md'
  children: ReactNode
}

const variantStyles: Record<BtnVariant, React.CSSProperties> = {
  default: {
    background: 'var(--surface)',
    color: 'var(--ink-2)',
    border: '1px solid var(--line)',
  },
  primary: {
    background: 'var(--ink)',
    color: '#fff',
    border: '1px solid var(--ink)',
  },
  ghost: {
    background: 'transparent',
    color: 'var(--ink-2)',
    border: '1px solid var(--line)',
  },
  danger: {
    background: 'transparent',
    color: 'var(--red)',
    border: '1px solid var(--line)',
  },
  accept: {
    background: 'var(--green)',
    color: '#fff',
    border: 'none',
  },
}

const sizeStyles: Record<'sm' | 'md', React.CSSProperties> = {
  sm: { height: 28, padding: '0 10px', fontSize: 12 },
  md: { height: 34, padding: '0 12px', fontSize: 13 },
}

export function Button({ variant = 'default', size = 'md', children, style, ...props }: ButtonProps) {
  return (
    <button
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        gap: 7,
        borderRadius: 8,
        fontWeight: 500,
        cursor: 'pointer',
        fontFamily: 'inherit',
        transition: '.12s',
        whiteSpace: 'nowrap',
        ...variantStyles[variant],
        ...sizeStyles[size],
        ...style,
      }}
      {...props}
    >
      {children}
    </button>
  )
}
