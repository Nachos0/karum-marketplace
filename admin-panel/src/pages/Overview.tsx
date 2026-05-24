import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import {
  AreaChart, Area, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, Legend,
} from 'recharts'
import { useOverview } from '../hooks/useOverview'
import { useRealtimeMetrics } from '../hooks/useRealtimeMetrics'
import { AR } from '../constants/arabic'
import { ROUTES } from '../constants/routes'
import { TopBar } from '../components/layout/TopBar'
import { Card, CardHeader, CardTitle, CardBody } from '../components/ui/Card'
import { KpiCard, KpiStrip } from '../components/ui/KpiCard'
import { KpiStripSkeleton, TableSkeleton } from '../components/ui/Skeleton'
import { EmptyState } from '../components/ui/EmptyState'
import { Badge } from '../components/ui/Badge'
import { MoneyDisplay } from '../components/ui/MoneyDisplay'
import { formatIQD, formatIQDCompact } from '../utils/money'
import { formatArabicDateShort } from '../utils/dates'

const PERIODS = [
  { key: '7d',  label: AR.sevenDays },
  { key: '30d', label: AR.thirtyDays },
  { key: '90d', label: AR.ninetyDays },
  { key: '1y',  label: AR.year },
]


const STATUS_COLOR: Record<string, string> = {
  Pending:          'var(--amber)',
  Accepted:         'var(--blue)',
  Preparing:        'var(--blue)',
  OutForDelivery:   'var(--brand)',
  Delivered:        'var(--green)',
  Cancelled:        'var(--red)',
  Disputed:         'var(--red)',
}

const STATUS_LABEL: Record<string, string> = {
  Pending:        AR.statusPending,
  Accepted:       AR.statusAccepted,
  Preparing:      AR.statusPreparing,
  OutForDelivery: AR.statusOutForDelivery,
  Delivered:      AR.statusDelivered,
  Cancelled:      AR.statusCancelled,
  Disputed:       AR.statusDisputed,
}

