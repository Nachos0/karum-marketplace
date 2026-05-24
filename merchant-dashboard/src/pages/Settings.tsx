import { useEffect, useMemo, useState } from 'react'
import toast from 'react-hot-toast'
import { useQuery } from '@tanstack/react-query'
import { AR } from '../constants/arabic'
import { Card, CardHeader, CardTitle, CardBody } from '../components/ui/Card'
import { useFontSize } from '../hooks/useFontSize'
import client from '../api/client'
import { EP } from '../api/endpoints'

type LocationCity = { city: string; districts: { id: number; district: string }[] }
const FALLBACK_LOCATIONS: LocationCity[] = [
  { city: 'بغداد', districts: [{ id: 1, district: 'الرصافة' }, { id: 2, district: 'الكرخ' }, { id: 3, district: 'الكرادة' }] },
  { city: 'البصرة', districts: [{ id: 11, district: 'العشار' }, { id: 12, district: 'الزبير' }, { id: 13, district: 'أبو الخصيب' }] },
  { city: 'نينوى', districts: [{ id: 21, district: 'الموصل' }, { id: 22, district: 'تلعفر' }] },
  { city: 'أربيل', districts: [{ id: 31, district: 'مركز أربيل' }, { id: 32, district: 'شقلاوة' }] },
]

