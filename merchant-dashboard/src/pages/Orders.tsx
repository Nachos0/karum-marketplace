import { useState } from 'react'
import toast from 'react-hot-toast'
import { useOrders, useUpdateOrderStatus } from '../hooks/useOrders'
import { AR } from '../constants/arabic'
import { formatIQD } from '../utils/money'
import { formatArabicDateShort, formatTimeAgo } from '../utils/dates'
import { KpiCard, KpiStrip } from '../components/ui/KpiCard'
import { KpiStripSkeleton, TableSkeleton } from '../components/ui/Skeleton'
import { Card, CardHeader, CardTitle, CardBody } from '../components/ui/Card'
import { Badge } from '../components/ui/Badge'
import { StatusBadge } from '../components/ui/StatusBadge'
import { MoneyDisplay } from '../components/ui/MoneyDisplay'
import { EmptyState } from '../components/ui/EmptyState'
import { OrderDetailModal } from '../components/ui/OrderDetailModal'
import { EP } from '../api/endpoints'
import type { Order } from '../types'

type Tab = 'Pending' | 'Accepted' | 'Preparing' | 'OutForDelivery' | 'Delivered'

const tabs: { value: Tab | ''; label: (counts: Record<string, number>) => string }[] = [
  { value: 'Pending', label: (c) => AR.newTab(c.Pending ?? 0) },
  { value: 'Accepted', label: (c) => `مقبولة · ${(c.Accepted ?? 0).toLocaleString('ar-IQ')}` },
  { value: 'Preparing', label: (c) => AR.prepTab(c.Preparing ?? 0) },
  { value: 'OutForDelivery', label: (c) => AR.deliveryTab(c.OutForDelivery ?? 0) },
  { value: 'Delivered', label: (c) => AR.completedTab(c.Delivered ?? 0) },
]

const paymentLabels: Record<string, string> = {
  COD: AR.paymentCOD,
  Credit: AR.paymentCredit,
  Wallet: AR.paymentWallet,
}

const sourceLabels: Record<string, string> = {
  PrivateLink: 'رابط خاص',
  RetailerApp: 'تطبيق التاجر',
  MarketplaceApp: 'السوق',
}

function initials(name: string) {
  return name?.trim().substring(0, 1) ?? '؟'
}

