import { FormEvent, useEffect, useMemo, useState } from 'react'
import { useLocation } from 'react-router-dom'

type CatalogProduct = { id: string; nameAr: string; nameEn: string; category: string; minOrderQuantity: number; basePriceIQD: number; basePriceUSD: number; availability: string }
type CartItem = { productId: string; qty: number; minQty: number; name: string; price: number }

const API_BASE = (import.meta as any).env?.VITE_API_URL ?? '/api'

export function App() {
  const location = useLocation()
  const slug = useMemo(() => location.pathname.split('/').filter(Boolean)[1] ?? '', [location.pathname])
  const [products, setProducts] = useState<CatalogProduct[]>([])
  const [merchant, setMerchant] = useState<any>(null)
  const [cart, setCart] = useState<Record<string, CartItem>>({})
  const [message, setMessage] = useState('')
  const [phone, setPhone] = useState('')
  const [orderNumber, setOrderNumber] = useState('')
  const [token, setToken] = useState(localStorage.getItem('karum_retailer_token') ?? '')
  const [orders, setOrders] = useState<any[]>([])

  useEffect(() => {
    if (!slug) return
    fetch(`${API_BASE}/catalog/${encodeURIComponent(slug)}`).then((r) => r.json()).then((j) => {
      if (!j?.success) return setMessage('تعذر تحميل الكتالوج')
      setMerchant(j.data.merchant)
      setProducts(j.data.products ?? [])
    }).catch(() => setMessage('تعذر تحميل الكتالوج'))
  }, [slug])

  useEffect(() => {
    if (!token) return
    fetch(`${API_BASE}/orders/me`, { headers: { Authorization: `Bearer ${token}` } }).then((r) => r.json()).then((j) => {
      if (j?.success) setOrders(Array.isArray(j.data) ? j.data : [])
    })
  }, [token])

  const total = Object.values(cart).reduce((s, i) => s + i.qty * i.price, 0)

  const submitGuest = async (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault()
    const form = new FormData(e.currentTarget)
    const items = Object.values(cart).map((x) => ({ productId: x.productId, quantity: x.qty }))
    const payload = {
      retailerName: String(form.get('retailerName') ?? ''),
      phone: String(form.get('phone') ?? ''),
      shopName: String(form.get('shopName') ?? ''),
      area: String(form.get('area') ?? ''),
      address: String(form.get('address') ?? ''),
      notes: String(form.get('notes') ?? ''),
      items,
    }
    const res = await fetch(`${API_BASE}/catalog/${encodeURIComponent(slug)}/orders`, { method: 'POST', headers: { 'Content-Type': 'application/json', 'X-Idempotency-Key': crypto.randomUUID() }, body: JSON.stringify(payload) })
    const data = await res.json()
    if (!res.ok || !data?.success) return setMessage('فشل إرسال الطلب')
    setOrderNumber(data.data.orderNumber)
    setPhone(payload.phone)
    setMessage('تم إرسال الطلب. سجّل الدخول عبر OTP لمشاهدة سجل الطلبات.')
  }

  const otpLogin = async () => {
    const send = await fetch(`${API_BASE}/auth/send-otp`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ phoneNumber: phone }) })
    if (!send.ok) return setMessage('فشل إرسال OTP')
    const code = prompt('أدخل رمز OTP')
    if (!code) return
    const verify = await fetch(`${API_BASE}/auth/verify-otp`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ phoneNumber: phone, code }) })
    const vj = await verify.json()
    const t = vj?.token ?? vj?.data?.token
    if (!t) return setMessage('فشل تسجيل الدخول')
    localStorage.setItem('karum_retailer_token', t)
    setToken(t)
    if (orderNumber) {
      await fetch(`${API_BASE}/catalog/orders/${encodeURIComponent(orderNumber)}/claim`, { method: 'POST', headers: { Authorization: `Bearer ${t}` } })
    }
    setMessage('تم تسجيل الدخول وربط أول طلب بالحساب')
  }

  return <div className='catalog'>
    <div className='header'>
      <h1>{merchant?.storeName ?? 'الكتالوج'}</h1>
      <p className='muted'>إجمالي السلة: {Math.round(total).toLocaleString('ar-IQ')} د.ع</p>
    </div>
    <div className='grid'>
    <div className='products'>
      {products.map((p) => <div className='product' key={p.id}>
        <strong>{p.nameAr || p.nameEn}</strong>
        <div>{Math.round((p.basePriceIQD > 0 ? p.basePriceIQD : p.basePriceUSD * 1310)).toLocaleString('ar-IQ')} د.ع</div>
        <button onClick={() => setCart((c) => {
          const ex = c[p.id] ?? { productId: p.id, qty: 0, minQty: Math.max(1, p.minOrderQuantity || 1), name: p.nameAr || p.nameEn, price: p.basePriceIQD > 0 ? p.basePriceIQD : p.basePriceUSD * 1310 }
          ex.qty = ex.qty <= 0 ? ex.minQty : ex.qty + 1
          return { ...c, [p.id]: ex }
        })}>إضافة</button>
      </div>)}
    </div>
    <div className='cart'>
    <form className='form' onSubmit={submitGuest}>
      <input name='retailerName' placeholder='الاسم' required />
      <input name='phone' placeholder='الهاتف' required />
      <input name='shopName' placeholder='اسم المحل' required />
      <input name='area' placeholder='المنطقة' required />
      <input name='address' placeholder='العنوان' required />
      <textarea name='notes' placeholder='ملاحظات' />
      <button type='submit'>إرسال أول طلب بدون تسجيل</button>
    </form>

    {orderNumber && <div style={{ marginTop: 12 }}>
      <div>رقم الطلب: {orderNumber}</div>
      <button onClick={otpLogin}>تسجيل الدخول ومشاهدة سجل الطلبات</button>
    </div>}

    {orders.length > 0 && <div style={{ marginTop: 16 }}>
      <h3>سجل الطلبات</h3>
      {orders.map((o) => <div key={o.id} style={{ borderTop: '1px solid #ddd', padding: '8px 0' }}>
        <strong>{o.orderNumber}</strong> - {o.merchantName} - {o.status}
        <button onClick={async () => {
          if (!token) return
          const res = await fetch(`${API_BASE}/orders/quick-reorder`, { method: 'POST', headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` }, body: JSON.stringify({ originalOrderId: o.id }) })
          const j = await res.json()
          if (!j?.success) return setMessage('تعذر إعادة الطلب')
          setMessage('تم تحميل طلب سابق في سلة جديدة مع الأسعار الحالية')
        }}>إعادة الطلب</button>
      </div>)}
    </div>}

    {message && <p>{message}</p>}
    </div>
    </div>
  </div>
}
