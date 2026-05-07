import { useState } from 'react'
import { useRetailers, useUpdateCreditLimit, useSuspendRetailer } from '../hooks/useRetailers'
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
import type { AdminRetailer } from '../types'
import toast from 'react-hot-toast'

export default function Retailers() {
  const [search, setSearch]           = useState('')
  const [creditModal, setCreditModal] = useState<AdminRetailer | null>(null)
  const [suspendTarget, setSuspendTarget] = useState<AdminRetailer | null>(null)
  const [newLimit, setNewLimit]       = useState('')
  const [limitReason, setLimitReason] = useState('')

  const { data: retailers, isLoading } = useRetailers(search || undefined)
  const creditMut  = useUpdateCreditLimit()
  const suspendMut = useSuspendRetailer()

  async function handleCredit() {
    if (!creditModal) return
    const n = Number(newLimit)
    if (!n || n < 0) { toast.error('أدخل مبلغاً صحيحاً'); return }
    try {
      await creditMut.mutateAsync({ id: creditModal.id, newLimitIQD: n, reason: limitReason || undefined })
      toast.success('تم تحديث حد الائتمان')
      setCreditModal(null)
    } catch { toast.error(AR.errorGeneric) }
  }

  async function handleSuspend() {
    if (!suspendTarget) return
    try {
      await suspendMut.mutateAsync(suspendTarget.id)
      toast.success('تم تعليق البقّال')
      setSuspendTarget(null)
    } catch { toast.error(AR.errorGeneric) }
  }

  const total      = retailers?.length ?? 0
  const totalSpent = retailers?.reduce((s, r) => s + r.totalSpentIQD, 0) ?? 0

  return (
    <>
      <TopBar title={AR.retailers} />

      <div style={{ padding: 24, display: 'flex', flexDirection: 'column', gap: 16, flex: 1, overflow: 'hidden' }}>

        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 14 }}>
          <MiniKpi label={AR.totalRetailers} value={total.toLocaleString('ar-IQ')} />
          <MiniKpi label={AR.totalSpending}  value={<MoneyDisplay amount={totalSpent} bold />} accent="green" />
          <MiniKpi label={AR.pendingVerif}   value={(retailers?.filter(r => r.verificationStatus === 'Pending').length ?? 0).toLocaleString('ar-IQ')} accent="amber" />
        </div>

        <input
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          placeholder={AR.search}
          style={{ height: 34, border: '1px solid var(--line)', borderRadius: 8, padding: '0 12px', fontSize: 13, fontFamily: 'inherit', background: 'var(--bg)', color: 'var(--ink)', width: 280, outline: 'none' }}
        />

        <Card style={{ flex: 1, overflow: 'hidden', display: 'flex', flexDirection: 'column' }}>
          <CardBody tight style={{ flex: 1, overflow: 'auto' }}>
            {isLoading ? <TableSkeleton rows={8} /> : !retailers?.length ? <EmptyState message={AR.noRetailers} /> : (
              <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 12.5 }}>
                <thead style={{ position: 'sticky', top: 0, background: 'var(--surface)', zIndex: 1 }}>
                  <tr style={{ borderBottom: '1px solid var(--line-2)' }}>
                    {[AR.retailer, AR.location, AR.creditLimit, AR.creditUsed, AR.ordersThirty, AR.totalSpending, AR.reputation, AR.status, ''].map((h, i) => (
                      <th key={i} style={{ padding: '10px 14px', textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11, whiteSpace: 'nowrap' }}>{h}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {retailers.map((r) => {
                    const usedPct = r.creditLimitIQD > 0 ? (r.creditUsedIQD / r.creditLimitIQD) * 100 : 0
                    return (
                      <tr key={r.id} style={{ borderBottom: '1px solid var(--line-2)' }}>
                        <td style={{ padding: '10px 14px' }}>
                          <div style={{ fontWeight: 700 }}>{r.storeName}</div>
                          <div style={{ fontSize: 11.5, color: 'var(--ink-3)' }}>{r.fullName}</div>
                        </td>
                        <td style={{ padding: '10px 14px', color: 'var(--ink-2)' }}>{r.city}</td>
                        <td style={{ padding: '10px 14px' }}><MoneyDisplay amount={r.creditLimitIQD} /></td>
                        <td style={{ padding: '10px 14px' }}>
                          <div style={{ display: 'flex', flexDirection: 'column', gap: 3 }}>
                            <MoneyDisplay amount={r.creditUsedIQD} color={usedPct > 80 ? 'var(--red)' : undefined} />
                            <div style={{ height: 3, width: 80, borderRadius: 2, background: 'var(--surface-2)', overflow: 'hidden' }}>
                              <div style={{ height: '100%', width: `${Math.min(usedPct, 100)}%`, background: usedPct > 80 ? 'var(--red)' : 'var(--brand)', borderRadius: 2 }} />
                            </div>
                          </div>
                        </td>
                        <td style={{ padding: '10px 14px' }} className="num">{r.orderCount.toLocaleString('ar-IQ')}</td>
                        <td style={{ padding: '10px 14px' }}><MoneyDisplay amount={r.totalSpentIQD} /></td>
                        <td style={{ padding: '10px 14px' }}>
                          <span className="num" style={{ fontSize: 13, fontWeight: 700, color: r.reputationScore >= 4 ? 'var(--green)' : r.reputationScore >= 2 ? 'var(--amber)' : 'var(--red)' }}>
                            {r.reputationScore.toFixed(1)}
                          </span>
                        </td>
                        <td style={{ padding: '10px 14px' }}>
                          <Badge variant={r.verificationStatus === 'Verified' ? 'green' : r.verificationStatus === 'Pending' ? 'amber' : 'default'}>
                            {r.verificationStatus === 'Verified' ? AR.verified : r.verificationStatus === 'Pending' ? AR.pendingTab : r.verificationStatus}
                          </Badge>
                        </td>
                        <td style={{ padding: '10px 14px' }}>
                          <div style={{ display: 'flex', gap: 6 }}>
                            {can('retailer.creditLimit') && (
                              <Button size="sm" variant="ghost" onClick={() => { setCreditModal(r); setNewLimit(String(r.creditLimitIQD)); setLimitReason('') }}>
                                {AR.editCreditLimit}
                              </Button>
                            )}
                            {can('retailer.suspend') && (
                              <Button size="sm" variant="danger" onClick={() => setSuspendTarget(r)}>
                                {AR.suspendMerchant}
                              </Button>
                            )}
                          </div>
                        </td>
                      </tr>
                    )
                  })}
                </tbody>
              </table>
            )}
          </CardBody>
        </Card>
      </div>

      <Modal open={!!creditModal} onClose={() => setCreditModal(null)} title={AR.editCreditLimit} width={380}
        footer={<>
          <Button variant="ghost" onClick={() => setCreditModal(null)}>{AR.cancel}</Button>
          <Button variant="primary" onClick={handleCredit} disabled={creditMut.isPending}>{creditMut.isPending ? '…' : AR.save}</Button>
        </>}
      >
        {creditModal && (
          <div style={{ padding: 20, display: 'flex', flexDirection: 'column', gap: 14 }}>
            <div style={{ fontSize: 13, color: 'var(--ink-2)' }}>
              {creditModal.storeName} — الحد الحالي: <MoneyDisplay amount={creditModal.creditLimitIQD} bold />
            </div>
            <div>
              <label style={{ fontSize: 12.5, fontWeight: 600, color: 'var(--ink-2)', display: 'block', marginBottom: 6 }}>الحد الجديد (د.ع)</label>
              <input type="number" value={newLimit} onChange={(e) => setNewLimit(e.target.value)} dir="ltr"
                style={{ width: '100%', height: 36, border: '1px solid var(--line)', borderRadius: 8, padding: '0 12px', fontSize: 14, fontFamily: 'var(--font-mono)', background: 'var(--bg)', color: 'var(--ink)', outline: 'none', boxSizing: 'border-box' }} />
            </div>
            <div>
              <label style={{ fontSize: 12.5, fontWeight: 600, color: 'var(--ink-2)', display: 'block', marginBottom: 6 }}>السبب (اختياري)</label>
              <textarea value={limitReason} onChange={(e) => setLimitReason(e.target.value)} rows={2}
                style={{ width: '100%', border: '1px solid var(--line)', borderRadius: 8, padding: '8px 12px', fontSize: 13, fontFamily: 'inherit', background: 'var(--bg)', color: 'var(--ink)', outline: 'none', resize: 'vertical', boxSizing: 'border-box' }} />
            </div>
          </div>
        )}
      </Modal>

      <Modal open={!!suspendTarget} onClose={() => setSuspendTarget(null)} title="تعليق البقّال" width={360}
        footer={<>
          <Button variant="ghost" onClick={() => setSuspendTarget(null)}>{AR.cancel}</Button>
          <Button variant="danger" onClick={handleSuspend} disabled={suspendMut.isPending}>{suspendMut.isPending ? '…' : AR.confirm}</Button>
        </>}
      >
        <div style={{ padding: '20px 22px', fontSize: 13.5, color: 'var(--ink-2)', lineHeight: 1.7 }}>
          هل تريد تعليق حساب <strong>{suspendTarget?.storeName}</strong>؟
        </div>
      </Modal>
    </>
  )
}

function MiniKpi({ label, value, accent }: { label: string; value: React.ReactNode; accent?: 'green' | 'amber' }) {
  const color = accent === 'green' ? 'var(--green)' : accent === 'amber' ? 'var(--amber)' : 'var(--ink-2)'
  const bg    = accent === 'green' ? 'var(--green-soft)' : accent === 'amber' ? 'var(--amber-soft)' : 'var(--surface)'
  return (
    <div style={{ background: bg, borderRadius: 'var(--radius-lg)', padding: '14px 18px', border: '1px solid var(--line)' }}>
      <div style={{ fontSize: 11.5, color, fontWeight: 600, marginBottom: 4 }}>{label}</div>
      <div style={{ fontSize: 22, fontWeight: 800, color, lineHeight: 1 }}>{value}</div>
    </div>
  )
}
