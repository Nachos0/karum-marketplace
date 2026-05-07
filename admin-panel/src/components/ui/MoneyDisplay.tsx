import { formatIQD } from '../../utils/money'

interface Props {
  amount: number
  bold?: boolean
  color?: string
  size?: number
}

export function MoneyDisplay({ amount, bold, color, size }: Props) {
  return (
    <span className="num" style={{ fontWeight: bold ? 700 : 400, color, fontSize: size }}>
      {formatIQD(amount)}
    </span>
  )
}