export function Orders() {
  const [tab, setTab] = useState<Tab>('Pending')
  const [search, setSearch] = useState('')
  const [selectedOrder, setSelectedOrder] = useState<Order | null>(null)
  const [exportOpen, setExportOpen] = useState(false)
  const [exporting, setExporting] = useState(false)

  const downloadExcel = async () => {
    setExportOpen(false)
    setExporting(true)
    try {
      const token = localStorage.getItem('karum_token')
      const baseUrl = import.meta.env.VITE_API_URL ?? '/api'
      const res = await fetch(`${baseUrl}${EP.ORDERS_EXPORT}`, {
        headers: { Authorization: `Bearer ${token ?? ''}` },
      })
      if (!res.ok) throw new Error('فشل التصدير')
      const blob = await res.blob()
      const url = URL.createObjectURL(blob)
      const a = document.createElement('a')
      a.href = url; a.download = `كارم-الطلبات-${new Date().toISOString().slice(0, 10)}.xlsx`; a.click()
      URL.revokeObjectURL(url)
    } catch { toast.error('حدث خطأ أثناء التصدير') }
    finally { setExporting(false) }
  }

  const { data: allData, isLoading: allLoading } = useOrders({ pageSize: 100 })
  const { mutate: updateStatus } = useUpdateOrderStatus()

  const allOrders: Order[] = allData?.data ?? []

  const statusCounts: Record<string, number> = {}
  allOrders.forEach((o) => {
    statusCounts[o.status] = (statusCounts[o.status] ?? 0) + 1
  })

  const pendingOrders = allOrders.filter((o) => o.status === 'Pending')
  const tabOrders = allOrders.filter((o) => o.status === tab)

  const pendingTotal = pendingOrders.reduce((s, o) => s + o.finalTotalIQD, 0)
  const activeTotal = allOrders.filter((o) => !['Delivered', 'Cancelled'].includes(o.status))
    .reduce((s, o) => s + o.finalTotalIQD, 0)

  const filteredTabOrders = tabOrders.filter((o) => {
    if (!search) return true
    const q = search.toLowerCase()
    return (
      o.orderNumber.toLowerCase().includes(q) ||
      o.retailerName.toLowerCase().includes(q)
    )
  })

  const handleAccept = (id: string) => {
    updateStatus(
      { id, status: 'Accepted' },
      {
        onSuccess: () => toast.success('تم قبول الطلب ✅'),
      }
    )
  }

  const handleAcceptAll = () => {
    pendingOrders.forEach((o) => handleAccept(o.id))
  }

  const handleReject = (id: string) => {
    updateStatus(
      { id, status: 'Cancelled', note: 'رُفض من قبل التاجر' },
      {
        onSuccess: () => toast.success('تم رفض الطلب'),
      }
    )
  }

  return (
    <div>
      <div style={{ display: 'flex', alignItems: 'flex-end', justifyContent: 'space-between', marginBottom: 22, gap: 20, flexWrap: 'wrap' }}>
        <div>
          <h1 style={{ fontSize: 24, fontWeight: 700, letterSpacing: '-.4px' }}>{AR.orders}</h1>
          <p style={{ color: 'var(--ink-3)', fontSize: 13.5, marginTop: 4 }}>طلبات جديدة بانتظار قبولك — اقبل وأرسل الفاتورة بضغطة.</p>
        </div>
        <div style={{ position: 'relative' }}>
          <button
            onClick={() => setExportOpen((v) => !v)}
            disabled={exporting}
            style={{ display: 'inline-flex', alignItems: 'center', gap: 7, height: 34, padding: '0 12px', borderRadius: 8, fontSize: 13, fontWeight: 500, color: 'var(--ink-2)', border: '1px solid var(--line)', background: 'var(--surface)', cursor: exporting ? 'not-allowed' : 'pointer', fontFamily: 'inherit' }}
          >
            {exporting ? (
              <>
                <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5" style={{ animation: 'spin 1s linear infinite' }}><path d="M21 12a9 9 0 1 1-6.22-8.56" /></svg>
                جاري التصدير...
              </>
            ) : (
              <>
                {AR.exportCsv}
                <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5"><path d="M6 9l6 6 6-6" /></svg>
              </>
            )}
          </button>
          {exportOpen && (
            <>
              <div onClick={() => setExportOpen(false)} style={{ position: 'fixed', inset: 0, zIndex: 90 }} />
              <div style={{ position: 'absolute', top: 38, right: 0, background: 'var(--surface)', border: '1px solid var(--line)', borderRadius: 10, boxShadow: 'var(--shadow-2)', zIndex: 100, minWidth: 160, overflow: 'hidden' }}>
                <button onClick={downloadExcel} style={{ width: '100%', padding: '10px 14px', background: 'none', border: 'none', cursor: 'pointer', fontSize: 13, fontFamily: 'inherit', textAlign: 'start', color: 'var(--ink-2)' }}>
                  📊 تصدير Excel
                </button>
              </div>
            </>
          )}
        </div>
        <style>{`@keyframes spin { to { transform: rotate(360deg); } }`}</style>
      </div>

      {/* Banner for pending orders */}
      {!allLoading && pendingOrders.length > 0 && (
        <div style={{ background: '#0E0E0C', color: '#fff', borderRadius: 14, padding: '18px 22px', display: 'flex', alignItems: 'center', gap: 18, marginBottom: 18 }}>
          <div style={{ width: 46, height: 46, borderRadius: 12, background: 'var(--brand)', display: 'grid', placeItems: 'center', flexShrink: 0 }}>
            <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#fff" strokeWidth="2.2">
              <path d="M3 7h18l-2 12H5L3 7z" /><path d="M8 7V5a4 4 0 0 1 8 0v2" />
            </svg>
          </div>
          <div style={{ flex: 1 }}>
            <div style={{ fontSize: 18, fontWeight: 700 }}>
              {AR.newOrdersBanner(pendingOrders.length)}
            </div>
            <div style={{ fontSize: 13, color: '#bcb6ad', marginTop: 2 }}>
              قيمة إجمالية {formatIQD(pendingTotal)}
            </div>
          </div>
          <button
            onClick={handleAcceptAll}
            style={{ background: 'var(--brand)', color: '#fff', borderRadius: 10, padding: '11px 20px', fontWeight: 700, fontSize: 14, border: 'none', cursor: 'pointer', fontFamily: 'inherit' }}
          >
            {AR.acceptAll}
          </button>
        </div>
      )}

      {/* KPIs */}
      {allLoading ? (
        <KpiStripSkeleton />
      ) : (
        <KpiStrip>
          <KpiCard label={AR.pendingOrders} value={(statusCounts.Pending ?? 0).toLocaleString('ar-IQ')} trendLabel={AR.needsAcceptance} accent />
          <KpiCard label={AR.inPrep} value={(statusCounts.Preparing ?? 0).toLocaleString('ar-IQ')} trendLabel={AR.avgDay} />
          <KpiCard label={AR.outForDelivery} value={(statusCounts.OutForDelivery ?? 0).toLocaleString('ar-IQ')} trendLabel={AR.thisWeek} />
          <KpiCard label={AR.activeOrdersValue} value={formatIQD(activeTotal)} trendLabel={AR.notComplete} />
        </KpiStrip>
      )}

      {/* New orders card stack */}
      <Card>
        <CardHeader>
          <CardTitle sub={AR.newOrdersCardSub}>
            <span style={{ fontSize: 15 }}>{AR.newOrdersCard}</span>
          </CardTitle>
          {/* Tab selector */}
          <div style={{ display: 'inline-flex', background: 'var(--surface-2)', borderRadius: 8, padding: 3, gap: 2 }}>
            {tabs.map((t) => (
              <button
                key={t.value}
                onClick={() => setTab(t.value as Tab)}
                style={{
                  fontSize: 12, fontWeight: 600, padding: '5px 11px', borderRadius: 6, cursor: 'pointer',
                  fontFamily: 'inherit', border: 'none', transition: '.12s',
                  color: tab === t.value ? 'var(--ink)' : 'var(--ink-3)',
                  background: tab === t.value ? 'var(--surface)' : 'transparent',
                  boxShadow: tab === t.value ? 'var(--shadow-1)' : 'none',
                  whiteSpace: 'nowrap',
                }}
              >
                {t.label(statusCounts)}
              </button>
            ))}
          </div>
        </CardHeader>
        <CardBody tight>
          {allLoading ? (
            <TableSkeleton rows={3} />
          ) : tab === 'Pending' && pendingOrders.length === 0 ? (
            <EmptyState message={AR.noOrders} />
          ) : filteredTabOrders.length === 0 ? (
            <EmptyState message="لا توجد طلبات في هذا القسم حالياً." />
          ) : (
            (tab === 'Pending' ? pendingOrders : filteredTabOrders).map((order) => (
              <NewOrderRow
                key={order.id}
                order={order}
                onAccept={() => handleAccept(order.id)}
                onReject={() => handleReject(order.id)}
                onView={() => setSelectedOrder(order)}
              />
            ))
          )}
        </CardBody>
      </Card>

      {/* All orders table */}
      <Card style={{ marginTop: 18 }}>
        <CardHeader>
          <CardTitle>{AR.allOrdersLog}</CardTitle>
          <div style={{ position: 'relative', maxWidth: 280, flex: 1 }}>
            <input
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder={AR.searchOrderPlaceholder}
              style={{ width: '100%', height: 34, border: '1px solid var(--line)', background: 'var(--surface)', borderRadius: 8, padding: '0 32px 0 12px', fontSize: 13, outline: 'none', fontFamily: 'inherit' }}
            />
            <svg style={{ position: 'absolute', top: '50%', transform: 'translateY(-50%)', right: 10, width: 14, height: 14, color: 'var(--ink-4)' }} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
              <circle cx="11" cy="11" r="7" /><path d="M21 21l-4.3-4.3" />
            </svg>
          </div>
        </CardHeader>
        <CardBody tight>
          {allLoading ? (
            <TableSkeleton rows={8} />
          ) : (
            <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 13 }}>
              <thead>
                <tr>
                  {[AR.orderNumber, AR.date, AR.customer, 'المصدر', AR.productsCount, AR.status, AR.payment, AR.total, ''].map((h, i) => (
                    <th key={i} style={{ textAlign: i >= 6 ? 'end' : 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11.5, letterSpacing: '.4px', textTransform: 'uppercase', padding: '10px 16px', background: 'var(--surface-2)', borderBottom: '1px solid var(--line)', whiteSpace: 'nowrap' }}>
                      {h}
                    </th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {allOrders
                  .filter((o) => {
                    if (!search) return true
                    const q = search.toLowerCase()
                    return o.orderNumber.toLowerCase().includes(q) || o.retailerName.toLowerCase().includes(q)
                  })
                  .map((o) => (
                    <tr key={o.id} style={{ cursor: 'pointer' }} onClick={() => setSelectedOrder(o)}>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', fontFamily: 'IBM Plex Mono, monospace', fontSize: 12, color: 'var(--ink-3)' }}>
                        #{o.orderNumber}
                      </td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }} className="num">
                        {formatArabicDateShort(o.orderDate)}
                      </td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }}>
                        <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                          <div style={{ width: 28, height: 28, borderRadius: '50%', background: 'var(--surface-2)', color: 'var(--ink-2)', display: 'grid', placeItems: 'center', fontSize: 11, fontWeight: 700, border: '1px solid var(--line)', flexShrink: 0 }}>
                            {initials(o.retailerName)}
                          </div>
                          <div>
                            <div style={{ fontSize: 13, fontWeight: 600, color: 'var(--ink)' }}>{o.retailerName}</div>
                            {o.retailerNeighborhood && <div style={{ fontSize: 11.5, color: 'var(--ink-4)' }}>{o.retailerNeighborhood}</div>}
                          </div>
                        </div>
                      </td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', color: 'var(--ink-2)' }}>
                        {sourceLabels[o.source ?? 'RetailerApp'] ?? (o.source ?? '—')}
                      </td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }} className="num">
                        {o.itemCount.toLocaleString('ar-IQ')}
                      </td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }}>
                        <StatusBadge status={o.status} />
                      </td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', color: 'var(--ink-2)' }}>
                        {paymentLabels[o.paymentMethod] ?? o.paymentMethod}
                      </td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', textAlign: 'end', fontWeight: 600 }} className="num">
                        <MoneyDisplay amount={o.finalTotalIQD} />
                      </td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', textAlign: 'end' }}>
                        <button
                          onClick={(e) => { e.stopPropagation(); setSelectedOrder(o) }}
                          style={{ display: 'inline-flex', alignItems: 'center', gap: 7, height: 26, padding: '0 8px', borderRadius: 8, fontSize: 12, fontWeight: 500, color: 'var(--ink-2)', border: '1px solid var(--line)', background: 'var(--surface)', cursor: 'pointer', fontFamily: 'inherit' }}
                        >
                          {AR.view}
                        </button>
                      </td>
                    </tr>
                  ))}
              </tbody>
            </table>
          )}
          {!allLoading && allOrders.length === 0 && <EmptyState message={AR.noOrders} />}
        </CardBody>
      </Card>

      <OrderDetailModal
        order={selectedOrder}
        onClose={() => setSelectedOrder(null)}
        onAccept={handleAccept}
        onReject={handleReject}
      />
    </div>
  )
}

