import { formatIQD } from '../../utils/money'

interface MoneyDisplayProps {
  amount: number
  color?: string
  size?: number
  bold?: boolean
}

export function MoneyDisplay({ amount, color, size = 13, bold = false }: MoneyDisplayProps) {
  return (
    <span
      className="num"
      style={{
        fontWeight: bold ? 700 : 600,
        fontSize: size,
        color: color ?? 'var(--ink)',
      }}
    >
      {formatIQD(amount)}
    </span>
  )
}
