import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { useOverview } from '../hooks/useOverview'
import { AR } from '../constants/arabic'
import { ROUTES } from '../constants/routes'
import { formatIQD } from '../utils/money'
import { formatArabicDateShort } from '../utils/dates'
import { KpiCard, KpiStrip } from '../components/ui/KpiCard'
import { KpiStripSkeleton, Skeleton } from '../components/ui/Skeleton'
import { Card, CardHeader, CardTitle, CardBody } from '../components/ui/Card'
import { Badge } from '../components/ui/Badge'
import { StatusBadge } from '../components/ui/StatusBadge'
import { MoneyDisplay } from '../components/ui/MoneyDisplay'
import { SalesChart } from '../components/ui/SalesChart'
import { EmptyState } from '../components/ui/EmptyState'
import type { OrderStatus } from '../types'

const periods = [
  { value: '7d', label: AR.sevenDays },
  { value: '30d', label: AR.thirtyDays },
  { value: '90d', label: AR.ninetyDays },
  { value: '1y', label: AR.year },
]

export function Overview() {
  const [period, setPeriod] = useState('30d')
  const { data, isLoading, isError, refetch } = useOverview(period)
  const navigate = useNavigate()

  const periodLabel = periods.find(p => p.value === period)?.label ?? ''

  return (
    <div>
      {/* Page header */}
      <div style={{ display: 'flex', alignItems: 'flex-end', justifyContent: 'space-between', marginBottom: 22, gap: 20, flexWrap: 'wrap' }}>
        <div>
          <h1 style={{ fontSize: 24, fontWeight: 700, letterSpacing: '-.4px' }}>{data?.storeName || AR.overview}</h1>
          {data && (
            <p style={{ color: 'var(--ink-3)', fontSize: 13.5, marginTop: 4 }}>
              {period === "1y" ? "ملخّص نشاط متجرك خلال سنة." : AR.overviewSub(periodLabel)}
            </p>
          )}
        </div>
        <div style={{ display: 'inline-flex', background: 'var(--surface-2)', borderRadius: 8, padding: 3, gap: 2 }}>
          {periods.map((p) => (
            <button
              key={p.value} aria-pressed={period === p.value}
              onClick={() => setPeriod(p.value)}
              style={{
                fontSize: 12, fontWeight: 600, padding: '5px 11px', borderRadius: 6, cursor: 'pointer',
                fontFamily: 'inherit', border: 'none', transition: '.12s',
                color: period === p.value ? 'var(--ink)' : 'var(--ink-3)',
                background: period === p.value ? 'var(--surface)' : 'transparent',
                boxShadow: period === p.value ? 'var(--shadow-1)' : 'none',
              }}
            >
              {p.label}
            </button>
          ))}
        </div>
      </div>

      {isError && <p role="alert">تعذر تحميل ملخص المتجر. <button onClick={() => refetch()}>إعادة المحاولة</button></p>}
      {/* KPIs */}
      {isLoading ? (
        <KpiStripSkeleton />
      ) : data ? (
        <KpiStrip>
          <KpiCard
            label={AR.totalSales}
            value={formatIQD(data.kpis.totalSalesIQD)}
            trend={data.kpis.totalSalesTrend}
            trendLabel={AR.vsLastPeriod}
          />
          <KpiCard
            label={AR.totalOrders}
            value={data.kpis.totalOrders.toLocaleString('ar-IQ')}
            trend={data.kpis.ordersTrend}
            trendLabel={AR.vsLastPeriod}
          />
          <KpiCard
            label={AR.avgOrderValue}
            value={formatIQD(data.kpis.avgOrderValueIQD)}
            trend={data.kpis.avgOrderTrend}
            trendLabel={AR.vsLastPeriod}
          />
          <KpiCard
            label={AR.activeCustomers}
            value={data.kpis.activeCustomers.toLocaleString('ar-IQ')}
            trend={data.kpis.customersTrend}
            trendSuffix=""
            trendLabel={AR.vsLastPeriod}
          />
        </KpiStrip>
      ) : null}

      {/* Charts + Todo */}
      <div className="overview-row">
        <Card>
          <CardHeader style={{flexWrap:"wrap", gap:8}}>
            <CardTitle sub={`${AR.completedOnly} · ${periodLabel}`}>
              {AR.salesByDay}
            </CardTitle>
            <div style={{ display: 'flex', gap: 14, fontSize: 12, color: 'var(--ink-3)' }}>
              <span style={{ display: 'inline-flex', alignItems: 'center', gap: 6 }}>
                <span style={{ width: 8, height: 8, borderRadius: 2, background: 'var(--sales)', display: 'inline-block' }} />
                {"الفترة الحالية"}
              </span>
              <span style={{ display: 'inline-flex', alignItems: 'center', gap: 6 }}>
                <span style={{ width: 8, height: 8, borderRadius: 2, background: 'var(--comparison)', display: 'inline-block' }} />
                {"الفترة السابقة"}
              </span>
            </div>
          </CardHeader>
          <CardBody>
            {isLoading ? (
              <Skeleton height={240} borderRadius={8} />
            ) : data?.salesByDay?.length ? (
              <SalesChart data={data.salesByDay} />
            ) : (
              <EmptyState message="لا توجد بيانات مبيعات لهذه الفترة" />
            )}
          </CardBody>
        </Card>

        <Card>
          <CardHeader>
            <CardTitle>{AR.todoTitle}</CardTitle>
            <button
              style={{ display: 'inline-flex', alignItems: 'center', gap: 7, height: 28, padding: '0 10px', borderRadius: 8, fontSize: 12, fontWeight: 500, color: 'var(--ink-2)', border: '1px solid var(--line)', background: 'var(--surface)', cursor: 'pointer', fontFamily: 'inherit' }}
              onClick={() => navigate(ROUTES.ORDERS)}
            >
              {AR.viewAll}
            </button>
          </CardHeader>
          <CardBody tight>
            {isLoading ? (
              <div style={{ padding: '12px 18px' }}>
                {[...Array(4)].map((_, i) => (
                  <div key={i} style={{ display: 'flex', gap: 12, padding: '10px 0', borderBottom: '1px solid var(--line-2)' }}>
                    <Skeleton width={32} height={32} borderRadius={8} />
                    <div style={{ flex: 1 }}>
                      <Skeleton width={140} height={13} />
                      <Skeleton width={100} height={11} style={{ marginTop: 6 }} />
                    </div>
                  </div>
                ))}
              </div>
            ) : data ? (
              <>
                {data.todoItems.pendingOrdersCount > 0 && (
                  <div style={{ padding: '13px 18px', display: 'flex', alignItems: 'center', gap: 12, borderBottom: '1px solid var(--line-2)', cursor: 'pointer' }} onClick={() => navigate(ROUTES.ORDERS)}>
                    <div style={{ width: 32, height: 32, borderRadius: 8, background: 'var(--red-soft)', color: 'var(--red)', display: 'grid', placeItems: 'center', flexShrink: 0 }}>
                      <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M3 7h18l-2 12H5L3 7z" /></svg>
                    </div>
                    <div style={{ flex: 1, minWidth: 0 }}>
                      <div style={{ fontSize: 13.5, fontWeight: 600, color: 'var(--ink)' }}>
                        {AR.todoNewOrders(data.todoItems.pendingOrdersCount)}
                      </div>
                      <div style={{ fontSize: 12, color: 'var(--ink-3)', marginTop: 1 }}>
                        {AR.todoOldestOrder(data.todoItems.oldestPendingMinutes)}
                      </div>
                    </div>
                    <Badge variant="red">{AR.urgent}</Badge>
                  </div>
                )}
                {data.todoItems.lowStockCount > 0 && (
                  <div style={{ padding: '13px 18px', display: 'flex', alignItems: 'center', gap: 12, borderBottom: '1px solid var(--line-2)', cursor: 'pointer' }} onClick={() => navigate(ROUTES.INVENTORY)}>
                    <div style={{ width: 32, height: 32, borderRadius: 8, background: 'var(--amber-soft)', color: 'var(--amber)', display: 'grid', placeItems: 'center', flexShrink: 0 }}>
                      <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><rect x="3" y="3" width="18" height="18" rx="2" /></svg>
                    </div>
                    <div style={{ flex: 1, minWidth: 0 }}>
                      <div style={{ fontSize: 13.5, fontWeight: 600, color: 'var(--ink)' }}>
                        {AR.todoLowStock(data.todoItems.lowStockCount)}
                      </div>
                      <div style={{ fontSize: 12, color: 'var(--ink-3)', marginTop: 1 }}>
                        {data.todoItems.lowStockNames.join(' · ')}
                      </div>
                    </div>
                    <Badge variant="amber">{AR.alert}</Badge>
                  </div>
                )}
                {data.todoItems.newReviewsCount > 0 && (
                  <div style={{ padding: '13px 18px', display: 'flex', alignItems: 'center', gap: 12, borderBottom: '1px solid var(--line-2)' }}>
                    <div style={{ width: 32, height: 32, borderRadius: 8, background: 'var(--blue-soft)', color: 'var(--blue)', display: 'grid', placeItems: 'center', flexShrink: 0 }}>
                      <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M21 11.5a8.4 8.4 0 0 1-.9 3.8 8.5 8.5 0 0 1-7.6 4.7"/><path d="M3 21l1.9-5.7"/></svg>
                    </div>
                    <div style={{ flex: 1, minWidth: 0 }}>
                      <div style={{ fontSize: 13.5, fontWeight: 600, color: 'var(--ink)' }}>
                        {AR.todoNewReviews(data.todoItems.newReviewsCount)}
                      </div>
                      <div style={{ fontSize: 12, color: 'var(--ink-3)', marginTop: 1 }}>
                        متوسط {data.todoItems.avgRating.toLocaleString('ar-IQ')} نجمة
                      </div>
                    </div>
                    <Badge>{AR.newTag}</Badge>
                  </div>
                )}
                {data.todoItems.scheduledPaymentIQD > 0 && (
                  <div style={{ padding: '13px 18px', display: 'flex', alignItems: 'center', gap: 12 }}>
                    <div style={{ width: 32, height: 32, borderRadius: 8, background: 'var(--surface-2)', color: 'var(--ink-2)', display: 'grid', placeItems: 'center', flexShrink: 0 }}>
                      <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><rect x="2" y="5" width="20" height="14" rx="2"/><path d="M2 10h20"/></svg>
                    </div>
                    <div style={{ flex: 1, minWidth: 0 }}>
                      <div style={{ fontSize: 13.5, fontWeight: 600, color: 'var(--ink)' }}>{AR.todoPayment}</div>
                      <div style={{ fontSize: 12, color: 'var(--ink-3)', marginTop: 1 }}>
                        {formatIQD(data.todoItems.scheduledPaymentIQD)}
                        {data.todoItems.scheduledPaymentDate && ` · ${formatArabicDateShort(data.todoItems.scheduledPaymentDate)}`}
                      </div>
                    </div>
                    <Badge variant="green">{AR.confirmed}</Badge>
                  </div>
                )}
                {data.todoItems.pendingOrdersCount === 0 && data.todoItems.lowStockCount === 0 && data.todoItems.newReviewsCount === 0 && data.todoItems.scheduledPaymentIQD === 0 && (
                  <EmptyState message="لا توجد مهام معلقة" />
                )}
              </>
            ) : null}
          </CardBody>
        </Card>
      </div>

      {/* Recent orders + Top products */}
      <div className="overview-row">
        <Card>
          <CardHeader>
            <CardTitle>{AR.recentOrders}</CardTitle>
            <button
              style={{ display: 'inline-flex', alignItems: 'center', gap: 7, height: 28, padding: '0 10px', borderRadius: 8, fontSize: 12, fontWeight: 500, color: 'var(--ink-2)', border: '1px solid var(--line)', background: 'var(--surface)', cursor: 'pointer', fontFamily: 'inherit' }}
              onClick={() => navigate(ROUTES.ORDERS)}
            >
              {AR.allOrders}
            </button>
          </CardHeader>
          <CardBody tight>
            {isLoading ? (
              <div>
                {[...Array(5)].map((_, i) => (
                  <div key={i} style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', display: 'flex', gap: 12 }}>
                    <Skeleton width={90} height={13} />
                    <Skeleton width={120} height={13} />
                    <Skeleton width={60} height={13} style={{ marginInlineStart: 'auto' }} />
                  </div>
                ))}
              </div>
            ) : data?.recentOrders?.length ? (
              <div style={{overflowX:"auto"}}><table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 13 }}>
                <thead>
                  <tr>
                    {[AR.orderNumber, AR.customer, AR.productsCount, AR.status, AR.total].map((h, i) => (
                      <th key={h} style={{ textAlign: i === 4 ? 'end' : 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11.5, letterSpacing: '.4px', textTransform: 'uppercase', padding: '10px 16px', background: 'var(--surface-2)', borderBottom: '1px solid var(--line)', whiteSpace: 'nowrap' }}>
                        {h}
                      </th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {data.recentOrders.map((order) => (
                    <tr key={order.orderNumber}>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', fontFamily: 'IBM Plex Mono, monospace', fontSize: 12, color: 'var(--ink-3)' }}>
                        #{order.orderNumber}
                      </td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }}>
                        <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                          <div style={{ width: 28, height: 28, borderRadius: '50%', background: 'var(--surface-2)', color: 'var(--ink-2)', display: 'grid', placeItems: 'center', fontSize: 11, fontWeight: 700, border: '1px solid var(--line)', flexShrink: 0 }}>
                            {order.retailerInitials}
                          </div>
                          <div>
                            <div style={{ fontSize: 13, fontWeight: 600, color: 'var(--ink)' }}>{order.retailerName}</div>
                            <div style={{ fontSize: 11.5, color: 'var(--ink-4)' }}>{order.neighborhood}</div>
                          </div>
                        </div>
                      </td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }} className="num">
                        {order.productCount.toLocaleString('ar-IQ')} {AR.items}
                      </td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }}>
                        <StatusBadge status={order.status as OrderStatus} />
                      </td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', textAlign: 'end', fontWeight: 600 }} className="num">
                        <MoneyDisplay amount={order.totalIQD} />
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table></div>
            ) : (
              <EmptyState message={AR.noOrders} />
            )}
          </CardBody>
        </Card>

        <Card>
          <CardHeader>
            <CardTitle>{AR.topProducts}</CardTitle>
            <span style={{ color: "var(--ink-3)", fontSize: 13 }}>{periodLabel}</span>
          </CardHeader>
          <CardBody tight>
            {isLoading ? (
              [...Array(5)].map((_, i) => (
                <div key={i} style={{ padding: '13px 18px', display: 'flex', gap: 12, borderBottom: '1px solid var(--line-2)' }}>
                  <Skeleton width={34} height={34} borderRadius={7} />
                  <div style={{ flex: 1 }}>
                    <Skeleton width={120} height={13} />
                    <Skeleton width={80} height={11} style={{ marginTop: 6 }} />
                  </div>
                </div>
              ))
            ) : data?.topProducts?.length ? (
              data.topProducts.map((p, i) => (
                <div key={i} style={{ padding: '13px 18px', display: 'flex', alignItems: 'center', gap: 12, borderBottom: i < data.topProducts.length - 1 ? '1px solid var(--line-2)' : 'none' }}>
                  <div style={{ width: 34, height: 34, borderRadius: 7, background: 'var(--surface-2)', display: 'grid', placeItems: 'center', fontSize: 14, color: 'var(--ink-3)', flexShrink: 0, border: '1px solid var(--line-2)' }}>
                    {(i + 1).toLocaleString('ar-IQ')}
                  </div>
                  <div style={{ flex: 1, minWidth: 0 }}>
                    <div style={{ fontSize: 13, fontWeight: 600, color: 'var(--ink)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
                      {p.nameAr}
                    </div>
                    <div style={{ fontSize: 11.5, color: 'var(--ink-4)', marginTop: 1 }} className="num">
                      {p.unitsSold.toLocaleString('ar-IQ')} {AR.carton} · {p.salesPercentage.toLocaleString('ar-IQ')}٪
                    </div>
                  </div>
                  <div style={{ fontSize: 12, color: 'var(--ink-3)' }} className="num">
                    <MoneyDisplay amount={p.totalSalesIQD} />
                  </div>
                </div>
              ))
            ) : (
              <EmptyState message="لا توجد بيانات مبيعات بعد" />
            )}
          </CardBody>
        </Card>
      </div>
    </div>
  )
}
