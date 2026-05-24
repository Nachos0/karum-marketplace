import React, { useState, useEffect } from 'react'
import { useQuery } from '@tanstack/react-query'
import toast from 'react-hot-toast'
import client from '../../api/client'
import { EP } from '../../api/endpoints'
import { useCreateProduct, useUpdateProduct } from '../../hooks/useProducts'
import type { Product } from '../../types'

const UNITS = [
  { value: 'Piece', label: 'حبة' },
  { value: 'Carton', label: 'كرتون' },
  { value: 'Kilogram', label: 'كيلو' },
  { value: 'Dozen', label: 'دزينة' },
  { value: 'Box', label: 'صندوق' },
]

interface PriceTierRow {
  minQuantity: number | ''
  priceIQD: number | ''
}

interface ProductPanelProps {
  open: boolean
  product?: Product | null
  onClose: () => void
}

function useCategories() {
  return useQuery({
    queryKey: ['categories'],
    queryFn: () =>
      client.get<{ success: boolean; data: unknown[] }>(EP.CATEGORIES).then((r) => {
        const raw = Array.isArray(r.data?.data) ? r.data.data : []
        return raw
          .map((x) => {
            if (typeof x === 'string') return x
            if (x && typeof x === 'object') return String((x as any).nameAr ?? (x as any).name ?? '')
            return ''
          })
          .filter((x) => x.trim().length > 0)
      }),
    staleTime: 60_000,
  })
}

