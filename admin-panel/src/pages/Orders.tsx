import { useState } from 'react'
import { useOrders, useOrder, useForceOrderStatus } from '../hooks/useOrders'
import { AR } from '../constants/arabic'
import { can } from '../hooks/usePermissions'
import { TopBar } from '../components/layout/TopBar'
import { Card, CardBody } from '../components/ui/Card'
import { Badge } from '../components/ui/Badge'
import { Button } from '../components/ui/Button'
import { Modal } from '../components/ui/Modal'
import { MoneyDisplay } from '../components/ui/MoneyDisplay'
import { TableSkeleton } from '../components/ui/Skeleton'
import { EmptyState } from '../components/ui/EmptyState'
import { formatArabicDate } from '../utils/dates'
import toast from 'react-hot-toast'

const STATUSES = ['', 'Pending', 'Accepted', 'Preparing', 'OutForDelivery', 'Delivered', 'Cancelled', 'Disputed']

const STATUS_LABEL: Record<string, string> = {
  Pending:        AR.statusPending,
  Accepted:       AR.statusAccepted,
  Preparing:      AR.statusPreparing,
  OutForDelivery: AR.statusOutForDelivery,
  Delivered:      AR.statusDelivered,
  Cancelled:      AR.statusCancelled,
  Disputed:       AR.statusDisputed,
}

const STATUS_VARIANT: Record<string, 'default' | 'green' | 'red' | 'amber' | 'blue' | 'brand'> = {
  Pending:        'amber',
  Accepted:       'blue',
  Preparing:      'blue',
  OutForDelivery: 'brand',
  Delivered:      'green',
  Cancelled:      'red',
  Disputed:       'red',
}

const PAY_LABEL: Record<string, string> = {
  CashOnDelivery: AR.paymentCOD,
  Credit:         AR.paymentCredit,
  Wallet:         AR.paymentWallet,
}

const FORCEABLE = ['Cancelled', 'Delivered', 'Preparing', 'OutForDelivery']

