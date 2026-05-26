import { useState } from 'react'
import { useQuery } from '@tanstack/react-query'
import { useMerchants, useVerifyMerchant, useDeactivateMerchant, useCreateMerchant } from '../hooks/useMerchants'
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
import type { AdminMerchant } from '../types'
import toast from 'react-hot-toast'
import client from '../api/client'
import { EP } from '../api/endpoints'

type LocationCity = { city: string; districts: { id: number; district: string }[] }

const TABS = [
  { key: '',           label: AR.allMerchants },
  { key: 'Pending',    label: AR.pendingTab },
  { key: 'Verified',   label: AR.activeMerchantsTab },
  { key: 'Suspended',  label: AR.suspendedTab },
  { key: 'Rejected',   label: AR.inactiveTab },
]

const VERIF_VARIANT: Record<string, 'default' | 'green' | 'amber' | 'red' | 'blue'> = {
  Pending:   'amber',
  Verified:  'green',
  Premium:   'blue',
  Rejected:  'red',
  Suspended: 'default',
}

const VERIF_LABEL: Record<string, string> = {
  Pending:   AR.pendingTab,
  Verified:  AR.verified,
  Premium:   'مميّز',
  Rejected:  AR.inactiveTab,
  Suspended: AR.suspendedTab,
}

