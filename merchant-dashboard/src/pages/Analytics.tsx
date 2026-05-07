import { useState } from 'react'
import { BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer } from 'recharts'
import { useAnalytics } from '../hooks/useAnalytics'
import { AR } from '../constants/arabic'
import { formatIQD, formatIQDCompact } from '../utils/money'
import { KpiCard, KpiStrip } from '../components/ui/KpiCard'
import { KpiStripSkeleton, Skeleton } from '../components/ui/Skeleton'
import { Card, CardHeader, CardTitle, CardBody } from '../components/ui/Card'

const periods = [
  { value: '7d', label: AR.sevenDays },
  { value: '30d', label: AR.thirtyDays },
  { value: '90d', label: AR.ninetyDays },
  { value: '1y', label: AR.year },
]

export function Analytics() {
  const [period, setPeriod] = useState('30d')
  const { data, isLoading } = useAnalytics(period)

  return (
    <div>
      <div style={{ display: 'flex', alignItems: 'flex-end', justifyContent: 'space-between', marginBottom: 22, gap: 20, flexWrap: 'wrap' }}>
        <div>
          <h1 style={{ fontSize: 24, fontWeight: 700, letterSpacing: '-.4px' }}>{AR.analytics}</h1>
          <p style={{ color: 'var(--ink-3)', fontSize: 13.5, marginTop: 4 }}>{AR.analyticsSubtitle}</p>
        </div>
        <div style={{ display: 'inline-flex', background: 'var(--surface-2)', borderRadius: 8, padding: 3, gap: 2 }}>
          {periods.map((p) => (
            <button key={p.value} onClick={() => setPeriod(p.value)} style={{ fontSize: 12, fontWeight: 600, padding: '5px 11px', borderRadius: 6, cursor: 'pointer', fontFamily: 'inherit', border: 'none', transition: '.12s', color: period === p.value ? 'var(--ink)' : 'var(--ink-3)', background: period === p.value ? 'var(--surface)' : 'transparent', boxShadow: period === p.value ? 'var(--shadow-1)' : 'none' }}>
              {p.label}
            </button>
          ))}
        </div>
      </div>

      {isLoading ? (
        <KpiStripSkeleton />
      ) : data ? (
        <KpiStrip>
          <KpiCard label="إجمالي الطلبات" value={data.totalOrders.toLocaleString('ar-IQ')} />
          <KpiCard label="طلبات مكتملة" value={data.deliveredOrders.toLocaleString('ar-IQ')} />
          <KpiCard label="صافي الربح" value={formatIQDCompact(data.netProfitIQD)} />
          <KpiCard label={AR.activeCustomers} value={data.uniqueRetailers.toLocaleString('ar-IQ')} />
        </KpiStrip>
      ) : null}

      <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 18 }}>
        {/* Revenue chart */}
        <Card>
          <CardHeader>
            <CardTitle>الإيرادات اليومية</CardTitle>
          </CardHeader>
          <CardBody>
            {isLoading ? (
              <Skeleton height={240} borderRadius={8} />
            ) : (
              <div style={{ height: 240 }}>
                <ResponsiveContainer width="100%" height="100%">
                  <BarChart data={data?.revenueByDay ?? []} margin={{ top: 4, right: 4, left: 0, bottom: 0 }}>
                    <CartesianGrid strokeDasharray="3 3" stroke="var(--line-2)" vertical={false} />
                    <XAxis dataKey="date" tick={{ fontSize: 10, fill: 'var(--ink-4)', fontFamily: 'Cairo' }} axisLine={false} tickLine={false} />
                    <YAxis tick={{ fontSize: 10, fill: 'var(--ink-4)', fontFamily: 'Cairo' }} axisLine={false} tickLine={false} tickFormatter={formatIQDCompact} width={70} />
                    <Tooltip formatter={(v) => [formatIQD(Number(v)), 'الإيراد']} contentStyle={{ fontFamily: 'Cairo', fontSize: 12, background: 'var(--surface)', border: '1px solid var(--line)', borderRadius: 8 }} />
                    <Bar dataKey="revenueIQD" fill="var(--ink)" radius={[3, 3, 0, 0]} maxBarSize={12} />
                  </BarChart>
                </ResponsiveContainer>
              </div>
            )}
          </CardBody>
        </Card>

        {/* Top products */}
        <Card>
          <CardHeader>
            <CardTitle>أعلى المنتجات مبيعاً</CardTitle>
          </CardHeader>
          <CardBody style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
            {isLoading ? (
              [...Array(5)].map((_, i) => (
                <div key={i}>
                  <Skeleton width="100%" height={13} style={{ marginBottom: 8 }} />
                  <Skeleton width="100%" height={6} />
                </div>
              ))
            ) : data?.topProducts?.length ? (
              data.topProducts.map((p, i) => {
                const pct = data.topProducts[0]?.totalRevenueIQD > 0 ? Math.round((p.totalRevenueIQD / data.topProducts[0].totalRevenueIQD) * 100) : 0
                return (
                  <div key={i}>
                    <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 6, fontSize: 13 }}>
                      <span style={{ whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis', maxWidth: '60%' }}>{p.productName}</span>
                      <span className="num" style={{ fontWeight: 600 }}>{formatIQDCompact(p.totalRevenueIQD)}</span>
                    </div>
                    <div style={{ height: 6, background: 'var(--surface-2)', borderRadius: 4, overflow: 'hidden' }}>
                      <div style={{ height: '100%', width: `${pct}%`, background: 'var(--ink)', borderRadius: 4 }} />
                    </div>
                  </div>
                )
              })
            ) : (
              <div style={{ color: 'var(--ink-3)', fontSize: 13, padding: '20px 0', textAlign: 'center' }}>لا توجد بيانات</div>
            )}
          </CardBody>
        </Card>
      </div>
    </div>
  )
}