export default function Orders() {
  const [search, setSearch]     = useState('')
  const [status, setStatus]     = useState('')
  const [page, setPage]         = useState(1)
  const [detailId, setDetailId] = useState<string | null>(null)
  const [forceId, setForceId]   = useState<string | null>(null)
  const [forceStatus, setForceStatus] = useState('Cancelled')
  const [forceReason, setForceReason] = useState('')

  const { data, isLoading } = useOrders({ search: search || undefined, status: status || undefined, page })
  const { data: detail, isLoading: detailLoading } = useOrder(detailId)
  const forceMut = useForceOrderStatus()

  const orders = data?.data ?? []
  const pagination = data?.pagination

  async function handleForce() {
    if (!forceId) return
    try {
      await forceMut.mutateAsync({ id: forceId, status: forceStatus, reason: forceReason || undefined })
      toast.success('تم تغيير الحالة')
      setForceId(null)
      setForceReason('')
    } catch {
      toast.error(AR.errorGeneric)
    }
  }

  return (
    <>
      <TopBar title={AR.orders} />

      <div style={{ padding: 24, display: 'flex', flexDirection: 'column', gap: 16, flex: 1, overflow: 'hidden' }}>

        {/* Filters */}
        <div style={{ display: 'flex', gap: 8, alignItems: 'center', flexWrap: 'wrap' }}>
          <input
            value={search}
            onChange={(e) => { setSearch(e.target.value); setPage(1) }}
            placeholder={AR.searchOrders}
            style={{
              height: 34, border: '1px solid var(--line)', borderRadius: 8,
              padding: '0 12px', fontSize: 13, fontFamily: 'inherit',
              background: 'var(--bg)', color: 'var(--ink)', width: 280, outline: 'none',
            }}
          />
          <div style={{ display: 'flex', gap: 4, flexWrap: 'wrap' }}>
            {STATUSES.map((s) => (
              <button
                key={s}
                onClick={() => { setStatus(s); setPage(1) }}
                style={{
                  height: 34, padding: '0 12px', borderRadius: 8,
                  fontSize: 12, fontWeight: 600, cursor: 'pointer', fontFamily: 'inherit',
                  background: status === s ? 'var(--ink)' : 'var(--surface)',
                  color: status === s ? '#fff' : 'var(--ink-2)',
                  border: status === s ? '1px solid var(--ink)' : '1px solid var(--line)',
                }}
              >
                {s ? (STATUS_LABEL[s] ?? s) : AR.all}
              </button>
            ))}
          </div>
        </div>

        {/* Table */}
        <Card style={{ flex: 1, overflow: 'hidden', display: 'flex', flexDirection: 'column' }}>
          <CardBody tight style={{ flex: 1, overflow: 'auto' }}>
            {isLoading ? (
              <TableSkeleton rows={10} />
            ) : orders.length === 0 ? (
              <EmptyState message={AR.noOrders} />
            ) : (
              <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 12.5 }}>
                <thead style={{ position: 'sticky', top: 0, background: 'var(--surface)', zIndex: 1 }}>
                  <tr style={{ borderBottom: '1px solid var(--line-2)' }}>
                    {[AR.orderNumber, AR.date, AR.merchant, AR.retailer, AR.products, AR.amount, AR.status, AR.payment, ''].map((h, i) => (
                      <th key={i} style={{ padding: '10px 14px', textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11, whiteSpace: 'nowrap' }}>{h}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {orders.map((o) => (
                    <tr
                      key={o.id}
                      style={{ borderBottom: '1px solid var(--line-2)', cursor: 'pointer' }}
                      onClick={() => setDetailId(o.id)}
                    >
                      <td style={{ padding: '10px 14px' }}>
                        <span className="num" style={{ fontWeight: 700, color: 'var(--brand)', fontSize: 13 }}>#{o.orderNumber}</span>
                      </td>
                      <td style={{ padding: '10px 14px', color: 'var(--ink-2)', whiteSpace: 'nowrap' }}>
                        {formatArabicDate(o.orderDate)}
                      </td>
                      <td style={{ padding: '10px 14px', fontWeight: 600 }}>{o.merchantName}</td>
                      <td style={{ padding: '10px 14px', color: 'var(--ink-2)' }}>{o.retailerName}</td>
                      <td style={{ padding: '10px 14px' }} className="num">{o.itemCount.toLocaleString('ar-IQ')}</td>
                      <td style={{ padding: '10px 14px' }}>
                        <MoneyDisplay amount={o.finalTotalIQD} bold />
                      </td>
                      <td style={{ padding: '10px 14px' }}>
                        <Badge variant={STATUS_VARIANT[o.status] ?? 'default'}>
                          {STATUS_LABEL[o.status] ?? o.status}
                        </Badge>
                      </td>
                      <td style={{ padding: '10px 14px', color: 'var(--ink-2)', fontSize: 12 }}>
                        {PAY_LABEL[o.paymentMethod] ?? o.paymentMethod}
                      </td>
                      <td style={{ padding: '10px 14px' }} onClick={(e) => e.stopPropagation()}>
                        {can('order.forceStatus') && (
                          <Button
                            size="sm"
                            variant="ghost"
                            onClick={() => { setForceId(o.id); setForceStatus('Cancelled'); setForceReason('') }}
                          >
                            {AR.forceStatus}
                          </Button>
                        )}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            )}
          </CardBody>
        </Card>

        {/* Pagination */}
        {pagination && (pagination.pages ?? 1) > 1 && (
          <div style={{ display: 'flex', gap: 6, justifyContent: 'center', alignItems: 'center' }}>
            <Button size="sm" variant="ghost" disabled={page === 1} onClick={() => setPage((p) => p - 1)}>‹</Button>
            <span style={{ fontSize: 12, color: 'var(--ink-3)' }} className="num">
              {page.toLocaleString('ar-IQ')} / {(pagination.pages ?? 1).toLocaleString('ar-IQ')}
            </span>
            <Button size="sm" variant="ghost" disabled={page >= (pagination.pages ?? 1)} onClick={() => setPage((p) => p + 1)}>›</Button>
          </div>
        )}
      </div>

      {/* Order Detail Modal */}
      <Modal
        open={!!detailId}
        onClose={() => setDetailId(null)}
        title={detail ? `طلب #${detail.orderNumber}` : AR.loading}
        width={620}
      >
        {detailLoading || !detail ? (
          <div style={{ padding: 24 }}><TableSkeleton rows={4} /></div>
        ) : (
          <div style={{ padding: 20, display: 'flex', flexDirection: 'column', gap: 16 }}>
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 12 }}>
              <InfoRow label={AR.merchant} value={detail.merchantName} />
              <InfoRow label={AR.retailer} value={detail.retailerName} />
              <InfoRow label={AR.date} value={formatArabicDate(detail.orderDate)} />
              <InfoRow label={AR.status} value={
                <Badge variant={STATUS_VARIANT[detail.status] ?? 'default'}>
                  {STATUS_LABEL[detail.status] ?? detail.status}
                </Badge>
              } />
              <InfoRow label={AR.payment} value={PAY_LABEL[detail.paymentMethod] ?? detail.paymentMethod} />
              <InfoRow label={AR.amount} value={<MoneyDisplay amount={detail.finalTotalIQD} bold />} />
            </div>

            {detail.deliveryAddress && (
              <InfoRow label="عنوان التسليم" value={detail.deliveryAddress} />
            )}

            <div>
              <div style={{ fontSize: 11, fontWeight: 600, color: 'var(--ink-4)', marginBottom: 8, textTransform: 'uppercase', letterSpacing: '.4px' }}>
                المنتجات
              </div>
              <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 12.5 }}>
                <thead>
                  <tr style={{ borderBottom: '1px solid var(--line-2)' }}>
                    {['المنتج', 'الكمية', 'السعر', 'المجموع'].map((h) => (
                      <th key={h} style={{ padding: '6px 10px', textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11 }}>{h}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {detail.items.map((item) => (
                    <tr key={item.id} style={{ borderBottom: '1px solid var(--line-2)' }}>
                      <td style={{ padding: '8px 10px', fontWeight: 600 }}>{item.productName}</td>
                      <td style={{ padding: '8px 10px' }} className="num">{item.quantity.toLocaleString('ar-IQ')}</td>
                      <td style={{ padding: '8px 10px' }}><MoneyDisplay amount={item.unitPriceIQD} /></td>
                      <td style={{ padding: '8px 10px' }}><MoneyDisplay amount={item.subtotalIQD} bold /></td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>

            {detail.notes && <InfoRow label="ملاحظات" value={detail.notes} />}
            {detail.cancellationReason && <InfoRow label="سبب الإلغاء" value={detail.cancellationReason} />}
          </div>
        )}
      </Modal>

      {/* Force Status Modal */}
      <Modal
        open={!!forceId}
        onClose={() => setForceId(null)}
        title={AR.forceStatus}
        width={400}
        footer={
          <>
            <Button variant="ghost" onClick={() => setForceId(null)}>{AR.cancel}</Button>
            <Button variant="danger" onClick={handleForce} disabled={forceMut.isPending}>
              {forceMut.isPending ? '…' : AR.confirm}
            </Button>
          </>
        }
      >
        <div style={{ padding: 20, display: 'flex', flexDirection: 'column', gap: 14 }}>
          <div>
            <label style={{ fontSize: 12.5, fontWeight: 600, color: 'var(--ink-2)', display: 'block', marginBottom: 6 }}>
              الحالة الجديدة
            </label>
            <select
              value={forceStatus}
              onChange={(e) => setForceStatus(e.target.value)}
              style={{
                width: '100%', height: 36, border: '1px solid var(--line)', borderRadius: 8,
                padding: '0 10px', fontSize: 13, fontFamily: 'inherit',
                background: 'var(--bg)', color: 'var(--ink)', outline: 'none',
              }}
            >
              {FORCEABLE.map((s) => (
                <option key={s} value={s}>{STATUS_LABEL[s]}</option>
              ))}
            </select>
          </div>
          <div>
            <label style={{ fontSize: 12.5, fontWeight: 600, color: 'var(--ink-2)', display: 'block', marginBottom: 6 }}>
              السبب (اختياري)
            </label>
            <textarea
              value={forceReason}
              onChange={(e) => setForceReason(e.target.value)}
              rows={3}
              style={{
                width: '100%', border: '1px solid var(--line)', borderRadius: 8,
                padding: '8px 12px', fontSize: 13, fontFamily: 'inherit',
                background: 'var(--bg)', color: 'var(--ink)', outline: 'none',
                resize: 'vertical', boxSizing: 'border-box',
              }}
            />
          </div>
        </div>
      </Modal>
    </>
  )
}

function InfoRow({ label, value }: { label: string; value: React.ReactNode }) {
  return (
    <div>
      <div style={{ fontSize: 11, fontWeight: 600, color: 'var(--ink-4)', marginBottom: 3, textTransform: 'uppercase', letterSpacing: '.4px' }}>{label}</div>
      <div style={{ fontSize: 13, color: 'var(--ink)' }}>{value}</div>
    </div>
  )
}
