import { useState } from 'react'
import toast from 'react-hot-toast'
import { AR } from '../constants/arabic'
import { Card, CardHeader, CardTitle, CardBody } from '../components/ui/Card'
import { useFontSize } from '../hooks/useFontSize'

export function Settings() {
  const [storeName, setStoreName] = useState('')
  const [bio, setBio] = useState('')
  const [minOrder, setMinOrder] = useState('')
  const [deliveryFee, setDeliveryFee] = useState('')
  const [deliveryDays, setDeliveryDays] = useState('')
  const [allowCOD, setAllowCOD] = useState(true)
  const [allowCredit, setAllowCredit] = useState(false)
  const [saving, setSaving] = useState(false)
  const { zoom: fontSize, change: changeFont, sizes: fontSizes } = useFontSize()

  function handleSave(e: React.FormEvent) {
    e.preventDefault()
    setSaving(true)
    setTimeout(() => {
      setSaving(false)
      toast.success('تم حفظ الإعدادات')
    }, 800)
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
      <div style={{ marginBottom: 22 }}>
        <h1 style={{ fontSize: 24, fontWeight: 700, letterSpacing: '-.4px' }}>{AR.settings}</h1>
        <p style={{ color: 'var(--ink-3)', fontSize: 13.5, marginTop: 4 }}>{AR.settingsSubtitle}</p>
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