export default function Overview() {
  const [period, setPeriod] = useState('30d')
  const { data, isLoading } = useOverview(period)
  const realtime = useRealtimeMetrics().data
  const navigate = useNavigate()

  const kpis = data?.kpis
  const todo = data?.todoItems

  return (
    <>
      <TopBar
        title={AR.overview}
        actions={
          <div style={{ display: 'flex', gap: 4 }}>
            {PERIODS.map((p) => (
              <button
                key={p.key}
                onClick={() => setPeriod(p.key)}
                style={{
                  height: 28, padding: '0 10px', borderRadius: 6, border: 'none',
                  fontSize: 12, fontWeight: 600, cursor: 'pointer', fontFamily: 'inherit',
                  background: period === p.key ? 'var(--ink)' : 'var(--surface-2)',
                  color: period === p.key ? '#fff' : 'var(--ink-2)',
                }}
              >
                {p.label}
              </button>
            ))}
          </div>
        }
      />

      <div style={{ padding: 24, display: 'flex', flexDirection: 'column', gap: 20, overflowY: 'auto', flex: 1 }}>

        {/* KPI Strip */}
        {isLoading || !kpis ? (
          <KpiStripSkeleton />
        ) : (
          <KpiStrip>
            <KpiCard
              label={AR.gmv}
              value={formatIQDCompact(kpis.totalGMV) + ' د.ع'}
              trend={kpis.gmvTrend}
            />
            <KpiCard
              label={AR.commissionRevenue}
              value={formatIQDCompact(kpis.totalCommission) + ' د.ع'}
              trend={kpis.commissionTrend}
            />
            <KpiCard
              label={AR.totalOrders}
              value={kpis.totalOrders.toLocaleString('ar-IQ')}
              trend={kpis.ordersTrend}
            />
            <KpiCard
              label={AR.activeMerchants}
              value={kpis.activeMerchants.toLocaleString('ar-IQ')}
              trend={kpis.merchantsTrend}
            />
            <KpiCard
              label={AR.activeRetailers}
              value={kpis.activeRetailers.toLocaleString('ar-IQ')}
              trend={kpis.retailersTrend}
            />
          </KpiStrip>
        )}

        <RealtimeCapacityPanel data={realtime} />

        <div style={{ display: 'grid', gridTemplateColumns: '1fr 320px', gap: 20 }}>

          {/* GMV Chart */}
          <Card>
            <CardHeader>
              <CardTitle>{AR.gmvByDay}</CardTitle>
            </CardHeader>
            <CardBody>
              {isLoading || !data ? (
                <div style={{ height: 220 }} />
              ) : data.gmvByDay.length === 0 ? (
                <EmptyState message={AR.noData} />
              ) : (
                <ResponsiveContainer width="100%" height={220}>
                  <AreaChart data={data.gmvByDay} margin={{ top: 4, right: 4, left: 0, bottom: 0 }}>
                    <defs>
                      <linearGradient id="gradCurrent" x1="0" y1="0" x2="0" y2="1">
                        <stop offset="5%" stopColor="var(--brand)" stopOpacity={0.18} />
                        <stop offset="95%" stopColor="var(--brand)" stopOpacity={0} />
                      </linearGradient>
                      <linearGradient id="gradPrev" x1="0" y1="0" x2="0" y2="1">
                        <stop offset="5%" stopColor="var(--ink-4)" stopOpacity={0.12} />
                        <stop offset="95%" stopColor="var(--ink-4)" stopOpacity={0} />
                      </linearGradient>
                    </defs>
                    <CartesianGrid strokeDasharray="3 3" stroke="var(--line)" vertical={false} />
                    <XAxis
                      dataKey="date"
                      tickFormatter={(v) => formatArabicDateShort(v)}
                      tick={{ fontSize: 10, fill: 'var(--ink-4)', fontFamily: 'Cairo' }}
                      axisLine={false} tickLine={false}
                      interval="preserveStartEnd"
                    />
                    <YAxis
                      tickFormatter={(v) => formatIQDCompact(v)}
                      tick={{ fontSize: 10, fill: 'var(--ink-4)', fontFamily: 'Cairo' }}
                      axisLine={false} tickLine={false} width={64}
                    />
                    <Tooltip
                      formatter={(v, name) => [formatIQD(Number(v)), name === 'currentIQD' ? AR.thisMonth : AR.prevMonth]}
                      labelFormatter={(l) => formatArabicDateShort(l)}
                      contentStyle={{ fontFamily: 'Cairo', fontSize: 12, border: '1px solid var(--line)', borderRadius: 8 }}
                    />
                    <Legend
                      formatter={(v) => v === 'currentIQD' ? AR.thisMonth : AR.prevMonth}
                      wrapperStyle={{ fontSize: 11, fontFamily: 'Cairo' }}
                    />
                    <Area type="monotone" dataKey="currentIQD" stroke="var(--brand)" strokeWidth={2} fill="url(#gradCurrent)" dot={false} />
                    <Area type="monotone" dataKey="previousIQD" stroke="var(--ink-4)" strokeWidth={1.5} fill="url(#gradPrev)" dot={false} strokeDasharray="4 3" />
                  </AreaChart>
                </ResponsiveContainer>
              )}
            </CardBody>
          </Card>

          {/* Work Queue */}
          <Card>
            <CardHeader>
              <CardTitle>{AR.workQueue}</CardTitle>
            </CardHeader>
            <CardBody tight>
              {isLoading || !todo ? (
                <div style={{ padding: '12px 16px', display: 'flex', flexDirection: 'column', gap: 8 }}>
                  {[1,2,3,4,5].map((i) => (
                    <div key={i} style={{ height: 52, borderRadius: 8, background: 'var(--surface-2)', animation: 'skeleton 1.4s ease infinite' }} />
                  ))}
                </div>
              ) : (
                <div style={{ padding: '8px 12px', display: 'flex', flexDirection: 'column', gap: 6 }}>
                  <TodoItem
                    label={AR.todoPendingVerif(todo.pendingMerchantVerifications)}
                    sub={AR.todoOldestVerif(todo.oldestVerificationDays)}
                    badge={todo.pendingMerchantVerifications > 0 ? AR.todoReview : undefined}
                    badgeVariant="amber"
                    onClick={() => navigate(ROUTES.MERCHANTS + '?tab=pending')}
                    urgent={todo.oldestVerificationDays > 3}
                  />
                  <TodoItem
                    label={AR.todoDisputes(todo.activeDisputes)}
                    sub={AR.todoSla(todo.slaBreachedDisputes)}
                    badge={todo.slaBreachedDisputes > 0 ? AR.todoUrgent : undefined}
                    badgeVariant="red"
                    onClick={() => navigate(ROUTES.DISPUTES)}
                    urgent={todo.slaBreachedDisputes > 0}
                  />
                  <TodoItem
                    label={AR.todoCatalog(todo.pendingProductApprovals)}
                    sub={AR.todoCatalogFrom(todo.pendingProductMerchants)}
                    badge={todo.pendingProductApprovals > 0 ? AR.todoCatalogBadge : undefined}
                    badgeVariant="default"
                    onClick={() => navigate(ROUTES.CATALOG)}
                    urgent={false}
                  />
                  <TodoItem
                    label={AR.todoPayments(todo.scheduledPaymentsCount, formatIQDCompact(todo.scheduledPaymentsTotal) + ' د.ع')}
                    sub={AR.todoPaymentsLabel}
                    onClick={() => navigate(ROUTES.FINANCES)}
                    urgent={false}
                  />
                  <TodoItem
                    label={`${AR.todoExchangeLabel}: ${todo.exchangeRate.toLocaleString('ar-IQ')}`}
                    sub={todo.exchangeRateUpdatedAt ? AR.todoExchangeUpdated(new Date(todo.exchangeRateUpdatedAt).toLocaleDateString('ar-IQ')) : '—'}
                    onClick={() => navigate(ROUTES.EXCHANGE)}
                    urgent={false}
                  />
                </div>
              )}
            </CardBody>
          </Card>
        </div>

        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 20 }}>

          {/* Top Merchants */}
          <Card>
            <CardHeader>
              <CardTitle>{AR.topMerchants}</CardTitle>
            </CardHeader>
            <CardBody tight>
              {isLoading ? (
                <TableSkeleton rows={5} />
              ) : !data?.topMerchants?.length ? (
                <EmptyState message={AR.noMerchants} />
              ) : (
                <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 12.5 }}>
                  <thead>
                    <tr style={{ borderBottom: '1px solid var(--line-2)' }}>
                      {[AR.merchant, AR.volume, AR.commission, AR.totalOrders].map((h) => (
                        <th key={h} style={{ padding: '8px 14px', textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11 }}>{h}</th>
                      ))}
                    </tr>
                  </thead>
                  <tbody>
                    {data.topMerchants.map((m, i) => (
                      <tr
                        key={m.id}
                        onClick={() => navigate(ROUTES.MERCHANTS + `?id=${m.id}`)}
                        style={{ borderBottom: '1px solid var(--line-2)', cursor: 'pointer' }}
                      >
                        <td style={{ padding: '9px 14px' }}>
                          <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                            <span style={{
                              width: 24, height: 24, borderRadius: 6,
                              background: `hsl(${(i * 47) % 360}, 55%, 88%)`,
                              display: 'grid', placeItems: 'center',
                              fontSize: 11, fontWeight: 700, flexShrink: 0,
                              color: `hsl(${(i * 47) % 360}, 45%, 35%)`,
                            }}>{m.avatarInitials}</span>
                            <span style={{ fontWeight: 600 }}>{m.storeName}</span>
                          </div>
                        </td>
                        <td style={{ padding: '9px 14px' }} className="num">
                          <MoneyDisplay amount={m.totalVolumeIQD} />
                        </td>
                        <td style={{ padding: '9px 14px' }} className="num">
                          <MoneyDisplay amount={m.commissionIQD} color="var(--green)" />
                        </td>
                        <td style={{ padding: '9px 14px' }} className="num">
                          {m.totalOrders.toLocaleString('ar-IQ')}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              )}
            </CardBody>
          </Card>

          {/* Order Distribution */}
          <Card>
            <CardHeader>
              <CardTitle>{AR.orderDistribution}</CardTitle>
            </CardHeader>
            <CardBody tight>
              {isLoading ? (
                <div style={{ padding: 16, display: 'flex', flexDirection: 'column', gap: 10 }}>
                  {[1,2,3,4,5].map((i) => (
                    <div key={i} style={{ height: 28, borderRadius: 6, background: 'var(--surface-2)', animation: 'skeleton 1.4s ease infinite' }} />
                  ))}
                </div>
              ) : !data?.orderDistribution?.length ? (
                <EmptyState message={AR.noData} />
              ) : (
                <div style={{ padding: '12px 16px', display: 'flex', flexDirection: 'column', gap: 10 }}>
                  {data.orderDistribution.map((d) => (
                    <div key={d.status}>
                      <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 4, fontSize: 12.5 }}>
                        <span style={{ color: 'var(--ink-2)' }}>{STATUS_LABEL[d.status] ?? d.status}</span>
                        <span style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
                          <span className="num" style={{ color: 'var(--ink-3)', fontSize: 11 }}>{d.count.toLocaleString('ar-IQ')}</span>
                          <span className="num" style={{ fontWeight: 700, fontSize: 12, minWidth: 36, textAlign: 'end' }}>
                            {d.percentage.toLocaleString('ar-IQ', { maximumFractionDigits: 1 })}٪
                          </span>
                        </span>
                      </div>
                      <div style={{ height: 5, borderRadius: 3, background: 'var(--surface-2)', overflow: 'hidden' }}>
                        <div style={{
                          height: '100%', borderRadius: 3,
                          background: STATUS_COLOR[d.status] ?? 'var(--brand)',
                          width: `${d.percentage}%`,
                          transition: 'width .6s ease',
                        }} />
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </CardBody>
          </Card>
        </div>
      </div>
    </>
  )
}

function RealtimeCapacityPanel({ data }: { data?: import('../types').RealtimeMetrics }) {
  const active = data?.activeConnections ?? 0
  const total = Math.max(data?.totalConnections ?? 0, 1)
  const ratio = Math.min(1, active / total)
  const disconnectRate = data?.disconnectRatePerMinute ?? 0
  const reconnectMs = data?.reconnectLatencyAvgMs ?? 0
  const reconnectSamples = data?.reconnectSamples ?? 0
  const eventEntries = Object.entries(data?.eventsByType ?? {}).sort((a, b) => b[1] - a[1]).slice(0, 4)

  return (
    <div
      style={{
        borderRadius: 14,
        border: '1px solid color-mix(in srgb, var(--brand) 35%, var(--line))',
        background:
          'linear-gradient(135deg, color-mix(in srgb, var(--brand) 14%, white), color-mix(in srgb, var(--surface) 85%, var(--brand) 15%))',
        boxShadow: 'var(--shadow-1)',
        padding: 16,
      }}
    >
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 12 }}>
        <div>
          <div style={{ fontSize: 11, color: 'var(--ink-3)', fontWeight: 600 }}>Realtime Capacity</div>
          <div style={{ fontSize: 16, fontWeight: 800, letterSpacing: '-.3px' }}>SignalR + Backplane Health</div>
        </div>
        <Badge variant="blue">{active.toLocaleString('ar-IQ')} حيّ</Badge>
      </div>

      <div style={{ height: 8, borderRadius: 999, background: 'color-mix(in srgb, var(--line) 80%, white)', overflow: 'hidden' }}>
        <div
          style={{
            width: `${Math.max(3, ratio * 100)}%`,
            height: '100%',
            background: ratio > 0.75 ? 'var(--amber)' : 'var(--brand)',
            transition: 'width .35s ease',
          }}
        />
      </div>

      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(5, minmax(0,1fr))', gap: 10, marginTop: 12 }}>
        <MetricMini label="إجمالي الاتصالات" value={(data?.totalConnections ?? 0).toLocaleString('ar-IQ')} />
        <MetricMini label="إجمالي الفصل" value={(data?.totalDisconnections ?? 0).toLocaleString('ar-IQ')} />
        <MetricMini label="الأحداث المنشورة" value={(data?.totalEventsPublished ?? 0).toLocaleString('ar-IQ')} />
        <MetricMini label="معدل الفصل/دقيقة" value={disconnectRate.toLocaleString('ar-IQ', { maximumFractionDigits: 2 })} />
        <MetricMini label="متوسط إعادة الاتصال" value={reconnectSamples > 0 ? `${Math.round(reconnectMs).toLocaleString('ar-IQ')}ms` : '—'} />
      </div>

      {eventEntries.length > 0 && (
        <div style={{ marginTop: 12, display: 'grid', gridTemplateColumns: 'repeat(4, minmax(0,1fr))', gap: 8 }}>
          {eventEntries.map(([k, v]) => (
            <div key={k} style={{ background: 'var(--surface)', border: '1px solid var(--line-2)', borderRadius: 8, padding: '8px 9px' }}>
              <div style={{ fontSize: 10, color: 'var(--ink-3)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{k}</div>
              <div style={{ fontWeight: 800, fontSize: 13 }}>{v.toLocaleString('ar-IQ')}</div>
            </div>
          ))}
        </div>
      )}
    </div>
  )
}

function MetricMini({ label, value }: { label: string; value: string }) {
  return (
    <div style={{ background: 'var(--surface)', border: '1px solid var(--line-2)', borderRadius: 8, padding: '8px 10px' }}>
      <div style={{ fontSize: 10.5, color: 'var(--ink-3)' }}>{label}</div>
      <div style={{ fontWeight: 800, fontSize: 14 }}>{value}</div>
    </div>
  )
}

interface TodoItemProps {
  label: string
  sub: string
  badge?: string
  badgeVariant?: 'red' | 'amber' | 'default' | 'green'
  onClick: () => void
  urgent: boolean
}

function TodoItem({ label, sub, badge, badgeVariant = 'default', onClick, urgent }: TodoItemProps) {
  return (
    <button
      onClick={onClick}
      style={{
        width: '100%', display: 'flex', alignItems: 'center', gap: 10,
        padding: '8px 10px', borderRadius: 8, border: 'none', cursor: 'pointer',
        background: urgent ? 'var(--red-soft)' : 'var(--surface-2)',
        textAlign: 'start', fontFamily: 'inherit',
        transition: 'opacity .15s',
      }}
    >
      <div style={{ flex: 1, minWidth: 0 }}>
        <div style={{ fontSize: 12.5, fontWeight: 600, color: urgent ? 'var(--red)' : 'var(--ink)' }}>{label}</div>
        <div style={{ fontSize: 11, color: 'var(--ink-3)', marginTop: 1 }}>{sub}</div>
      </div>
      {badge && <Badge variant={badgeVariant}>{badge}</Badge>}
      <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="var(--ink-4)" strokeWidth="2" style={{ flexShrink: 0, transform: 'scaleX(-1)' }}>
        <polyline points="9 18 15 12 9 6" />
      </svg>
    </button>
  )
}