export default function Merchants() {
  const [tab, setTab]         = useState('')
  const [search, setSearch]   = useState('')
  const [selected, setSelected] = useState<AdminMerchant | null>(null)
  const [verifyNote, setVerifyNote] = useState('')
  const [confirmDeactivate, setConfirmDeactivate] = useState<AdminMerchant | null>(null)
  const [showCreate, setShowCreate] = useState(false)
  const [newFullName, setNewFullName]   = useState('')
  const [newStoreName, setNewStoreName] = useState('')
  const [newPhone, setNewPhone]         = useState('')
  const [newCity, setNewCity]           = useState('')
  const locationsQ = useQuery({
    queryKey: ['admin-iraq-locations'],
    queryFn: () => client.get(EP.LOCATIONS).then((r) => (Array.isArray(r.data?.data) ? r.data.data : [])),
    staleTime: 300_000,
  })
  const locations: LocationCity[] = Array.isArray(locationsQ.data) ? locationsQ.data : []

  const { data: merchants, isLoading } = useMerchants({
    verificationStatus: tab || undefined,
    search: search || undefined,
  })
  const verifyMut     = useVerifyMerchant()
  const deactivateMut = useDeactivateMerchant()
  const createMut     = useCreateMerchant()

  const pendingCount  = merchants?.filter((m) => m.verificationStatus === 'Pending').length ?? 0
  const verifiedCount = merchants?.filter((m) => m.verificationStatus === 'Verified').length ?? 0

  const apiBase = import.meta.env.VITE_API_URL ?? '/api'
  const catalogBaseFromApi = apiBase.startsWith('http')
    ? apiBase.replace(/\/api\/?$/, '')
    : ''

  function privateLink(m: AdminMerchant) {
    if (catalogBaseFromApi && m.catalogSlug) {
      return `${catalogBaseFromApi}/m/${encodeURIComponent(m.catalogSlug)}`
    }
    if (m.catalogUrl && m.catalogUrl.trim().length > 0) return m.catalogUrl
    if (!m.catalogSlug) return ''
    return `http://localhost:5092/m/${encodeURIComponent(m.catalogSlug)}`
  }

  async function copyPrivateLink(m: AdminMerchant) {
    const link = privateLink(m)
    if (!link) {
      toast.error('لا يوجد slug لهذا التاجر')
      return
    }
    try {
      await navigator.clipboard.writeText(link)
      toast.success('تم نسخ رابط الكتالوج')
    } catch {
      toast.error(AR.errorGeneric)
    }
  }

  async function handleVerify(status: 'Verified' | 'Rejected') {
    if (!selected) return
    try {
      await verifyMut.mutateAsync({ id: selected.id, status, note: verifyNote || undefined })
      toast.success(status === 'Verified' ? 'تم توثيق التاجر' : 'تم رفض طلب التوثيق')
      setSelected(null)
      setVerifyNote('')
    } catch {
      toast.error(AR.errorGeneric)
    }
  }

  async function handleSetSpecial(merchant: AdminMerchant, makeSpecial: boolean) {
    try {
      await verifyMut.mutateAsync({
        id: merchant.id,
        status: makeSpecial ? 'Premium' : 'Verified',
      })
      toast.success(makeSpecial ? 'تم تمييز التاجر' : 'تم إلغاء التمييز')
    } catch {
      toast.error(AR.errorGeneric)
    }
  }

  async function handleCreate() {
    if (!newFullName.trim() || !newStoreName.trim() || !newPhone.trim()) {
      toast.error('أدخل الاسم واسم المتجر والهاتف')
      return
    }
    try {
      await createMut.mutateAsync({ fullName: newFullName, storeName: newStoreName, phoneNumber: newPhone, city: newCity || undefined })
      toast.success('تم إضافة التاجر')
      setShowCreate(false)
      setNewFullName(''); setNewStoreName(''); setNewPhone(''); setNewCity('')
    } catch (e: any) {
      toast.error(e?.response?.data?.message ?? AR.errorGeneric)
    }
  }

  async function handleDeactivate() {
    if (!confirmDeactivate) return
    try {
      await deactivateMut.mutateAsync(confirmDeactivate.id)
      toast.success('تم تعليق التاجر')
      setConfirmDeactivate(null)
    } catch {
      toast.error(AR.errorGeneric)
    }
  }

  return (
    <>
      <TopBar title={AR.merchants} actions={
        can('merchant.create') ? <Button variant="primary" onClick={() => setShowCreate(true)}>{AR.newMerchant}</Button> : undefined
      } />

      <div style={{ padding: 24, display: 'flex', flexDirection: 'column', gap: 16, flex: 1, overflow: 'hidden' }}>

        {/* KPIs */}
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: 14 }}>
          <MiniKpi label={AR.totalMerchants}  value={(merchants?.length ?? 0).toLocaleString('ar-IQ')} />
          <MiniKpi label={AR.activeMerchantsTab} value={verifiedCount.toLocaleString('ar-IQ')} accent="green" />
          <MiniKpi label={AR.pendingVerif}    value={pendingCount.toLocaleString('ar-IQ')} accent="amber" />
          <MiniKpi label={AR.suspendedTab}    value={(merchants?.filter((m) => m.verificationStatus === 'Suspended').length ?? 0).toLocaleString('ar-IQ')} />
        </div>

        {/* Filters */}
        <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
          <input
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder={AR.searchMerchants}
            style={{
              height: 34, border: '1px solid var(--line)', borderRadius: 8,
              padding: '0 12px', fontSize: 13, fontFamily: 'inherit',
              background: 'var(--bg)', color: 'var(--ink)', width: 260, outline: 'none',
            }}
          />
          <div style={{ display: 'flex', gap: 4 }}>
            {TABS.map((t) => (
              <button
                key={t.key}
                onClick={() => setTab(t.key)}
                style={{
                  height: 34, padding: '0 14px', borderRadius: 8,
                  fontSize: 12.5, fontWeight: 600, cursor: 'pointer', fontFamily: 'inherit',
                  background: tab === t.key ? 'var(--ink)' : 'var(--surface)',
                  color: tab === t.key ? '#fff' : 'var(--ink-2)',
                  border: tab === t.key ? '1px solid var(--ink)' : '1px solid var(--line)',
                }}
              >
                {t.label}
              </button>
            ))}
          </div>
        </div>

        {/* Table */}
        <Card style={{ flex: 1, overflow: 'hidden', display: 'flex', flexDirection: 'column' }}>
          <CardBody tight style={{ flex: 1, overflow: 'auto' }}>
            {isLoading ? (
              <TableSkeleton rows={8} />
            ) : !merchants?.length ? (
              <EmptyState message={AR.noMerchants} />
            ) : (
              <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 12.5 }}>
                <thead style={{ position: 'sticky', top: 0, background: 'var(--surface)', zIndex: 1 }}>
                  <tr style={{ borderBottom: '1px solid var(--line-2)' }}>
                    {[AR.merchant, AR.sector, AR.joinDate, 'جاهزية الكتالوج', AR.ordersThirty, AR.volume, AR.status, ''].map((h, i) => (
                      <th key={i} style={{ padding: '10px 14px', textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11, whiteSpace: 'nowrap' }}>{h}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {merchants.map((m) => (
                    <tr
                      key={m.id}
                      onClick={() => { setSelected(m); setVerifyNote('') }}
                      style={{ borderBottom: '1px solid var(--line-2)', cursor: 'pointer' }}
                    >
                      <td style={{ padding: '10px 14px' }}>
                        <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                          <Avatar name={m.storeName} />
                          <div>
                            <div style={{ fontWeight: 700, fontSize: 13 }}>{m.storeName}</div>
                            <div style={{ fontSize: 11.5, color: 'var(--ink-3)' }}>{m.fullName}</div>
                          </div>
                        </div>
                      </td>
                      <td style={{ padding: '10px 14px', color: 'var(--ink-2)' }}>{m.city}</td>
                      <td style={{ padding: '10px 14px', color: 'var(--ink-2)', whiteSpace: 'nowrap' }}>
                        {formatArabicDate(m.createdAt)}
                      </td>
                      <td style={{ padding: '10px 14px' }}>
                        <Badge variant={m.catalogSlug && m.isCatalogActive ? 'green' : 'amber'}>
                          {m.catalogSlug && m.isCatalogActive ? 'جاهز' : 'غير جاهز'}
                        </Badge>
                      </td>
                      <td style={{ padding: '10px 14px' }} className="num">
                        {m.orderCount.toLocaleString('ar-IQ')}
                      </td>
                      <td style={{ padding: '10px 14px' }}>
                        <MoneyDisplay amount={m.totalVolumeIQD} />
                      </td>
                      <td style={{ padding: '10px 14px' }}>
                        <Badge variant={VERIF_VARIANT[m.verificationStatus] ?? 'default'}>
                          {VERIF_LABEL[m.verificationStatus] ?? m.verificationStatus}
                        </Badge>
                      </td>
                      <td style={{ padding: '10px 14px' }} onClick={(e) => e.stopPropagation()}>
                        <div style={{ display: 'flex', gap: 6 }}>
                          {m.verificationStatus === 'Pending' && can('merchant.verify') && (
                            <Button size="sm" variant="success" onClick={() => { setSelected(m); setVerifyNote('') }}>
                              {AR.verifyMerchant}
                            </Button>
                          )}
                          {(m.verificationStatus === 'Verified' || m.verificationStatus === 'Premium') && can('merchant.verify') && (
                            <Button
                              size="sm"
                              variant={m.verificationStatus === 'Premium' ? 'ghost' : 'primary'}
                              onClick={() => handleSetSpecial(m, m.verificationStatus !== 'Premium')}
                            >
                              {m.verificationStatus === 'Premium' ? 'إلغاء مميّز' : 'جعله مميّز'}
                            </Button>
                          )}
                          {(m.verificationStatus === 'Verified' || m.verificationStatus === 'Premium') && can('merchant.suspend') && (
                            <Button size="sm" variant="danger" onClick={() => setConfirmDeactivate(m)}>
                              {AR.suspendMerchant}
                            </Button>
                          )}
                        </div>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            )}
          </CardBody>
        </Card>
      </div>

      {/* Verify / Detail Modal */}
      <Modal
        open={!!selected}
        onClose={() => setSelected(null)}
        title={selected?.storeName ?? ''}
        width={560}
        footer={
          selected?.verificationStatus === 'Pending' ? (
            <>
              <Button variant="ghost" onClick={() => setSelected(null)}>{AR.cancel}</Button>
              <Button variant="danger" onClick={() => handleVerify('Rejected')} disabled={verifyMut.isPending}>
                {AR.rejectMerchant}
              </Button>
              <Button variant="success" onClick={() => handleVerify('Verified')} disabled={verifyMut.isPending}>
                {verifyMut.isPending ? '…' : AR.approveMerchant}
              </Button>
            </>
          ) : (
            <Button variant="ghost" onClick={() => setSelected(null)}>{AR.cancel}</Button>
          )
        }
      >
        {selected && (
          <div style={{ padding: 20, display: 'flex', flexDirection: 'column', gap: 16 }}>
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 12 }}>
              <InfoRow label={AR.merchant}   value={selected.storeName} />
              <InfoRow label="الاسم"         value={selected.fullName} />
              <InfoRow label={AR.phone}       value={<span className="num">{selected.phoneNumber}</span>} />
              <InfoRow label={AR.joinDate}    value={formatArabicDate(selected.createdAt)} />
              <InfoRow label={AR.location}    value={selected.city} />
              <InfoRow label={AR.status}      value={
                <Badge variant={VERIF_VARIANT[selected.verificationStatus] ?? 'default'}>
                  {VERIF_LABEL[selected.verificationStatus] ?? selected.verificationStatus}
                </Badge>
              } />
              <InfoRow label={AR.ordersThirty} value={<span className="num">{selected.orderCount.toLocaleString('ar-IQ')}</span>} />
              <InfoRow label={AR.volume}       value={<MoneyDisplay amount={selected.totalVolumeIQD} bold />} />
              <InfoRow label="Slug الكتالوج"   value={<span className="num">{selected.catalogSlug || '—'}</span>} />
              <InfoRow label="رابط الكتالوج" value={
                selected.catalogSlug ? (
                  <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                    <a href={privateLink(selected)} target="_blank" rel="noopener noreferrer" style={{ fontSize: 12.5, color: 'var(--brand)' }}>
                      فتح الرابط ↗
                    </a>
                    <Button size="sm" variant="ghost" onClick={() => copyPrivateLink(selected)}>
                      نسخ
                    </Button>
                  </div>
                ) : '—'
              } />
            </div>

            {selected.licenseDocumentUrl && (
              <div>
                <div style={{ fontSize: 11, fontWeight: 600, color: 'var(--ink-4)', marginBottom: 6, textTransform: 'uppercase', letterSpacing: '.4px' }}>
                  وثيقة الترخيص
                </div>
                <a
                  href={selected.licenseDocumentUrl}
                  target="_blank"
                  rel="noopener noreferrer"
                  style={{ fontSize: 13, color: 'var(--brand)', textDecoration: 'underline' }}
                >
                  عرض الوثيقة ↗
                </a>
              </div>
            )}

            {selected.verificationStatus === 'Pending' && (
              <div>
                <label style={{ fontSize: 12.5, fontWeight: 600, color: 'var(--ink-2)', display: 'block', marginBottom: 6 }}>
                  ملاحظة (اختياري)
                </label>
                <textarea
                  value={verifyNote}
                  onChange={(e) => setVerifyNote(e.target.value)}
                  rows={2}
                  placeholder="سبب الرفض أو ملاحظات التوثيق…"
                  style={{
                    width: '100%', border: '1px solid var(--line)', borderRadius: 8,
                    padding: '8px 12px', fontSize: 13, fontFamily: 'inherit',
                    background: 'var(--bg)', color: 'var(--ink)', outline: 'none',
                    resize: 'vertical', boxSizing: 'border-box',
                  }}
                />
              </div>
            )}
          </div>
        )}
      </Modal>

      {/* Create Merchant Modal */}
      <Modal open={showCreate} onClose={() => setShowCreate(false)} title={AR.newMerchant} width={440}
        footer={<>
          <Button variant="ghost" onClick={() => setShowCreate(false)}>{AR.cancel}</Button>
          <Button variant="primary" onClick={handleCreate} disabled={createMut.isPending}>{createMut.isPending ? '…' : 'إضافة تاجر'}</Button>
        </>}
      >
        <div style={{ padding: 20, display: 'flex', flexDirection: 'column', gap: 14 }}>
          {[
            { label: 'الاسم الكامل',   value: newFullName,   set: setNewFullName,   ph: 'أحمد محمد' },
            { label: 'اسم المتجر',     value: newStoreName,  set: setNewStoreName,  ph: 'الخليج للسناكس' },
            { label: AR.phone,          value: newPhone,      set: setNewPhone,      ph: '07xxxxxxxxx' },
            { label: AR.location,       value: newCity,       set: setNewCity,       ph: 'بغداد' },
          ].map(f => (
            <div key={f.label}>
              <label style={{ fontSize: 12.5, fontWeight: 600, color: 'var(--ink-2)', display: 'block', marginBottom: 6 }}>{f.label}</label>
              {f.label === AR.location ? (
                <select
                  value={newCity}
                  onChange={(e) => setNewCity(e.target.value)}
                  disabled={locations.length === 0}
                  style={{ width: '100%', height: 36, border: '1px solid var(--line)', borderRadius: 8, padding: '0 12px', fontSize: 13, fontFamily: 'inherit', background: 'var(--bg)', color: 'var(--ink)', outline: 'none', boxSizing: 'border-box' }}
                >
                  <option value="">اختر المدينة…</option>
                  {locations.map((l) => <option key={l.city} value={l.city}>{l.city}</option>)}
                </select>
              ) : (
                <input value={f.value} onChange={e => f.set(e.target.value)} placeholder={f.ph}
                  style={{ width: '100%', height: 36, border: '1px solid var(--line)', borderRadius: 8, padding: '0 12px', fontSize: 13, fontFamily: 'inherit', background: 'var(--bg)', color: 'var(--ink)', outline: 'none', boxSizing: 'border-box' }} />
              )}
            </div>
          ))}
          {locations.length === 0 && (
            <div style={{ fontSize: 11.5, color: 'var(--red)' }}>
              تعذر تحميل مدن العراق من الخادم. لا يتم استخدام بيانات افتراضية.
            </div>
          )}
        </div>
      </Modal>

      {/* Confirm Suspend Modal */}
      <Modal
        open={!!confirmDeactivate}
        onClose={() => setConfirmDeactivate(null)}
        title={AR.suspendMerchant}
        width={380}
        footer={
          <>
            <Button variant="ghost" onClick={() => setConfirmDeactivate(null)}>{AR.cancel}</Button>
            <Button variant="danger" onClick={handleDeactivate} disabled={deactivateMut.isPending}>
              {deactivateMut.isPending ? '…' : AR.confirm}
            </Button>
          </>
        }
      >
        <div style={{ padding: '20px 22px', fontSize: 13.5, color: 'var(--ink-2)', lineHeight: 1.7 }}>
          هل تريد تعليق حساب <strong>{confirmDeactivate?.storeName}</strong>؟ لن يتمكن التاجر من تلقي طلبات جديدة.
        </div>
      </Modal>
    </>
  )
}