export function ProductPanel({ open, product, onClose }: ProductPanelProps) {
  const isEdit = !!product
  const { data: categories = [] } = useCategories()
  const { mutate: createProduct, isPending: creating } = useCreateProduct()
  const { mutate: updateProduct, isPending: updating } = useUpdateProduct()
  const saving = creating || updating

  const [form, setForm] = useState({
    nameAr: '',
    nameEn: '',
    category: '',
    unit: 'Piece',
    basePriceIQD: '',
    stockQuantity: '',
    minOrderQuantity: '1',
    reorderPoint: '',
    imageUrl: '',
    isActive: true,
  })
  const [errors, setErrors] = useState<Record<string, string>>({})
  const [showTiers, setShowTiers] = useState(false)
  const [tiers, setTiers] = useState<PriceTierRow[]>([])

  useEffect(() => {
    if (product) {
      setForm({
        nameAr: product.nameAr ?? '',
        nameEn: product.nameEn ?? '',
        category: product.category ?? '',
        unit: product.unit ?? 'Piece',
        basePriceIQD: product.basePriceIQD ? String(product.basePriceIQD) : '',
        stockQuantity: product.stockQuantity != null ? String(product.stockQuantity) : '',
        minOrderQuantity: product.minOrderQuantity ? String(product.minOrderQuantity) : '1',
        reorderPoint: product.reorderPoint != null ? String(product.reorderPoint) : '',
        imageUrl: product.imageUrl ?? '',
        isActive: product.isActive ?? true,
      })
      if (product.priceTiers?.length) {
        setTiers(product.priceTiers.map((t) => ({ minQuantity: t.minQuantity, priceIQD: t.priceIQD })))
        setShowTiers(true)
      } else {
        setTiers([])
        setShowTiers(false)
      }
    } else {
      setForm({ nameAr: '', nameEn: '', category: '', unit: 'Piece', basePriceIQD: '', stockQuantity: '', minOrderQuantity: '1', reorderPoint: '', imageUrl: '', isActive: true })
      setTiers([])
      setShowTiers(false)
    }
    setErrors({})
  }, [product, open])

  const set = (field: string, value: unknown) => {
    setForm((f) => ({ ...f, [field]: value }))
    setErrors((e) => { const n = { ...e }; delete n[field]; return n })
  }

  const validate = () => {
    const e: Record<string, string> = {}
    if (!form.nameAr.trim()) e.nameAr = 'اسم المنتج بالعربي مطلوب'
    if (!form.basePriceIQD || Number(form.basePriceIQD) <= 0) e.basePriceIQD = 'السعر مطلوب ويجب أن يكون أكبر من صفر'
    if (form.stockQuantity === '' || Number(form.stockQuantity) < 0) e.stockQuantity = 'الكمية مطلوبة'
    return e
  }

  const handleSave = () => {
    const e = validate()
    if (Object.keys(e).length > 0) { setErrors(e); return }

    const payload = {
      nameAr: form.nameAr.trim(),
      nameEn: form.nameEn.trim() || undefined,
      category: form.category || 'عام',
      unit: form.unit,
      basePriceIQD: Number(form.basePriceIQD),
      stockQuantity: Number(form.stockQuantity),
      minOrderQuantity: Number(form.minOrderQuantity) || 1,
      reorderPoint: Number(form.reorderPoint) || 0,
      imageUrl: form.imageUrl.trim() || undefined,
      isActive: form.isActive,
      priceTiers: showTiers ? tiers.filter((t) => t.minQuantity !== '' && t.priceIQD !== '').map((t) => ({ minQuantity: Number(t.minQuantity), priceIQD: Number(t.priceIQD) })) : [],
    }

    if (isEdit && product) {
      updateProduct({ id: product.id, data: payload }, {
        onSuccess: () => { toast.success('تم تحديث المنتج بنجاح ✓'); onClose() },
        onError: (err: unknown) => {
          const msg = (err as { response?: { data?: { message?: string } } })?.response?.data?.message
          toast.error(msg || 'حدث خطأ أثناء التحديث')
        },
      })
    } else {
      createProduct(payload, {
        onSuccess: () => { toast.success('تم إضافة المنتج بنجاح ✓'); onClose() },
        onError: (err: unknown) => {
          const msg = (err as { response?: { data?: { message?: string } } })?.response?.data?.message
          toast.error(msg || 'حدث خطأ أثناء الإضافة')
        },
      })
    }
  }

  const addTier = () => setTiers((t) => [...t, { minQuantity: '', priceIQD: '' }])
  const removeTier = (i: number) => setTiers((t) => t.filter((_, idx) => idx !== i))
  const setTier = (i: number, field: 'minQuantity' | 'priceIQD', val: number | '') =>
    setTiers((t) => t.map((row, idx) => idx === i ? { ...row, [field]: val } : row))

  return (
    <>
      {/* Overlay */}
      <div
        onClick={onClose}
        style={{
          position: 'fixed', inset: 0, background: 'rgba(0,0,0,0.45)', zIndex: 1000,
          opacity: open ? 1 : 0, pointerEvents: open ? 'all' : 'none',
          transition: 'opacity .22s',
        }}
      />
      {/* Panel — slides in from right (RTL = right side) */}
      <div
        style={{
          position: 'fixed', top: 0, right: 0, bottom: 0, width: 520, maxWidth: '100vw',
          background: 'var(--surface)', zIndex: 1001,
          transform: open ? 'translateX(0)' : 'translateX(100%)',
          transition: 'transform .28s cubic-bezier(.4,0,.2,1)',
          display: 'flex', flexDirection: 'column',
          boxShadow: '-8px 0 40px rgba(0,0,0,.18)',
          overflowY: 'auto',
        }}
      >
        {/* Header */}
        <div style={{ padding: '20px 24px 16px', borderBottom: '1px solid var(--line)', display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexShrink: 0 }}>
          <div>
            <div style={{ fontSize: 16, fontWeight: 700 }}>{isEdit ? 'تعديل المنتج' : 'إضافة منتج جديد'}</div>
            <div style={{ fontSize: 12, color: 'var(--ink-3)', marginTop: 2 }}>أدخل تفاصيل المنتج</div>
          </div>
          <button onClick={onClose} style={{ background: 'none', border: 'none', cursor: 'pointer', color: 'var(--ink-3)', padding: 4 }}>
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M18 6L6 18M6 6l12 12" /></svg>
          </button>
        </div>

        {/* Body */}
        <div style={{ flex: 1, padding: '20px 24px', display: 'flex', flexDirection: 'column', gap: 18 }}>

          {/* Image */}
          <div>
            <label style={labelStyle}>صورة المنتج</label>
            <input
              value={form.imageUrl}
              onChange={(e) => set('imageUrl', e.target.value)}
              placeholder="https://..."
              style={inputStyle}
            />
            {form.imageUrl ? (
              <img src={form.imageUrl} alt="" onError={(e) => { (e.target as HTMLImageElement).style.display = 'none' }}
                style={{ marginTop: 8, width: 80, height: 80, objectFit: 'cover', borderRadius: 8, border: '1px solid var(--line)' }} />
            ) : (
              <div style={{ marginTop: 8, width: 80, height: 80, borderRadius: 8, background: 'var(--surface-2)', border: '1px solid var(--line)', display: 'grid', placeItems: 'center', fontSize: 24 }}>📦</div>
            )}
          </div>

          {/* Name AR */}
          <div>
            <label style={labelStyle}>اسم المنتج بالعربي <span style={{ color: 'var(--red)' }}>*</span></label>
            <input value={form.nameAr} onChange={(e) => set('nameAr', e.target.value)} placeholder="مثال: زيت نباتي" style={{ ...inputStyle, borderColor: errors.nameAr ? 'var(--red)' : undefined }} />
            {errors.nameAr && <div style={errorStyle}>{errors.nameAr}</div>}
          </div>

          {/* Name EN */}
          <div>
            <label style={labelStyle}>اسم المنتج بالإنجليزي (اختياري)</label>
            <input value={form.nameEn} onChange={(e) => set('nameEn', e.target.value)} placeholder="Vegetable Oil" style={inputStyle} />
          </div>

          {/* Category */}
          <div>
            <label style={labelStyle}>الفئة</label>
            <select value={form.category} onChange={(e) => set('category', e.target.value)} style={inputStyle}>
              <option value="">اختر فئة...</option>
              {categories.map((c) => <option key={c} value={c}>{c}</option>)}
              <option value="عام">عام</option>
            </select>
          </div>

          {/* Unit pill selector */}
          <div>
            <label style={labelStyle}>الوحدة</label>
            <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', marginTop: 6 }}>
              {UNITS.map((u) => (
                <button
                  key={u.value}
                  type="button"
                  onClick={() => set('unit', u.value)}
                  style={{
                    height: 34, padding: '0 14px', borderRadius: 20, fontSize: 13, fontWeight: 500,
                    cursor: 'pointer', fontFamily: 'inherit', border: '1.5px solid',
                    transition: '.12s',
                    borderColor: form.unit === u.value ? 'var(--brand)' : 'var(--line)',
                    background: form.unit === u.value ? 'var(--brand-soft)' : 'var(--surface)',
                    color: form.unit === u.value ? 'var(--brand)' : 'var(--ink-2)',
                  }}
                >
                  {u.label}
                </button>
              ))}
            </div>
          </div>

          {/* Price */}
          <div>
            <label style={labelStyle}>السعر الأساسي (د.ع) <span style={{ color: 'var(--red)' }}>*</span></label>
            <input
              type="number" min="0"
              value={form.basePriceIQD}
              onChange={(e) => set('basePriceIQD', e.target.value)}
              placeholder="25000"
              style={{ ...inputStyle, borderColor: errors.basePriceIQD ? 'var(--red)' : undefined }}
            />
            {errors.basePriceIQD && <div style={errorStyle}>{errors.basePriceIQD}</div>}
          </div>

          {/* Stock + min order */}
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 12 }}>
            <div>
              <label style={labelStyle}>الكمية في المخزون <span style={{ color: 'var(--red)' }}>*</span></label>
              <input
                type="number" min="0"
                value={form.stockQuantity}
                onChange={(e) => set('stockQuantity', e.target.value)}
                placeholder="100"
                style={{ ...inputStyle, borderColor: errors.stockQuantity ? 'var(--red)' : undefined }}
              />
              {errors.stockQuantity && <div style={errorStyle}>{errors.stockQuantity}</div>}
            </div>
            <div>
              <label style={labelStyle}>الحد الأدنى للطلب</label>
              <input type="number" min="1" value={form.minOrderQuantity} onChange={(e) => set('minOrderQuantity', e.target.value)} placeholder="1" style={inputStyle} />
            </div>
          </div>

          {/* Reorder point */}
          <div>
            <label style={labelStyle}>نقطة إعادة الطلب</label>
            <input type="number" min="0" value={form.reorderPoint} onChange={(e) => set('reorderPoint', e.target.value)} placeholder="10" style={inputStyle} />
            <div style={{ fontSize: 11.5, color: 'var(--ink-3)', marginTop: 4 }}>تنبيه عند وصول المخزون لهذه الكمية</div>
          </div>

          {/* Price tiers */}
          <div>
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
              <label style={labelStyle}>مستويات التسعير (اختياري)</label>
              <button
                type="button"
                onClick={() => setShowTiers((v) => !v)}
                style={{ fontSize: 12, color: 'var(--brand)', background: 'none', border: 'none', cursor: 'pointer', fontFamily: 'inherit', fontWeight: 600 }}
              >
                {showTiers ? 'إخفاء ▲' : 'إضافة مستويات ▼'}
              </button>
            </div>
            {showTiers && (
              <div style={{ marginTop: 10, border: '1px solid var(--line)', borderRadius: 8, overflow: 'hidden' }}>
                <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 13 }}>
                  <thead>
                    <tr style={{ background: 'var(--surface-2)' }}>
                      {['الحد الأدنى', 'السعر (د.ع)', ''].map((h, i) => (
                        <th key={i} style={{ padding: '8px 12px', textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11.5 }}>{h}</th>
                      ))}
                    </tr>
                  </thead>
                  <tbody>
                    {tiers.map((tier, i) => (
                      <tr key={i} style={{ borderTop: '1px solid var(--line-2)' }}>
                        <td style={{ padding: '6px 8px' }}>
                          <input type="number" min="1" value={tier.minQuantity} onChange={(e) => setTier(i, 'minQuantity', e.target.value === '' ? '' : Number(e.target.value))} placeholder="12" style={{ ...inputStyle, marginBottom: 0 }} />
                        </td>
                        <td style={{ padding: '6px 8px' }}>
                          <input type="number" min="0" value={tier.priceIQD} onChange={(e) => setTier(i, 'priceIQD', e.target.value === '' ? '' : Number(e.target.value))} placeholder="22000" style={{ ...inputStyle, marginBottom: 0 }} />
                        </td>
                        <td style={{ padding: '6px 8px' }}>
                          <button onClick={() => removeTier(i)} style={{ background: 'none', border: 'none', cursor: 'pointer', color: 'var(--ink-3)' }}>✕</button>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
                <div style={{ padding: 8, borderTop: tiers.length > 0 ? '1px solid var(--line-2)' : 'none' }}>
                  <button type="button" onClick={addTier} style={{ fontSize: 12, color: 'var(--brand)', background: 'none', border: 'none', cursor: 'pointer', fontFamily: 'inherit', fontWeight: 600 }}>+ إضافة مستوى</button>
                </div>
              </div>
            )}
          </div>

          {/* Active toggle */}
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', padding: '12px 14px', background: 'var(--surface-2)', borderRadius: 8 }}>
            <label style={{ fontSize: 13, fontWeight: 600, cursor: 'pointer' }}>نشط</label>
            <button
              type="button"
              onClick={() => set('isActive', !form.isActive)}
              style={{
                width: 44, height: 24, borderRadius: 12, border: 'none', cursor: 'pointer',
                background: form.isActive ? 'var(--green)' : 'var(--line)',
                position: 'relative', transition: 'background .2s',
              }}
            >
              <span style={{
                position: 'absolute', top: 3, width: 18, height: 18, borderRadius: '50%', background: '#fff',
                transition: 'left .2s, right .2s',
                left: form.isActive ? 23 : 3,
              }} />
            </button>
          </div>
        </div>

        {/* Footer */}
        <div style={{ padding: '16px 24px', borderTop: '1px solid var(--line)', display: 'flex', gap: 10, flexShrink: 0 }}>
          <button
            onClick={handleSave}
            disabled={saving}
            style={{
              flex: 1, height: 40, borderRadius: 8, border: 'none', cursor: saving ? 'not-allowed' : 'pointer',
              background: saving ? 'var(--line)' : 'var(--ink)', color: '#fff',
              fontSize: 14, fontWeight: 600, fontFamily: 'inherit',
              display: 'inline-flex', alignItems: 'center', justifyContent: 'center', gap: 8,
            }}
          >
            {saving ? (
              <>
                <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5" style={{ animation: 'spin 1s linear infinite' }}><path d="M21 12a9 9 0 1 1-6.22-8.56" /></svg>
                جاري الحفظ...
              </>
            ) : (isEdit ? 'حفظ التعديلات' : 'إضافة المنتج')}
          </button>
          <button
            onClick={onClose}
            style={{ height: 40, padding: '0 18px', borderRadius: 8, border: '1px solid var(--line)', background: 'var(--surface)', cursor: 'pointer', fontSize: 14, fontFamily: 'inherit', color: 'var(--ink-2)' }}
          >
            إلغاء
          </button>
        </div>
      </div>

      <style>{`@keyframes spin { to { transform: rotate(360deg); } }`}</style>
    </>
  )
}

const labelStyle: React.CSSProperties = {
  display: 'block', fontSize: 12.5, fontWeight: 600, color: 'var(--ink-2)', marginBottom: 6,
}

const inputStyle: React.CSSProperties = {
  width: '100%', height: 38, border: '1px solid var(--line)', background: 'var(--surface)',
  borderRadius: 8, padding: '0 10px', fontSize: 13, outline: 'none', fontFamily: 'inherit',
  boxSizing: 'border-box',
}

const errorStyle: React.CSSProperties = {
  fontSize: 11.5, color: 'var(--red)', marginTop: 4,
}
