import { useState } from 'react'
import toast from 'react-hot-toast'
import { useInventoryAlerts } from '../hooks/useInventory'
import { useProducts, useUpdateStock } from '../hooks/useProducts'
import { AR } from '../constants/arabic'
import { KpiCard, KpiStrip } from '../components/ui/KpiCard'
import { KpiStripSkeleton, TableSkeleton } from '../components/ui/Skeleton'
import { Card, CardHeader, CardTitle, CardBody } from '../components/ui/Card'
import { Badge } from '../components/ui/Badge'
import { EmptyState } from '../components/ui/EmptyState'

export function Inventory() {
  const { data: alerts, isLoading } = useInventoryAlerts()
  const { data: productsData } = useProducts(1, 200)
  const { mutate: updateStock } = useUpdateStock()
  const [editId, setEditId] = useState<string | null>(null)
  const [editQty, setEditQty] = useState('')

  const products = productsData?.data ?? []
  const total = products.length
  const available = products.filter((p) => p.isActive && p.stockQuantity > 0).length
  const nearlyOut = products.filter((p) => p.isActive && p.stockQuantity > 0 && p.stockQuantity <= p.reorderPoint).length
  const outOfStock = products.filter((p) => p.stockQuantity === 0).length
  const inventoryValue = products.reduce((s, p) => s + p.basePriceIQD * p.stockQuantity, 0)

  const handleRestock = (id: string) => {
    const qty = parseInt(editQty, 10)
    if (isNaN(qty) || qty < 0) { toast.error('أدخل كمية صحيحة'); return }
    updateStock({ id, newQuantity: qty }, {
      onSuccess: () => { toast.success('تم تحديث المخزون ✅'); setEditId(null); setEditQty('') },
    })
  }

  const getStatusBadge = (stock: number, reorder: number) => {
    if (stock === 0) return <Badge variant="red">{AR.outOfStock}</Badge>
    if (stock <= reorder) return <Badge variant="amber">{AR.lowStock}</Badge>
    return <Badge variant="green">{AR.active}</Badge>
  }

  return (
    <div>
      <div style={{ display: 'flex', alignItems: 'flex-end', justifyContent: 'space-between', marginBottom: 22, gap: 20, flexWrap: 'wrap' }}>
        <div>
          <h1 style={{ fontSize: 24, fontWeight: 700, letterSpacing: '-.4px' }}>{AR.inventory}</h1>
          <p style={{ color: 'var(--ink-3)', fontSize: 13.5, marginTop: 4 }}>{AR.inventorySubtitle}</p>
        </div>
        <div style={{ display: 'flex', gap: 8 }}>
          <button style={{ display: 'inline-flex', alignItems: 'center', gap: 7, height: 34, padding: '0 12px', borderRadius: 8, fontSize: 13, fontWeight: 500, color: 'var(--ink-2)', border: '1px solid var(--line)', background: 'var(--surface)', cursor: 'pointer', fontFamily: 'inherit' }}>
            {AR.printInventory}
          </button>
          <button style={{ display: 'inline-flex', alignItems: 'center', gap: 7, height: 34, padding: '0 12px', borderRadius: 8, fontSize: 13, fontWeight: 500, color: '#fff', border: '1px solid var(--ink)', background: 'var(--ink)', cursor: 'pointer', fontFamily: 'inherit' }}>
            {AR.bulkEdit}
          </button>
        </div>
      </div>

      {isLoading ? (
        <KpiStripSkeleton />
      ) : (
        <KpiStrip>
          <KpiCard label={AR.inventoryValue} value={`${(inventoryValue / 1_000_000).toLocaleString('ar-IQ')} م د.ع`} trendLabel={`عبر ${total.toLocaleString('ar-IQ')} منتج`} />
          <KpiCard label={AR.availableProducts} value={available.toLocaleString('ar-IQ')} trend={total > 0 ? Math.round((available / total) * 100) : 0} trendSuffix="٪" />
          <KpiCard label={AR.nearlyOut} value={nearlyOut.toLocaleString('ar-IQ')} trendLabel={AR.belowMinLabel} accent={nearlyOut > 0} />
          <KpiCard label={AR.outOfStockCount} value={outOfStock.toLocaleString('ar-IQ')} trendLabel={AR.restockNeeded} />
        </KpiStrip>
      )}

      <Card>
        <CardHeader>
          <CardTitle sub={AR.belowReorder}>{AR.lowStockAlerts}</CardTitle>
        </CardHeader>
        <CardBody tight>
          {isLoading ? (
            <TableSkeleton rows={6} />
          ) : !alerts || alerts.length === 0 ? (
            <EmptyState message={AR.noLowStock} />
          ) : (
            <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 13 }}>
              <thead>
                <tr>
                  {[AR.products, AR.category, AR.available, AR.minLevel, AR.avgDailySales, AR.daysLeft, AR.productStatus, ''].map((h, i) => (
                    <th key={i} style={{ textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11.5, letterSpacing: '.4px', textTransform: 'uppercase', padding: '10px 16px', background: 'var(--surface-2)', borderBottom: '1px solid var(--line)', whiteSpace: 'nowrap' }}>
                      {h}
                    </th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {alerts.map((a) => (
                  <tr key={a.id}>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }}>
                      <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                        <div style={{ width: 34, height: 34, borderRadius: 7, background: 'var(--surface-2)', display: 'grid', placeItems: 'center', fontSize: 14, flexShrink: 0, border: '1px solid var(--line-2)' }}>📦</div>
                        <div>
                          <div style={{ fontWeight: 600, color: 'var(--ink)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis', maxWidth: 200 }}>{a.nameAr}</div>
                        </div>
                      </div>
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', color: 'var(--ink-3)' }}>—</td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', fontWeight: 600 }} className="num">
                      {a.stockQuantity.toLocaleString('ar-IQ')} {AR.carton}
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }} className="num">{a.reorderPoint.toLocaleString('ar-IQ')}</td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }} className="num">
                      {a.averageDailySales.toLocaleString('ar-IQ')} {AR.perDay}
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }} className="num">
                      {a.daysRemaining > 0 ? `${a.daysRemaining.toLocaleString('ar-IQ')} ${AR.days}` : '—'}
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }}>
                      {getStatusBadge(a.stockQuantity, a.reorderPoint)}
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', textAlign: 'end' }}>
                      {editId === a.id ? (
                        <div style={{ display: 'flex', gap: 6, justifyContent: 'flex-end' }}>
                          <input
                            type="number"
                            value={editQty}
                            onChange={(e) => setEditQty(e.target.value)}
                            style={{ width: 70, height: 28, border: '1px solid var(--line)', borderRadius: 6, padding: '0 8px', fontSize: 13, fontFamily: 'inherit', outline: 'none' }}
                            autoFocus
                          />
                          <button
                            onClick={() => handleRestock(a.id)}
                            style={{ height: 28, padding: '0 10px', borderRadius: 6, fontSize: 12, fontWeight: 600, color: '#fff', background: 'var(--green)', border: 'none', cursor: 'pointer', fontFamily: 'inherit' }}
                          >
                            {AR.save}
                          </button>
                          <button
                            onClick={() => setEditId(null)}
                            style={{ height: 28, padding: '0 8px', borderRadius: 6, fontSize: 12, color: 'var(--ink-3)', background: 'transparent', border: '1px solid var(--line)', cursor: 'pointer', fontFamily: 'inherit' }}
                          >
                            ✕
                          </button>
                        </div>
                      ) : (
                        <button
                          onClick={() => { setEditId(a.id); setEditQty(String(a.stockQuantity)) }}
                          style={{ height: 28, padding: '0 10px', borderRadius: 8, fontSize: 12, fontWeight: 500, color: 'var(--ink-2)', border: '1px solid var(--line)', background: 'var(--surface)', cursor: 'pointer', fontFamily: 'inherit' }}
                        >
                          {AR.restock}
                        </button>
                      )}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </CardBody>
      </Card>
    </div>
  )
}