function Avatar({ name }: { name: string }) {
  const initials = name.substring(0, 2)
  const hue = (name.charCodeAt(0) * 47) % 360
  return (
    <div style={{
      width: 34, height: 34, borderRadius: 8, flexShrink: 0,
      background: `hsl(${hue}, 55%, 88%)`, color: `hsl(${hue}, 45%, 35%)`,
      display: 'grid', placeItems: 'center', fontSize: 12, fontWeight: 700,
    }}>
      {initials}
    </div>
  )
}

function MiniKpi({ label, value, accent }: { label: string; value: string; accent?: 'green' | 'amber' }) {
  const color = accent === 'green' ? 'var(--green)' : accent === 'amber' ? 'var(--amber)' : 'var(--ink-2)'
  const bg    = accent === 'green' ? 'var(--green-soft)' : accent === 'amber' ? 'var(--amber-soft)' : 'var(--surface)'
  return (
    <div style={{ background: bg, borderRadius: 'var(--radius-lg)', padding: '14px 18px', border: '1px solid var(--line)' }}>
      <div style={{ fontSize: 11.5, color, fontWeight: 600, marginBottom: 4 }}>{label}</div>
      <div style={{ fontSize: 24, fontWeight: 800, color, lineHeight: 1 }} className="num">{value}</div>
    </div>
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
