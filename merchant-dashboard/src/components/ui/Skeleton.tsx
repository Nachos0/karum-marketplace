import type { CSSProperties } from 'react'

interface SkeletonProps {
  width?: number | string
  height?: number | string
  style?: CSSProperties
  borderRadius?: number | string
}

export function Skeleton({ width = '100%', height = 16, style, borderRadius = 6 }: SkeletonProps) {
  return (
    <div
      className="skeleton"
      style={{ width, height, borderRadius, flexShrink: 0, ...style }}
    />
  )
}

export function KpiStripSkeleton() {
  return (
    <div
      style={{
        display: 'grid',
        gridTemplateColumns: 'repeat(4,1fr)',
        gap: 1,
        background: 'var(--line)',
        border: '1px solid var(--line)',
        borderRadius: 'var(--radius-lg)',
        overflow: 'hidden',
        marginBottom: 24,
      }}
    >
      {[...Array(4)].map((_, i) => (
        <div key={i} style={{ background: 'var(--surface)', padding: '18px 20px' }}>
          <Skeleton width={80} height={12} />
          <Skeleton width={120} height={28} style={{ marginTop: 10 }} />
          <Skeleton width={60} height={11} style={{ marginTop: 8 }} />
        </div>
      ))}
    </div>
  )
}

export function TableSkeleton({ rows = 5 }: { rows?: number }) {
  return (
    <div style={{ padding: '0 0' }}>
      {[...Array(rows)].map((_, i) => (
        <div key={i} style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', display: 'flex', gap: 16 }}>
          <Skeleton width={80} height={14} />
          <Skeleton width={120} height={14} />
          <Skeleton width={80} height={14} />
          <Skeleton width={60} height={14} style={{ marginInlineStart: 'auto' }} />
        </div>
      ))}
    </div>
  )
}