interface NewOrderRowProps {
  order: Order
  onAccept: () => void
  onReject: () => void
  onView: () => void
}

function NewOrderRow({ order, onAccept, onReject, onView }: NewOrderRowProps) {
  return (
    <div
      style={{
        display: 'grid',
        gridTemplateColumns: 'auto 1fr auto',
        gap: 18,
        padding: '16px 22px',
        borderTop: '1px solid var(--line-2)',
        alignItems: 'center',
      }}
    >
      <div style={{ width: 40, height: 40, borderRadius: 10, background: 'var(--brand-soft)', color: 'var(--brand)', display: 'grid', placeItems: 'center', fontWeight: 700, fontSize: 15, flexShrink: 0 }}>
        {initials(order.retailerName)}
      </div>
      <div>
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, flexWrap: 'wrap' }}>
          <span style={{ fontWeight: 700, fontSize: 14.5 }}>{order.retailerName}</span>
          {order.status === 'Pending' && <Badge variant="amber" dot>{AR.newOrder}</Badge>}
        </div>
        <div style={{ display: 'flex', flexWrap: 'wrap', gap: '6px 14px', fontSize: 12.5, color: 'var(--ink-3)', marginTop: 3 }}>
          <span style={{ fontFamily: 'IBM Plex Mono, monospace', fontWeight: 600, color: 'var(--ink-2)' }}>#{order.orderNumber}</span>
          <span style={{ width: 3, height: 3, borderRadius: '50%', background: 'var(--ink-3)', alignSelf: 'center' }} />
          <span>{order.retailerNeighborhood || order.retailerPhone}</span>
          <span style={{ width: 3, height: 3, borderRadius: '50%', background: 'var(--ink-3)', alignSelf: 'center' }} />
          <span>{order.itemCount.toLocaleString('ar-IQ')} {AR.items}</span>
          <span style={{ width: 3, height: 3, borderRadius: '50%', background: 'var(--ink-3)', alignSelf: 'center' }} />
          <span>{paymentLabels[order.paymentMethod] ?? order.paymentMethod}</span>
          <span style={{ width: 3, height: 3, borderRadius: '50%', background: 'var(--ink-3)', alignSelf: 'center' }} />
          <span>{formatTimeAgo(order.orderDate)}</span>
        </div>
        <div style={{ display: 'flex', gap: 6, marginTop: 8, flexWrap: 'wrap' }}>
          {order.items.slice(0, 3).map((item) => (
            <span key={item.id} style={{ fontSize: 11.5, color: 'var(--ink-2)', background: 'var(--surface-2)', padding: '3px 8px', borderRadius: 5, border: '1px solid var(--line-2)' }}>
              {item.productName} ×{item.quantity.toLocaleString('ar-IQ')}
            </span>
          ))}
        </div>
      </div>
      <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
        <span style={{ fontFamily: 'IBM Plex Mono, monospace', fontWeight: 700, fontSize: 15, color: 'var(--ink)', marginInlineEnd: 14 }} className="num">
          {formatIQD(order.finalTotalIQD)}
        </span>
        {order.status === 'Pending' && (
          <>
            <button
              onClick={onAccept}
              style={{ background: 'var(--green)', color: '#fff', borderRadius: 8, height: 36, padding: '0 16px', fontWeight: 600, fontSize: 13, display: 'inline-flex', alignItems: 'center', gap: 6, whiteSpace: 'nowrap', border: 'none', cursor: 'pointer', fontFamily: 'inherit' }}
            >
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5"><path d="M20 6L9 17l-5-5" /></svg>
              {AR.accept}
            </button>
            <button
              onClick={onView}
              style={{ background: 'var(--ink)', color: '#fff', borderRadius: 8, height: 36, padding: '0 14px', fontWeight: 600, fontSize: 13, display: 'inline-flex', alignItems: 'center', gap: 6, whiteSpace: 'nowrap', border: 'none', cursor: 'pointer', fontFamily: 'inherit' }}
            >
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M6 2h9l5 5v15a1 1 0 01-1 1H6a1 1 0 01-1-1V3a1 1 0 011-1z"/><path d="M14 2v6h6M9 13h6M9 17h6"/></svg>
              {AR.invoice}
            </button>
            <button
              onClick={onReject}
              title={AR.reject}
              style={{ background: 'transparent', color: 'var(--ink-2)', border: '1px solid var(--line)', borderRadius: 8, height: 36, width: 36, display: 'grid', placeItems: 'center', cursor: 'pointer', fontFamily: 'inherit' }}
            >
              <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M18 6L6 18M6 6l12 12" /></svg>
            </button>
          </>
        )}
        {order.status !== 'Pending' && (
          <button
            onClick={onView}
            style={{ display: 'inline-flex', alignItems: 'center', gap: 7, height: 34, padding: '0 12px', borderRadius: 8, fontSize: 13, fontWeight: 500, color: 'var(--ink-2)', border: '1px solid var(--line)', background: 'var(--surface)', cursor: 'pointer', fontFamily: 'inherit' }}
          >
            {AR.view}
          </button>
        )}
      </div>
    </div>
  )
}
