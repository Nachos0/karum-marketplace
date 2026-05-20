import React, { useState, useEffect } from 'react'
import { useMutation, useQueryClient } from '@tanstack/react-query'
import toast from 'react-hot-toast'
import client from '../../api/client'
import { EP } from '../../api/endpoints'
import { useProducts } from '../../hooks/useProducts'
import { formatIQD } from '../../utils/money'
import type { Product } from '../../types'

interface Props {
  open: boolean
  onClose: () => void
}

function toLocalDateTimeInput(date: Date) {
  const pad = (n: number) => String(n).padStart(2, '0')
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}T${pad(date.getHours())}:${pad(date.getMinutes())}`
}

function durationLabel(start: string, end: string) {
  if (!start || !end) return ''
  const ms = new Date(end).getTime() - new Date(start).getTime()
  if (ms <= 0) return 'تاريخ الانتهاء يجب أن يكون بعد البداية'
  const days = Math.floor(ms / 86400000)
  const hours = Math.floor((ms % 86400000) / 3600000)
  if (days === 0) return `مدة العرض: ${hours} ساعة`
  if (hours === 0) return `مدة العرض: ${days} يوم`
  return `مدة العرض: ${days} يوم و ${hours} ساعة`
}

export function PromotionModal({ open, onClose }: Props) {
  const qc = useQueryClient()
  const { data: productsData } = useProducts(1, 200)
  const products: Product[] = productsData?.data ?? []

  const [search, setSearch] = useState('')
  const [selected, setSelected] = useState<Product | null>(null)
  const [discountType, setDiscountType] = useState<'Percentage' | 'FixedIQD'>('Percentage')
  const [discountValue, setDiscountValue] = useState('')
  const [startsAt, setStartsAt] = useState(toLocalDateTimeInput(new Date()))
  const [endsAt, setEndsAt] = useState(toLocalDateTimeInput(new Date(Date.now() + 3 * 86400000)))
  const [limitUsage, setLimitUsage] = useState(false)
  const [maxRedemptions, setMaxRedemptions] = useState('')
  const [errors, setErrors] = useState<Record<string, string>>({})

  const { mutate: createPromo, isPending } = useMutation({
    mutationFn: (data: unknown) => client.post(EP.PROMOTIONS, data).then((r) => r.data),
    onSuccess: () => {
      toast.success('تم نشر العرض بنجاح ✓')
      qc.invalidateQueries({ queryKey: ['promotions'] })
      onClose()
    },
    onError: (err: unknown) => {
      const msg = (err as { response?: { data?: { message?: string } } })?.response?.data?.message
      toast.error(msg || 'حدث خطأ أثناء النشر')
    },
  })

  useEffect(() => {
    if (!open) {
      setSearch(''); setSelected(null); setDiscountValue(''); setLimitUsage(false); setMaxRedemptions('')
      setStartsAt(toLocalDateTimeInput(new Date()))
      setEndsAt(toLocalDateTimeInput(new Date(Date.now() + 3 * 86400000)))
      setErrors({})
    }
  }, [open])

  const filtered = products.filter((p) => !search || p.nameAr.includes(search) || (p.nameEn?.toLowerCase().includes(search.toLowerCase())))

  const calcNewPrice = () => {
    if (!selected || !discountValue) return null
    const val = Number(discountValue)
    if (isNaN(val) || val <= 0) return null
    if (discountType === 'Percentage') return selected.basePriceIQD * (1 - val / 100)
    return selected.basePriceIQD - val
  }

  const newPrice = calcNewPrice()
  const discountDays = Math.max(0, Math.floor((new Date(endsAt).getTime() - Date.now()) / 86400000))

  const validate = () => {
    const e: Record<string, string> = {}
    if (!selected) e.product = 'يجب اختيار منتج'
    if (!discountValue || Number(discountValue) <= 0) e.discount = 'أدخل قيمة الخصم'
    if (discountType === 'Percentage' && Number(discountValue) >= 100) e.discount = 'النسبة يجب أن تكون أقل من 100'
    if (!endsAt || new Date(endsAt) <= new Date(startsAt)) e.dates = 'تاريخ الانتهاء يجب أن يكون بعد تاريخ البداية'
    return e
  }

  const handleSubmit = () => {
    const e = validate()
    if (Object.keys(e).length > 0) { setErrors(e); return }
    createPromo({
      productId: selected!.id,
      discountType,
      discountValue: Number(discountValue),
      startsAt: new Date(startsAt).toISOString(),
      endsAt: new Date(endsAt).toISOString(),
      maxRedemptions: limitUsage && maxRedemptions ? Number(maxRedemptions) : null,
    })
  }

  if (!open) return null

  return (
    <>
      <div onClick={onClose} style={{ position: 'fixed', inset: 0, background: 'rgba(0,0,0,.5)', zIndex: 1000 }} />
      <div style={{
        position: 'fixed', top: '50%', left: '50%', transform: 'translate(-50%,-50%)',
        background: 'var(--surface)', borderRadius: 16, zIndex: 1001,
        width: 720, maxWidth: 'calc(100vw - 32px)',
        maxHeight: 'calc(100vh - 40px)', overflowY: 'auto',
        boxShadow: '0 20px 60px rgba(0,0,0,.2)',
        display: 'flex', flexDirection: 'column',
      }}>
        {/* Header */}
        <div style={{ padding: '20px 24px 16px', borderBottom: '1px solid var(--line)', display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexShrink: 0 }}>
          <div style={{ fontSize: 16, fontWeight: 700 }}>إنشاء عرض جديد</div>
          <button onClick={onClose} style={{ background: 'none', border: 'none', cursor: 'pointer', color: 'var(--ink-3)' }}>
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M18 6L6 18M6 6l12 12" /></svg>
          </button>
        </div>

        <div style={{ display: 'grid', gridTemplateColumns: '1fr 260px', flex: 1 }}>
          {/* Left — form */}
          <div style={{ padding: '20px 24px', display: 'flex', flexDirection: 'column', gap: 20, borderInlineEnd: '1px solid var(--line-2)' }}>

            {/* Step 1 — Product */}
            <div>
              <div style={stepLabel}>١. اختر المنتج</div>
              {errors.product && <div style={errorStyle}>{errors.product}</div>}
              <input
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                placeholder="ابحث عن منتج..."
                style={{ ...inputStyle, marginBottom: 10 }}
              />
              <div style={{ maxHeight: 180, overflowY: 'auto', border: '1px solid var(--line)', borderRadius: 8 }}>
                {filtered.length === 0 ? (
                  <div style={{ padding: '12px 14px', fontSize: 13, color: 'var(--ink-3)' }}>لا توجد منتجات</div>
                ) : (
                  filtered.map((p) => (
                    <button
                      key={p.id}
                      type="button"
                      onClick={() => { setSelected(p); setErrors((e) => { const n = {...e}; delete n.product; return n }) }}
                      style={{
                        width: '100%', padding: '10px 14px', background: 'none', border: 'none',
                        borderTop: '1px solid var(--line-2)', cursor: 'pointer', textAlign: 'start', fontFamily: 'inherit',
                        display: 'flex', alignItems: 'center', gap: 10,
                        outline: selected?.id === p.id ? '2px solid var(--brand)' : 'none',
                        background: selected?.id === p.id ? 'var(--brand-soft)' : 'none',
                      }}
                    >
                      <div style={{ width: 32, height: 32, borderRadius: 6, background: 'var(--surface-2)', display: 'grid', placeItems: 'center', flexShrink: 0, border: '1px solid var(--line-2)' }}>📦</div>
                      <div>
                        <div style={{ fontSize: 13, fontWeight: 600, color: 'var(--ink)' }}>{p.nameAr}</div>
                        <div style={{ fontSize: 11.5, color: 'var(--ink-3)' }}>{formatIQD(p.basePriceIQD)}</div>
                      </div>
                    </button>
                  ))
                )}
              </div>
            </div>

            {/* Step 2 — Discount */}
            <div>
              <div style={stepLabel}>٢. تفاصيل الخصم</div>
              {errors.discount && <div style={errorStyle}>{errors.discount}</div>}
              <div style={{ display: 'flex', gap: 0, border: '1px solid var(--line)', borderRadius: 8, overflow: 'hidden', marginBottom: 10 }}>
                {(['Percentage', 'FixedIQD'] as const).map((t) => (
                  <button
                    key={t}
                    type="button"
                    onClick={() => { setDiscountType(t); setErrors((e) => { const n = {...e}; delete n.discount; return n }) }}
                    style={{
                      flex: 1, height: 36, border: 'none', cursor: 'pointer', fontFamily: 'inherit', fontSize: 13, fontWeight: 600,
                      background: discountType === t ? 'var(--ink)' : 'var(--surface)',
                      color: discountType === t ? '#fff' : 'var(--ink-3)',
                    }}
                  >
                    {t === 'Percentage' ? 'نسبة مئوية ٪' : 'مبلغ ثابت د.ع'}
                  </button>
                ))}
              </div>
              <div style={{ position: 'relative' }}>
                <input
                  type="number"
                  min="0"
                  value={discountValue}
                  onChange={(e) => { setDiscountValue(e.target.value); setErrors((e2) => { const n = {...e2}; delete n.discount; return n }) }}
                  placeholder={discountType === 'Percentage' ? '15' : '5000'}
                  style={{ ...inputStyle, paddingInlineEnd: 44 }}
                />
                <span style={{ position: 'absolute', top: '50%', insetInlineEnd: 12, transform: 'translateY(-50%)', fontSize: 12, color: 'var(--ink-3)', fontWeight: 600 }}>
                  {discountType === 'Percentage' ? '٪' : 'د.ع'}
                </span>
              </div>
              {selected && (
                <div style={{ marginTop: 8, fontSize: 12.5, color: 'var(--ink-3)' }}>
                  السعر الأصلي: <strong>{formatIQD(selected.basePriceIQD)}</strong>
                  {newPrice != null && newPrice > 0 && (
                    <> · السعر بعد الخصم: <strong style={{ color: 'var(--brand)' }}>{formatIQD(newPrice)}</strong></>
                  )}
                </div>
              )}
            </div>

            {/* Step 3 — Dates */}
            <div>
              <div style={stepLabel}>٣. المدة</div>
              {errors.dates && <div style={errorStyle}>{errors.dates}</div>}
              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
                <div>
                  <label style={{ fontSize: 12, color: 'var(--ink-3)', display: 'block', marginBottom: 4 }}>يبدأ</label>
                  <input type="datetime-local" value={startsAt} onChange={(e) => setStartsAt(e.target.value)} style={inputStyle} />
                </div>
                <div>
                  <label style={{ fontSize: 12, color: 'var(--ink-3)', display: 'block', marginBottom: 4 }}>ينتهي</label>
                  <input type="datetime-local" value={endsAt} onChange={(e) => { setEndsAt(e.target.value); setErrors((e2) => { const n = {...e2}; delete n.dates; return n }) }} style={inputStyle} />
                </div>
              </div>
              {startsAt && endsAt && (
                <div style={{ marginTop: 6, fontSize: 12.5, color: new Date(endsAt) <= new Date(startsAt) ? 'var(--red)' : 'var(--ink-3)' }}>
                  {durationLabel(startsAt, endsAt)}
                </div>
              )}
            </div>

            {/* Step 4 — Max usage */}
            <div>
              <div style={stepLabel}>٤. الحد الأقصى (اختياري)</div>
              <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: limitUsage ? 10 : 0 }}>
                <button
                  type="button"
                  onClick={() => setLimitUsage((v) => !v)}
                  style={{
                    width: 40, height: 22, borderRadius: 11, border: 'none', cursor: 'pointer',
                    background: limitUsage ? 'var(--green)' : 'var(--line)', position: 'relative',
                  }}
                >
                  <span style={{ position: 'absolute', top: 2, width: 18, height: 18, borderRadius: '50%', background: '#fff', transition: 'left .15s', left: limitUsage ? 19 : 1 }} />
                </button>
                <span style={{ fontSize: 13, color: 'var(--ink-2)' }}>تحديد عدد الاستخدامات</span>
              </div>
              {limitUsage && (
                <input
                  type="number"
                  min="1"
                  value={maxRedemptions}
                  onChange={(e) => setMaxRedemptions(e.target.value)}
                  placeholder="مثال: 100"
                  style={inputStyle}
                />
              )}
            </div>
          </div>

          {/* Right — live preview */}
          <div style={{ padding: '20px 16px', display: 'flex', flexDirection: 'column', gap: 12 }}>
            <div style={{ fontSize: 12, fontWeight: 600, color: 'var(--ink-3)', textTransform: 'uppercase', letterSpacing: '.4px' }}>معاينة</div>
            <div style={{ border: '1px solid var(--line)', borderRadius: 12, overflow: 'hidden', background: 'var(--surface-2)' }}>
              <div style={{ height: 90, background: 'var(--surface)', display: 'grid', placeItems: 'center', fontSize: 32 }}>
                {selected ? '📦' : <span style={{ fontSize: 13, color: 'var(--ink-3)' }}>اختر منتجاً</span>}
              </div>
              <div style={{ padding: '12px 14px' }}>
                <div style={{ fontSize: 14, fontWeight: 700, color: 'var(--ink)', marginBottom: 4 }}>
                  {selected?.nameAr ?? '—'}
                </div>
                {selected && (
                  <>
                    <div style={{ fontSize: 12, color: 'var(--ink-3)', textDecoration: 'line-through' }}>
                      {formatIQD(selected.basePriceIQD)}
                    </div>
                    <div style={{ fontSize: 18, fontWeight: 700, color: 'var(--brand)', marginTop: 2 }}>
                      {newPrice != null && newPrice > 0 ? formatIQD(newPrice) : '—'}
                    </div>
                  </>
                )}
                {discountValue && Number(discountValue) > 0 && (
                  <div style={{ marginTop: 8, display: 'inline-block', background: 'var(--brand)', color: '#fff', borderRadius: 6, padding: '3px 8px', fontSize: 12, fontWeight: 600 }}>
                    {discountType === 'Percentage' ? `خصم ${discountValue}٪` : `خصم ${Number(discountValue).toLocaleString('ar-IQ')} د.ع`}
                  </div>
                )}
                {discountDays > 0 && (
                  <div style={{ marginTop: 6, fontSize: 12, color: 'var(--ink-3)' }}>
                    ينتهي خلال {discountDays} يوم
                  </div>
                )}
              </div>
            </div>
          </div>
        </div>

        {/* Footer */}
        <div style={{ padding: '16px 24px', borderTop: '1px solid var(--line)', display: 'flex', gap: 10, flexShrink: 0 }}>
          <button
            onClick={handleSubmit}
            disabled={isPending}
            style={{
              flex: 1, height: 40, borderRadius: 8, border: 'none', cursor: isPending ? 'not-allowed' : 'pointer',
              background: isPending ? 'var(--line)' : 'var(--brand)',
              color: '#fff', fontSize: 14, fontWeight: 600, fontFamily: 'inherit',
              display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 8,
            }}
          >
            {isPending ? 'جاري النشر...' : 'نشر العرض'}
          </button>
          <button
            onClick={onClose}
            style={{ height: 40, padding: '0 18px', borderRadius: 8, border: '1px solid var(--line)', background: 'var(--surface)', cursor: 'pointer', fontSize: 14, fontFamily: 'inherit', color: 'var(--ink-2)' }}
          >
            إلغاء
          </button>
        </div>
      </div>
    </>
  )
}

const stepLabel: React.CSSProperties = {
  fontSize: 13, fontWeight: 700, color: 'var(--ink)', marginBottom: 10,
}

const inputStyle: React.CSSProperties = {
  width: '100%', height: 38, border: '1px solid var(--line)', background: 'var(--surface)',
  borderRadius: 8, padding: '0 10px', fontSize: 13, outline: 'none', fontFamily: 'inherit',
  boxSizing: 'border-box',
}

const errorStyle: React.CSSProperties = {
  fontSize: 12, color: 'var(--red)', marginBottom: 6,
}