export function Settings() {
  const [storeName, setStoreName] = useState('')
  const [bio, setBio] = useState('')
  const [minOrder, setMinOrder] = useState('')
  const [deliveryFee, setDeliveryFee] = useState('')
  const [deliveryDays, setDeliveryDays] = useState('')
  const [allowCOD, setAllowCOD] = useState(true)
  const [allowCredit, setAllowCredit] = useState(false)
  const [city, setCity] = useState('')
  const [deliveryZones, setDeliveryZones] = useState<number[]>([])
  const [saving, setSaving] = useState(false)
  const { zoom: fontSize, change: changeFont, sizes: fontSizes } = useFontSize()
  const profileQ = useQuery({
    queryKey: ['merchant-profile'],
    queryFn: () => client.get(EP.PROFILE).then((r) => r.data?.data ?? {}),
    staleTime: 60_000,
  })
  const locationsQ = useQuery({
    queryKey: ['iraq-locations'],
    queryFn: () => client.get(EP.LOCATIONS).then((r) => (Array.isArray(r.data?.data) ? r.data.data : [])),
    staleTime: 300_000,
  })
  const locations: LocationCity[] = locationsQ.data?.length ? locationsQ.data : FALLBACK_LOCATIONS
  const cityOptions = useMemo(() => locations.map((l) => l.city), [locations])
  const districtOptions = useMemo(() => locations.find((l) => l.city === city)?.districts ?? [], [locations, city])

  useEffect(() => {
    const p = profileQ.data
    if (!p) return
    setStoreName((s) => s || p.storeName || '')
    setMinOrder((s) => s || String(p.minimumOrderValueIQD ?? ''))
    setCity((s) => s || p.city || cityOptions[0] || '')
    setDeliveryZones((z) => (z.length ? z : (Array.isArray(p.deliveryZones) ? p.deliveryZones : [])))
  }, [profileQ.data, cityOptions])

  async function handleSave(e: React.FormEvent) {
    e.preventDefault()
    setSaving(true)
    try {
      await client.patch(EP.PROFILE, {
        storeName: storeName.trim() || undefined,
        city: city || undefined,
        minimumOrderValueIQD: Number(minOrder || 0) || undefined,
        deliveryZones,
      })
      toast.success('تم حفظ الإعدادات')
    } catch {
      toast.error('تعذر حفظ الإعدادات')
    } finally {
      setSaving(false)
    }
  }

  function toggleZone(id: number) {
    setDeliveryZones((prev) => (prev.includes(id) ? prev.filter((x) => x !== id) : [...prev, id]))
  }

  const fieldStyle: React.CSSProperties = {
    width: '100%',
    height: 40,
    border: '1px solid var(--line)',
    borderRadius: 8,
    padding: '0 12px',
    fontSize: 13.5,
    fontFamily: 'inherit',
    outline: 'none',
    background: 'var(--bg)',
    color: 'var(--ink)',
    boxSizing: 'border-box',
  }

  const labelStyle: React.CSSProperties = {
    display: 'block',
    fontSize: 12,
    fontWeight: 600,
    color: 'var(--ink-2)',
    marginBottom: 5,
    letterSpacing: '.3px',
  }

  const rowStyle: React.CSSProperties = {
    display: 'grid',
    gridTemplateColumns: '1fr 1fr',
    gap: 16,
    marginBottom: 16,
  }

  const toggleStyle = (on: boolean): React.CSSProperties => ({
    width: 40,
    height: 22,
    borderRadius: 11,
    background: on ? 'var(--ink)' : 'var(--line)',
    border: 'none',
    cursor: 'pointer',
    position: 'relative',
    transition: 'background .2s',
    flexShrink: 0,
  })

  return (
    <div>
      <div style={{ marginBottom: 22, padding: 16, borderRadius: 14, background: 'linear-gradient(135deg,#1b2f2d 0%,#30524d 48%,#b85a2c 100%)', color: '#fff' }}>
        <h1 style={{ fontSize: 24, fontWeight: 800, letterSpacing: '-.4px' }}>{AR.settings}</h1>
        <p style={{ color: 'rgba(255,255,255,.86)', fontSize: 13.5, marginTop: 4 }}>{AR.settingsSubtitle}</p>
        <div style={{ display: 'flex', gap: 10, marginTop: 10, flexWrap: 'wrap' }}>
          <span style={{ fontSize: 12, background: 'rgba(255,255,255,.14)', padding: '5px 10px', borderRadius: 999 }}>
            المدينة: {city || '—'}
          </span>
          <span style={{ fontSize: 12, background: 'rgba(255,255,255,.14)', padding: '5px 10px', borderRadius: 999 }}>
            مناطق التوصيل: {deliveryZones.length.toLocaleString('ar-IQ')}
          </span>
          <span style={{ fontSize: 12, background: 'rgba(255,255,255,.14)', padding: '5px 10px', borderRadius: 999 }}>
            حد أدنى: {Number(minOrder || 0).toLocaleString('ar-IQ')} د.ع
          </span>
        </div>
      </div>

      <form onSubmit={handleSave} style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
        {/* Store info */}
        <Card>
          <CardHeader>
            <CardTitle>{AR.storeInfo}</CardTitle>
          </CardHeader>
          <CardBody>
            <div style={rowStyle}>
              <div>
                <label style={labelStyle}>{AR.storeName}</label>
                <input
                  value={storeName}
                  onChange={(e) => setStoreName(e.target.value)}
                  style={fieldStyle}
                  placeholder="شركة الهلال للمواد الغذائية"
                />
              </div>
              <div>
                <label style={labelStyle}>{AR.licenseNumber}</label>
                <input
                  style={{ ...fieldStyle, fontFamily: 'IBM Plex Mono, monospace' }}
                  placeholder="IQ-2024-XXXXX"
                  dir="ltr"
                />
              </div>
            </div>
            <div style={{ marginBottom: 16 }}>
              <label style={labelStyle}>{AR.bio}</label>
              <textarea
                value={bio}
                onChange={(e) => setBio(e.target.value)}
                rows={3}
                style={{ ...fieldStyle, height: 'auto', padding: '10px 12px', resize: 'vertical' }}
                placeholder="وصف مختصر لنشاطك التجاري…"
              />
            </div>
            <div>
              <label style={labelStyle}>{AR.mainCategory}</label>
              <select style={fieldStyle}>
                <option>مواد غذائية</option>
                <option>مشروبات</option>
                <option>منظفات ومستلزمات منزلية</option>
                <option>منتجات تجميل</option>
                <option>أخرى</option>
              </select>
            </div>
          </CardBody>
        </Card>

        {/* Shipping & delivery */}
        <Card>
          <CardHeader>
            <CardTitle>{AR.shippingDelivery}</CardTitle>
          </CardHeader>
          <CardBody>
            <div style={rowStyle}>
              <div>
                <label style={labelStyle}>{AR.minOrder} (د.ع)</label>
                <input
                  type="number"
                  value={minOrder}
                  onChange={(e) => setMinOrder(e.target.value)}
                  style={{ ...fieldStyle, fontFamily: 'IBM Plex Mono, monospace' }}
                  placeholder="50000"
                  dir="ltr"
                />
              </div>
              <div>
                <label style={labelStyle}>{AR.deliveryFee} (د.ع)</label>
                <input
                  type="number"
                  value={deliveryFee}
                  onChange={(e) => setDeliveryFee(e.target.value)}
                  style={{ ...fieldStyle, fontFamily: 'IBM Plex Mono, monospace' }}
                  placeholder="5000"
                  dir="ltr"
                />
              </div>
            </div>
            <div>
              <label style={labelStyle}>{AR.estimatedDelivery}</label>
              <input
                value={deliveryDays}
                onChange={(e) => setDeliveryDays(e.target.value)}
                style={fieldStyle}
                placeholder="١–٢ يوم عمل"
              />
            </div>
            <div style={{ marginTop: 16 }}>
              <label style={labelStyle}>مدينة المتجر</label>
              <select value={city} onChange={(e) => { setCity(e.target.value); setDeliveryZones([]) }} style={fieldStyle}>
                <option value="">اختر المدينة…</option>
                {cityOptions.map((c) => <option key={c} value={c}>{c}</option>)}
              </select>
            </div>
            <div style={{ marginTop: 12 }}>
              <label style={labelStyle}>مناطق التوصيل</label>
              <div style={{ marginBottom: 8, fontSize: 11.5, color: 'var(--ink-3)' }}>
                حدّد فقط المناطق التي يمكنك التوصيل لها اليوم.
              </div>
              <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill,minmax(140px,1fr))', gap: 8 }}>
                {districtOptions.map((d) => (
                  <button
                    key={d.id}
                    type="button"
                    onClick={() => toggleZone(d.id)}
                    style={{
                      height: 34, padding: '0 12px', borderRadius: 10, border: '1px solid var(--line)',
                      background: deliveryZones.includes(d.id) ? 'var(--ink)' : 'var(--surface)',
                      color: deliveryZones.includes(d.id) ? '#fff' : 'var(--ink-2)', cursor: 'pointer', fontFamily: 'inherit', fontSize: 12.5, fontWeight: 700,
                    }}
                  >
                    {d.district}
                  </button>
                ))}
              </div>
            </div>
          </CardBody>
        </Card>

        {/* Payment terms */}
        <Card>
          <CardHeader>
            <CardTitle>{AR.paymentTerms}</CardTitle>
          </CardHeader>
          <CardBody style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
            {[
              { label: AR.immediatePayment, sub: 'الدفع فور استلام الطلب', state: true, disabled: true },
              { label: AR.cod, sub: 'الدفع نقداً لمندوب التوصيل', state: allowCOD, toggle: () => setAllowCOD(!allowCOD) },
              { label: AR.creditThirtyDays, sub: AR.verifiedOnly, state: allowCredit, toggle: () => setAllowCredit(!allowCredit) },
            ].map((item, i) => (
              <div key={i} style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 12 }}>
                <div>
                  <div style={{ fontWeight: 600, fontSize: 13.5 }}>{item.label}</div>
                  <div style={{ fontSize: 12, color: 'var(--ink-3)', marginTop: 2 }}>{item.sub}</div>
                </div>
                {item.disabled ? (
                  <div style={{ fontSize: 11.5, color: 'var(--ink-3)', background: 'var(--surface-2)', border: '1px solid var(--line)', borderRadius: 6, padding: '3px 8px' }}>مفعّل دائماً</div>
                ) : (
                  <button
                    type="button"
                    onClick={item.toggle}
                    style={toggleStyle(item.state ?? false)}
                    aria-label={item.state ? 'تعطيل' : 'تفعيل'}
                  >
                    <div style={{
                      position: 'absolute',
                      top: 3,
                      insetInlineStart: item.state ? 21 : 3,
                      width: 16,
                      height: 16,
                      borderRadius: '50%',
                      background: '#fff',
                      transition: 'inset-inline-start .2s',
                    }} />
                  </button>
                )}
              </div>
            ))}
          </CardBody>
        </Card>

        {/* Team */}
        <Card>
          <CardHeader>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', width: '100%' }}>
              <CardTitle>{AR.teamMembers}</CardTitle>
              <button
                type="button"
                style={{ fontSize: 12.5, fontWeight: 600, color: 'var(--brand)', background: 'none', border: 'none', cursor: 'pointer', fontFamily: 'inherit', padding: 0 }}
              >
                {AR.invite}
              </button>
            </div>
          </CardHeader>
          <CardBody>
            <div style={{ color: 'var(--ink-3)', fontSize: 13.5, textAlign: 'center', padding: '12px 0' }}>
              لا يوجد أعضاء إضافيون حتى الآن.
            </div>
          </CardBody>
        </Card>

        {/* Display */}
        <Card>
          <CardHeader>
            <CardTitle>العرض</CardTitle>
          </CardHeader>
          <CardBody>
            <div style={{ fontSize: 12, fontWeight: 600, color: 'var(--ink-2)', marginBottom: 8 }}>حجم الخط</div>
            <div style={{ display: 'flex', gap: 8 }}>
              {fontSizes.map(s => (
                <button key={s.value} type="button" onClick={() => changeFont(s.value)}
                  style={{ height: 34, padding: '0 16px', borderRadius: 8, border: 'none', cursor: 'pointer', fontFamily: 'inherit',
                    fontSize: 13, fontWeight: 600,
                    background: fontSize === s.value ? 'var(--ink)' : 'var(--surface-2)',
                    color: fontSize === s.value ? '#fff' : 'var(--ink-2)',
                  }}>
                  {s.label}
                </button>
              ))}
            </div>
          </CardBody>
        </Card>

        <div style={{ display: 'flex', justifyContent: 'flex-end' }}>
          <button
            type="submit"
            disabled={saving}
            style={{
              height: 38,
              padding: '0 20px',
              borderRadius: 8,
              fontSize: 13.5,
              fontWeight: 600,
              color: '#fff',
              border: 'none',
              background: saving ? 'var(--ink-3)' : 'var(--ink)',
              cursor: saving ? 'not-allowed' : 'pointer',
              fontFamily: 'inherit',
            }}
          >
            {saving ? '…' : AR.saveChanges}
          </button>
        </div>
      </form>
    </div>
  )
}
