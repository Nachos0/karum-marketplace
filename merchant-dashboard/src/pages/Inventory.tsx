import { useState, useRef } from 'react'
import toast from 'react-hot-toast'
import { useInventoryAlerts } from '../hooks/useInventory'
import { useProducts, useUpdateStock } from '../hooks/useProducts'
import { AR } from '../constants/arabic'
import { KpiCard, KpiStrip } from '../components/ui/KpiCard'
import { KpiStripSkeleton, TableSkeleton } from '../components/ui/Skeleton'
import { Card, CardHeader, CardTitle, CardBody } from '../components/ui/Card'
import { Badge } from '../components/ui/Badge'
import { EmptyState } from '../components/ui/EmptyState'
import { EP } from '../api/endpoints'
import client from '../api/client'

export function Inventory() {
  const { data: alerts, isLoading } = useInventoryAlerts()
  const { data: productsData, refetch: refetchProducts } = useProducts(1, 200)
  const { mutate: updateStock } = useUpdateStock()
  const [editId, setEditId] = useState<string | null>(null)
  const [editQty, setEditQty] = useState('')

  // Bulk edit state
  const [bulkMode, setBulkMode] = useState(false)
  const [bulkEdits, setBulkEdits] = useState<Record<string, string>>({})
  const [bulkSaving, setBulkSaving] = useState(false)
  const [bulkProgress, setBulkProgress] = useState<{ done: number; total: number } | null>(null)
  const originalQtys = useRef<Record<string, number>>({})

  // Export dropdown
  const [exportOpen, setExportOpen] = useState(false)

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

  const enterBulkMode = () => {
    const qtys: Record<string, string> = {}
    const originals: Record<string, number> = {}
    products.forEach((p) => {
      qtys[p.id] = String(p.stockQuantity)
      originals[p.id] = p.stockQuantity
    })
    setBulkEdits(qtys)
    originalQtys.current = originals
    setBulkMode(true)
  }

  const cancelBulkMode = () => {
    setBulkMode(false)
    setBulkEdits({})
    setBulkProgress(null)
  }

  const saveBulkEdits = async () => {
    const changed = products.filter((p) => {
      const edited = bulkEdits[p.id]
      return edited !== undefined && parseInt(edited, 10) !== originalQtys.current[p.id]
    })
    if (changed.length === 0) { toast('لا توجد تعديلات'); cancelBulkMode(); return }

    setBulkSaving(true)
    setBulkProgress({ done: 0, total: changed.length })
    const failed: string[] = []

    for (let i = 0; i < changed.length; i++) {
      const p = changed[i]
      const qty = parseInt(bulkEdits[p.id], 10)
      if (isNaN(qty) || qty < 0) { failed.push(p.nameAr); continue }
      try {
        await client.patch(EP.PRODUCT_STOCK(p.id), { newQuantity: qty, reason: 'تعديل جماعي' })
        setBulkProgress({ done: i + 1, total: changed.length })
      } catch {
        failed.push(p.nameAr)
      }
    }

    setBulkSaving(false)
    setBulkProgress(null)
    refetchProducts()

    if (failed.length === 0) {
      toast.success(`تم تحديث ${changed.length} منتج بنجاح ✓`)
      cancelBulkMode()
    } else {
      toast.error(`فشل تحديث ${failed.length} منتج`)
    }
  }

  const downloadExcel = async () => {
    setExportOpen(false)
    try {
      const token = localStorage.getItem('karum_token')
      const baseUrl = import.meta.env.VITE_API_URL ?? '/api'
      const res = await fetch(`${baseUrl}${EP.INVENTORY_EXPORT}`, { headers: { Authorization: `Bearer ${token ?? ''}` } })
      if (!res.ok) throw new Error('فشل التصدير')
      const blob = await res.blob()
      const url = URL.createObjectURL(blob)
      const a = document.createElement('a')
      a.href = url; a.download = `كارم-المخزون-${new Date().toISOString().slice(0, 10)}.xlsx`; a.click()
      URL.revokeObjectURL(url)
    } catch { toast.error('حدث خطأ أثناء التصدير') }
  }

  const printInventory = () => {
    setExportOpen(false)
    window.print()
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
          {/* Export dropdown */}
          <div style={{ position: 'relative' }}>
            <button
              onClick={() => setExportOpen((v) => !v)}
              style={{ display: 'inline-flex', alignItems: 'center', gap: 7, height: 34, padding: '0 12px', borderRadius: 8, fontSize: 13, fontWeight: 500, color: 'var(--ink-2)', border: '1px solid var(--line)', background: 'var(--surface)', cursor: 'pointer', fontFamily: 'inherit' }}
            >
              {AR.printInventory}
              <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5"><path d="M6 9l6 6 6-6" /></svg>
            </button>
            {exportOpen && (
              <>
                <div onClick={() => setExportOpen(false)} style={{ position: 'fixed', inset: 0, zIndex: 90 }} />
                <div style={{ position: 'absolute', top: 38, right: 0, background: 'var(--surface)', border: '1px solid var(--line)', borderRadius: 10, boxShadow: 'var(--shadow-2)', zIndex: 100, minWidth: 160, overflow: 'hidden' }}>
                  {[
                    { label: '📊 تصدير Excel', action: downloadExcel },
                    { label: '🖨️ طباعة مباشرة', action: printInventory },
                  ].map((item) => (
                    <button key={item.label} onClick={item.action} style={{ width: '100%', padding: '10px 14px', background: 'none', border: 'none', cursor: 'pointer', fontSize: 13, fontFamily: 'inherit', textAlign: 'start', color: 'var(--ink-2)' }}>
                      {item.label}
                    </button>
                  ))}
                </div>
              </>
            )}
          </div>

          {/* Bulk edit */}
          {bulkMode ? (
            <div style={{ display: 'flex', gap: 6 }}>
              <button
                onClick={saveBulkEdits}
                disabled={bulkSaving}
                style={{ display: 'inline-flex', alignItems: 'center', gap: 6, height: 34, padding: '0 12px', borderRadius: 8, fontSize: 13, fontWeight: 600, color: '#fff', background: 'var(--green)', border: 'none', cursor: bulkSaving ? 'not-allowed' : 'pointer', fontFamily: 'inherit', whiteSpace: 'nowrap' }}
              >
                {bulkSaving && bulkProgress ? `جاري الحفظ... ${bulkProgress.done}/${bulkProgress.total}` : 'حفظ التعديلات ✓'}
              </button>
              <button
                onClick={cancelBulkMode}
                style={{ height: 34, padding: '0 12px', borderRadius: 8, fontSize: 13, fontWeight: 500, color: 'var(--ink-2)', border: '1px solid var(--line)', background: 'var(--surface)', cursor: 'pointer', fontFamily: 'inherit' }}
              >
                إلغاء
              </button>
            </div>
          ) : (
            <button
              onClick={enterBulkMode}
              style={{ display: 'inline-flex', alignItems: 'center', gap: 7, height: 34, padding: '0 12px', borderRadius: 8, fontSize: 13, fontWeight: 500, color: '#fff', border: '1px solid var(--ink)', background: 'var(--ink)', cursor: 'pointer', fontFamily: 'inherit' }}
            >
              {AR.bulkEdit}
            </button>
          )}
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

      {/* Full inventory table — shown always, editable in bulk mode */}
      {products.length > 0 && (
        <Card style={{ marginTop: 18 }}>
          <CardHeader>
            <CardTitle sub="كل المنتجات مع إمكانية تعديل الكمية">
              {bulkMode ? (
                <span style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                  <span style={{ width: 8, height: 8, borderRadius: '50%', background: 'var(--brand)', display: 'inline-block', animation: 'pulse 1.5s infinite' }} />
                  وضع التعديل الجماعي
                </span>
              ) : 'كل المخزون'}
            </CardTitle>
          </CardHeader>
          <CardBody tight>
            <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 13 }}>
              <thead>
                <tr>
                  {[AR.products, AR.category, AR.available, AR.minLevel, AR.avgDailySales, AR.daysLeft, AR.productStatus].map((h, i) => (
                    <th key={i} style={{ textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11.5, letterSpacing: '.4px', textTransform: 'uppercase', padding: '10px 16px', background: 'var(--surface-2)', borderBottom: '1px solid var(--line)', whiteSpace: 'nowrap' }}>
                      {h}
                    </th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {products.map((p) => {
                  const isChanged = bulkMode && bulkEdits[p.id] !== undefined && parseInt(bulkEdits[p.id], 10) !== originalQtys.current[p.id]
                  const avgDaily = (p as unknown as { averageDailySales?: number }).averageDailySales ?? 0
                  const daysLeft = avgDaily > 0 ? Math.floor(p.stockQuantity / avgDaily) : 0
                  return (
                    <tr key={p.id} style={{ background: isChanged ? '#FFFBEB' : undefined }}>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }}>
                        <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                          <div style={{ width: 30, height: 30, borderRadius: 7, background: 'var(--surface-2)', display: 'grid', placeItems: 'center', fontSize: 13, flexShrink: 0, border: '1px solid var(--line-2)' }}>📦</div>
                          <div style={{ fontWeight: 600, color: 'var(--ink)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis', maxWidth: 180 }}>{p.nameAr}</div>
                        </div>
                      </td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', color: 'var(--ink-3)' }}>{p.category || '—'}</td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', fontWeight: 600 }} className="num">
                        {bulkMode ? (
                          <input
                            type="number"
                            min="0"
                            value={bulkEdits[p.id] ?? String(p.stockQuantity)}
                            onChange={(e) => setBulkEdits((prev) => ({ ...prev, [p.id]: e.target.value }))}
                            style={{
                              width: 80, height: 30, border: `1.5px solid ${isChanged ? 'var(--brand)' : 'var(--line)'}`,
                              borderRadius: 6, padding: '0 8px', fontSize: 13, fontFamily: 'inherit', outline: 'none',
                              background: isChanged ? '#FFFBEB' : 'var(--surface)',
                            }}
                          />
                        ) : (
                          <span>{p.stockQuantity.toLocaleString('ar-IQ')}</span>
                        )}
                      </td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }} className="num">{p.reorderPoint.toLocaleString('ar-IQ')}</td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }} className="num">
                        {avgDaily > 0 ? avgDaily.toLocaleString('ar-IQ') : '—'} {AR.perDay}
                      </td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }} className="num">
                        {daysLeft > 0 ? `${daysLeft.toLocaleString('ar-IQ')} ${AR.days}` : '—'}
                      </td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }}>
                        {getStatusBadge(p.stockQuantity, p.reorderPoint)}
                      </td>
                    </tr>
                  )
                })}
              </tbody>
            </table>
          </CardBody>
        </Card>
      )}
      <style>{`@keyframes pulse { 0%,100%{opacity:1} 50%{opacity:.4} }`}</style>
    </div>
  )
}
