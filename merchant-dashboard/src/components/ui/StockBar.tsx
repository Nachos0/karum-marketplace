interface StockBarProps {
  current: number
  min: number
}

export function StockBar({ current, min }: StockBarProps) {
  const pct = min > 0 ? Math.min(100, Math.round((current / (min * 2)) * 100)) : 100
  const color = current === 0 ? 'var(--red)' : current <= min ? 'var(--amber)' : 'var(--green)'

  return (
    <div style={{ height: 6, background: 'var(--surface-2)', borderRadius: 4, overflow: 'hidden', width: 80 }}>
      <div style={{ height: '100%', width: `${pct}%`, background: color, borderRadius: 4 }} />
    </div>
  )
}
