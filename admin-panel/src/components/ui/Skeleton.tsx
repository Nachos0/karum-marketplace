interface SkeletonProps {
  height?: number | string
  width?: number | string
  borderRadius?: number
  style?: React.CSSProperties
}

export function Skeleton({ height = 16, width = '100%', borderRadius = 6, style }: SkeletonProps) {
  return <div className="skeleton" style={{ height, width, borderRadius, ...style }} />
}

export function KpiStripSkeleton() {
  return (
    <div style={{ display: 'grid', gridTemplateColumns: 'repeat(5, 1fr)', gap: 14, marginBottom: 22 }}>
      {Array.from({ length: 5 }).map((_, i) => (
        <div key={i} style={{ background: 'var(--surface)', border: '1px solid var(--line)', borderRadius: 'var(--radius-lg)', padding: '16px 18px' }}>
          <Skeleton height={12} width="60%" style={{ marginBottom: 10 }} />
          <Skeleton height={28} width="80%" style={{ marginBottom: 8 }} />
          <Skeleton height={10} width="50%" />
        </div>
      ))}
    </div>
  )
}

export function TableSkeleton({ rows = 6 }: { rows?: number }) {
  return (
    <div style={{ padding: '4px 0' }}>
      {Array.from({ length: rows }).map((_, i) => (
        <div key={i} style={{ display: 'flex', gap: 12, padding: '14px 18px', borderBottom: '1px solid var(--line-2)' }}>
          <Skeleton height={14} width="8%" />
          <Skeleton height={14} width="20%" />
          <Skeleton height={14} width="16%" />
          <Skeleton height={14} width="16%" />
          <Skeleton height={14} width="12%" />
          <Skeleton height={14} width="12%" />
        </div>
      ))}
    </div>
  )
}
