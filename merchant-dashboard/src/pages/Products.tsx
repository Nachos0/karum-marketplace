import { useState } from 'react'
import toast from 'react-hot-toast'
import { useProducts, usePatchProduct } from '../hooks/useProducts'
import { AR } from '../constants/arabic'
import { Card, CardBody } from '../components/ui/Card'
import { Badge } from '../components/ui/Badge'
import { MoneyDisplay } from '../components/ui/MoneyDisplay'
import { StockBar } from '../components/ui/StockBar'
import { TableSkeleton } from '../components/ui/Skeleton'
import { EmptyState } from '../components/ui/EmptyState'
import { ProductPanel } from '../components/products/ProductPanel'
import { BulkUploadZone } from '../components/products/BulkUploadZone'
import type { Product } from '../types'

export function Products() {
  const [search, setSearch] = useState('')
  const [catFilter, setCatFilter] = useState('الكل')
  const [panelOpen, setPanelOpen] = useState(false)
  const [editProduct, setEditProduct] = useState<Product | null>(null)
  const [bulkOpen, setBulkOpen] = useState(false)
  const { data, isLoading, isError } = useProducts(1, 100)
  const { mutate: patchProduct } = usePatchProduct()

  const openAdd = () => { setEditProduct(null); setPanelOpen(true) }
  const openEdit = (p: Product) => { setEditProduct(p); setPanelOpen(true) }
  const closePanel = () => { setPanelOpen(false); setEditProduct(null) }

  const products = data?.data ?? []
  const categories = ['الكل', ...Array.from(new Set(products.map((p) => p.category)))]

  const filtered = products.filter((p) => {
    const matchSearch = !search || p.nameAr.includes(search) || p.nameEn?.toLowerCase().includes(search.toLowerCase())
    const matchCat = catFilter === 'الكل' || p.category === catFilter
    return matchSearch && matchCat
  })

  const getStockBadge = (p: { stockQuantity: number; reorderPoint: number; isActive: boolean }) => {
    if (!p.isActive || p.stockQuantity === 0) return <Badge variant="red">{AR.outOfStock}</Badge>
    if (p.stockQuantity <= p.reorderPoint) return <Badge variant="amber">{AR.lowStock}</Badge>
    return <Badge variant="green">{AR.active}</Badge>
  }

  const toggleActive = (id: string, current: boolean) => {
    patchProduct({ id, patch: { isActive: !current } }, {
      onSuccess: () => toast.success('تم تحديث حالة المنتج'),
    })
  }

  return (
    <div>
      <div style={{ display: 'flex', alignItems: 'flex-end', justifyContent: 'space-between', marginBottom: 22, gap: 20, flexWrap: 'wrap' }}>
        <div>
          <h1 style={{ fontSize: 24, fontWeight: 700, letterSpacing: '-.4px' }}>{AR.products}</h1>
          <p style={{ color: 'var(--ink-3)', fontSize: 13.5, marginTop: 4 }}>
            {AR.productsSubtitle(products.length, products.filter((p) => p.isActive && p.stockQuantity > 0).length)}
          </p>
        </div>
        <div style={{ display: 'flex', gap: 8 }}>
          <button
            onClick={() => setBulkOpen((v) => !v)}
            style={{ display: 'inline-flex', alignItems: 'center', gap: 7, height: 34, padding: '0 12px', borderRadius: 8, fontSize: 13, fontWeight: 500, color: 'var(--ink-2)', border: '1px solid var(--line)', background: 'var(--surface)', cursor: 'pointer', fontFamily: 'inherit' }}
          >
            {AR.importExcel}
          </button>
          <button
            onClick={openAdd}
            style={{ display: 'inline-flex', alignItems: 'center', gap: 7, height: 34, padding: '0 12px', borderRadius: 8, fontSize: 13, fontWeight: 500, color: '#fff', border: '1px solid var(--ink)', background: 'var(--ink)', cursor: 'pointer', fontFamily: 'inherit' }}
          >
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2"><path d="M12 5v14M5 12h14" /></svg>
            {AR.newProduct}
          </button>
        </div>
      </div>

      <Card>
        {/* Toolbar */}
        <div style={{ padding: '14px 18px', borderBottom: '1px solid var(--line-2)' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap' }}>
            <div style={{ position: 'relative', flex: 1, minWidth: 220, maxWidth: 340 }}>
              <input
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                placeholder={AR.searchProducts}
                style={{ width: '100%', height: 34, border: '1px solid var(--line)', background: 'var(--surface)', borderRadius: 8, padding: '0 32px 0 12px', fontSize: 13, outline: 'none', fontFamily: 'inherit' }}
              />
              <svg style={{ position: 'absolute', top: '50%', transform: 'translateY(-50%)', right: 10, width: 14, height: 14, color: 'var(--ink-4)' }} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
                <circle cx="11" cy="11" r="7" /><path d="M21 21l-4.3-4.3" />
              </svg>
            </div>
            {categories.map((cat) => (
              <button
                key={cat}
                onClick={() => setCatFilter(cat)}
                style={{
                  height: 34, padding: '0 12px', borderRadius: 8,
                  border: '1px solid var(--line)',
                  fontSize: 13, fontWeight: 500, cursor: 'pointer', fontFamily: 'inherit',
                  background: catFilter === cat ? 'var(--ink)' : 'var(--surface)',
                  color: catFilter === cat ? '#fff' : 'var(--ink-2)',
                  borderColor: catFilter === cat ? 'var(--ink)' : 'var(--line)',
                }}
              >
                {cat}
              </button>
            ))}
          </div>
        </div>

        <CardBody tight>
          {isLoading ? (
            <TableSkeleton rows={8} />
          ) : isError ? (
            <EmptyState message="تعذر تحميل المنتجات حالياً. أعد المحاولة بعد قليل." />
          ) : filtered.length === 0 ? (
            <EmptyState message={AR.noProducts} />
          ) : (
            <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 13 }}>
              <thead>
                <tr>
                  {['', AR.products, AR.sku, AR.category, AR.pricePerCarton, AR.stock, AR.minQty, AR.productStatus, ''].map((h, i) => (
                    <th key={i} style={{ textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11.5, letterSpacing: '.4px', textTransform: 'uppercase', padding: '10px 16px', background: 'var(--surface-2)', borderBottom: '1px solid var(--line)', whiteSpace: 'nowrap' }}>
                      {h}
                    </th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {filtered.map((p) => (
                  <tr key={p.id}>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }}>
                      <input type="checkbox" />
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }}>
                      <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                        <div style={{ width: 34, height: 34, borderRadius: 7, background: 'var(--surface-2)', display: 'grid', placeItems: 'center', fontSize: 14, color: 'var(--ink-3)', flexShrink: 0, border: '1px solid var(--line-2)' }}>
                          📦
                        </div>
                        <div>
                          <div style={{ fontSize: 13, fontWeight: 600, color: 'var(--ink)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis', maxWidth: 220 }}>{p.nameAr}</div>
                          {p.nameEn && <div style={{ fontSize: 11.5, color: 'var(--ink-4)' }}>{p.nameEn}</div>}
                        </div>
                      </div>
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', fontFamily: 'IBM Plex Mono, monospace', fontSize: 12, color: 'var(--ink-3)' }}>
                      {p.nameEn?.toUpperCase().replace(/\s/g, '-').substring(0, 10) || '—'}
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', color: 'var(--ink-2)' }}>
                      {p.category}
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', fontWeight: 600 }} className="num">
                      <MoneyDisplay amount={p.basePriceIQD} />
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }}>
                      <div style={{ display: 'flex', flexDirection: 'column', gap: 4 }}>
                        <span className="num" style={{ fontWeight: 600, fontSize: 13 }}>{p.stockQuantity.toLocaleString('ar-IQ')}</span>
                        <StockBar current={p.stockQuantity} min={p.reorderPoint} />
                      </div>
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }} className="num">
                      {p.minOrderQuantity.toLocaleString('ar-IQ')}
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }}>
                      {getStockBadge(p)}
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', textAlign: 'end' }}>
                      <div style={{ display: 'flex', gap: 6, justifyContent: 'flex-end' }}>
                        <button
                          onClick={() => openEdit(p)}
                          style={{ height: 26, padding: '0 8px', borderRadius: 6, fontSize: 12, fontWeight: 500, color: 'var(--ink-2)', border: '1px solid var(--line)', background: 'var(--surface)', cursor: 'pointer', fontFamily: 'inherit' }}
                        >
                          {AR.edit}
                        </button>
                        <button
                          onClick={() => toggleActive(p.id, p.isActive)}
                          style={{ height: 26, padding: '0 8px', borderRadius: 6, fontSize: 12, fontWeight: 500, color: 'var(--ink-2)', border: '1px solid var(--line)', background: 'var(--surface)', cursor: 'pointer', fontFamily: 'inherit' }}
                        >
                          {p.isActive ? AR.inactive : AR.active}
                        </button>
                      </div>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </CardBody>
      </Card>

      {bulkOpen && (
        <div style={{ marginTop: 18 }}>
          <BulkUploadZone onClose={() => setBulkOpen(false)} />
        </div>
      )}

      <ProductPanel open={panelOpen} product={editProduct} onClose={closePanel} />
    </div>
  )
}
