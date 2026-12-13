interface DeltaProps {
  value: number
  suffix?: string
}

function Delta({ value, suffix = '٪' }: DeltaProps) {
  const up = value >= 0
  return (
    <span
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        gap: 2,
        fontWeight: 600,
        fontSize: 12,
        color: up ? 'var(--green)' : 'var(--red)',
      }}
    >
      <svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="3">
        {up
          ? <path d="M7 14l5-5 5 5" />
          : <path d="M7 10l5 5 5-5" />
        }
      </svg>
      {Math.abs(value).toLocaleString('ar-IQ')}{suffix}
    </span>
  )
}

interface KpiCardProps {
  label: string
  value: string
  trend?: number
  trendLabel?: string
  trendSuffix?: string
  accent?: boolean
}

export function KpiCard({ label, value, trend, trendLabel, trendSuffix, accent }: KpiCardProps) {
  return (
    <div style={{ background: 'var(--surface)', padding: 'clamp(10px, 1.35vw, 18px)', minWidth: 0 }}>
      <div style={{ fontSize: 12.5, color: 'var(--ink-3)', fontWeight: 500 }}>{label}</div>
      <div
        style={{
          fontSize: 'clamp(17px, 1.8vw, 26px)', overflowWrap: 'anywhere',
          fontWeight: 700,
          letterSpacing: '-0.5px',
          marginTop: 6,
          color: accent ? 'var(--brand)' : 'var(--ink)',
        }}
        className="num"
      >
        {value}
      </div>
      {(trend !== undefined || trendLabel) && (
        <div style={{ display: 'flex', alignItems: 'center', flexWrap: 'wrap', gap: 6, marginTop: 6, fontSize: 12, color: 'var(--ink-3)' }}>
          {trend !== undefined && <Delta value={trend} suffix={trendSuffix} />}
          {trendLabel && <span>{trendLabel}</span>}
        </div>
      )}
    </div>
  )
}

interface KpiStripProps {
  children: React.ReactNode
}

export function KpiStrip({ children }: KpiStripProps) {
  return (
    <div
      style={{
        display: 'grid',
        gridTemplateColumns: 'var(--metric-columns, repeat(4, minmax(0, 1fr)))',
        gap: 1,
        background: 'var(--line)',
        border: '1px solid var(--line)',
        borderRadius: 'var(--radius-lg)',
        overflow: 'hidden',
        marginBottom: 24,
      }}
    >
      {children}
    </div>
  )
}
