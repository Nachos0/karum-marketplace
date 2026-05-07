interface KpiCardProps {
  label: string
  value: string
  trend?: number
  trendLabel?: string
  trendSuffix?: string
  accent?: boolean
}

export function KpiStrip({ children }: { children: React.ReactNode }) {
  return (
    <div style={{
      display: 'grid',
      gridTemplateColumns: 'repeat(5, 1fr)',
      gap: 14,
      marginBottom: 22,
    }}>
      {children}
    </div>
  )
}

export function KpiCard({ label, value, trend, trendLabel, trendSuffix, accent }: KpiCardProps) {
  const hasNumericTrend = trend !== undefined
  const up = (trend ?? 0) >= 0
  return (
    <div style={{
      background: 'var(--surface)', border: `1px solid ${accent ? 'var(--amber)' : 'var(--line)'}`,
      borderRadius: 'var(--radius-lg)', padding: '16px 18px',
      boxShadow: 'var(--shadow-1)',
    }}>
      <div style={{ fontSize: 12, color: 'var(--ink-3)', fontWeight: 500, marginBottom: 6 }}>{label}</div>
      <div style={{ fontSize: 22, fontWeight: 800, letterSpacing: '-.5px', lineHeight: 1.1 }}>{value}</div>
      {(hasNumericTrend || trendLabel) && (
        <div style={{ fontSize: 11.5, marginTop: 8, display: 'flex', alignItems: 'center', gap: 4 }}>
          {hasNumericTrend && (
            <span style={{ color: up ? 'var(--green)' : 'var(--red)', display: 'flex', alignItems: 'center', gap: 2 }}>
              {up ? '↑' : '↓'} {Math.abs(trend!).toLocaleString('ar-IQ')}{trendSuffix ?? '٪'}
            </span>
          )}
          {trendLabel && <span style={{ color: 'var(--ink-3)' }}>{trendLabel}</span>}
        </div>
      )}
    </div>
  )
}
