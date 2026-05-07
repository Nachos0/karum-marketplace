import { useState } from 'react'
import { useDisputes, useResolveDispute } from '../hooks/useDisputes'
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
import { formatArabicDate, hoursAgo } from '../utils/dates'
import type { Dispute } from '../types'
import toast from 'react-hot-toast'

const SLA_HOURS = 48

const STATUS_TABS = ['', 'Open', 'UnderReview', 'Resolved', 'Rejected']

const STATUS_LABEL: Record<string, string> = {
  Open:        AR.disputeOpen,
  UnderReview: AR.disputeUnderReview,
  Resolved:    AR.disputeResolved,
  Rejected:    AR.disputeRejected,
}

const STATUS_VARIANT: Record<string, 'default' | 'green' | 'red' | 'amber' | 'blue'> = {
  Open:        'amber',
  UnderReview: 'blue',
  Resolved:    'green',
  Rejected:    'default',
}

const TYPE_LABEL: Record<string, string> = {
  WrongItem:      AR.disputeTypeWrong,
  NotDelivered:   AR.disputeTypeNotDel,
  QualityIssue:   AR.disputeTypeQuality,
  PaymentIssue:   AR.disputeTypePayment,
}

const ACTIONS = [
  { value: 'FullRefund',    label: AR.refundFull },
  { value: 'PartialRefund', label: AR.refundPartial },
  { value: 'ReDeliver',     label: AR.reDeliver },
  { value: 'Reject',        label: AR.rejectDispute },
]

function slaHours(d: Dispute): number {
  return hoursAgo(d.createdAt)
}

function SlaTag({ dispute }: { dispute: Dispute }) {
  const hours = slaHours(dispute)
  const breached = hours > SLA_HOURS
  const h = Math.floor(hours)
  return (
    <span style={{
      fontSize: 11, fontWeight: 700, padding: '2px 7px', borderRadius: 5,
      background: breached ? 'var(--red-soft)' : 'var(--surface-2)',
      color: breached ? 'var(--red)' : 'var(--ink-3)',
    }}>
      {h.toLocaleString('ar-IQ')} {AR.hours}
      {breached && ' ⚠'}
    </span>
  )
}

export default function Disputes() {
  const [tab, setTab] = useState('')
  const [selected, setSelected] = useState<Dispute | null>(null)
  const [action, setAction] = useState('FullRefund')
  const [resolution, setResolution] = useState('')
  const [refundAmt, setRefundAmt] = useState('')

  const { data: disputes, isLoading } = useDisputes(tab || undefined)
  const resolveMut = useResolveDispute()

  const openCount    = disputes?.filter((d) => d.status === 'Open').length ?? 0
  const slaBreached  = disputes?.filter((d) => (d.status === 'Open' || d.status === 'UnderReview') && slaHours(d) > SLA_HOURS).length ?? 0
  const resolvedCount= disputes?.filter((d) => d.status === 'Resolved').length ?? 0

  async function handleResolve() {
    if (!selected) return
    if (!resolution.trim()) { toast.error('أدخل ملاحظة القرار'); return }
    try {
      await resolveMut.mutateAsync({
        id: selected.id,
        resolution,
        action,
        refundAmountIQD: action === 'PartialRefund' ? Number(refundAmt) || 0 : undefined,
      })
      toast.success('تم حل النزاع')
      setSelected(null)
      setResolution('')
      setRefundAmt('')
    } catch {
      toast.error(AR.errorGeneric)
    }
  }

  return (
    <>
      <TopBar title={AR.disputes} />

      <div style={{ padding: 24, display: 'flex', flexDirection: 'column', gap: 16, flex: 1, overflow: 'hidden' }}>

        {/* KPI strip */}
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 14 }}>
          <MiniKpi label={AR.activeDisputes}    value={openCount.toLocaleString('ar-IQ')} accent="amber" />
          <MiniKpi label={AR.outsideSla}        value={slaBreached.toLocaleString('ar-IQ')} accent="red" />
          <MiniKpi label={AR.resolvedThisMonth} value={resolvedCount.toLocaleString('ar-IQ')} accent="green" />
        </div>

        {/* Tabs */}
        <div style={{ display: 'flex', gap: 4 }}>
          {STATUS_TABS.map((s) => (
            <button
              key={s}
              onClick={() => setTab(s)}
              style={{
                height: 34, padding: '0 14px', borderRadius: 8,
                fontSize: 12.5, fontWeight: 600, cursor: 'pointer', fontFamily: 'inherit',
                background: tab === s ? 'var(--ink)' : 'var(--surface)',
                color: tab === s ? '#fff' : 'var(--ink-2)',
                border: tab === s ? '1px solid var(--ink)' : '1px solid var(--line)',
              }}
            >
              {s ? (STATUS_LABEL[s] ?? s) : AR.all}
            </button>
          ))}
        </div>

        {/* Table */}
        <Card style={{ flex: 1, overflow: 'hidden', display: 'flex', flexDirection: 'column' }}>
          <CardBody tight style={{ flex: 1, overflow: 'auto' }}>
            {isLoading ? (
              <TableSkeleton rows={8} />
            ) : !disputes?.length ? (
              <EmptyState message={AR.noDisputes} />
            ) : (
              <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 12.5 }}>
                <thead style={{ position: 'sticky', top: 0, background: 'var(--surface)', zIndex: 1 }}>
                  <tr style={{ borderBottom: '1px solid var(--line-2)' }}>
                    {[AR.disputeNumber, AR.disputeOrder, AR.merchant, AR.retailer, AR.disputeReason, AR.amount, AR.disputeAge, AR.status, ''].map((h, i) => (
                      <th key={i} style={{ padding: '10px 14px', textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11, whiteSpace: 'nowrap' }}>{h}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {disputes.map((d) => {
                    const breached = slaHours(d) > SLA_HOURS && (d.status === 'Open' || d.status === 'UnderReview')
                    return (
                      <tr
                        key={d.id}
                        onClick={() => {
                          setSelected(d)
                          setAction('FullRefund')
                          setResolution('')
                          setRefundAmt('')
                        }}
                        style={{
                          borderBottom: '1px solid var(--line-2)', cursor: 'pointer',
                          background: breached ? 'var(--red-soft)' : 'transparent',
                        }}
                      >
                        <td style={{ padding: '10px 14px' }}>
                          <span className="num" style={{ fontWeight: 700, color: 'var(--brand)' }}>#{d.id}</span>
                        </td>
                        <td style={{ padding: '10px 14px' }}>
                          <span className="num" style={{ color: 'var(--ink-2)' }}>#{d.orderNumber}</span>
                        </td>
                        <td style={{ padding: '10px 14px', fontWeight: 600 }}>{d.merchantName}</td>
                        <td style={{ padding: '10px 14px', color: 'var(--ink-2)' }}>{d.retailerName}</td>
                        <td style={{ padding: '10px 14px', color: 'var(--ink-2)' }}>{TYPE_LABEL[d.type] ?? d.type}</td>
                        <td style={{ padding: '10px 14px' }}>
                          <MoneyDisplay amount={d.orderTotal} bold />
                        </td>
                        <td style={{ padding: '10px 14px' }}>
                          <SlaTag dispute={d} />
                        </td>
                        <td style={{ padding: '10px 14px' }}>
                          <Badge variant={STATUS_VARIANT[d.status] ?? 'default'}>
                            {STATUS_LABEL[d.status] ?? d.status}
                          </Badge>
                        </td>
                        <td style={{ padding: '10px 14px' }} onClick={(e) => e.stopPropagation()}>
                          {(d.status === 'Open' || d.status === 'UnderReview') && can('dispute.resolve') && (
                            <Button
                              size="sm"
                              variant="primary"
                              onClick={() => {
                                setSelected(d)
                                setAction('FullRefund')
                                setResolution('')
                                setRefundAmt('')
                              }}
                            >
                              {AR.resolveDispute}
                            </Button>
                          )}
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

      {/* Resolve Modal */}
      <Modal
        open={!!selected}
        onClose={() => setSelected(null)}
        title={selected ? `نزاع #${selected.id} — ${TYPE_LABEL[selected.type] ?? selected.type}` : ''}
        width={540}
        footer={
          <>
            <Button variant="ghost" onClick={() => setSelected(null)}>{AR.cancel}</Button>
            {(selected?.status === 'Open' || selected?.status === 'UnderReview') && (
              <Button variant="primary" onClick={handleResolve} disabled={resolveMut.isPending}>
                {resolveMut.isPending ? '…' : AR.confirmResolution}
              </Button>
            )}
          </>
        }
      >
        {selected && (
          <div style={{ padding: 20, display: 'flex', flexDirection: 'column', gap: 16 }}>

            {/* Dispute info */}
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 12 }}>
              <InfoRow label={AR.merchant}      value={selected.merchantName} />
              <InfoRow label={AR.retailer}      value={selected.retailerName} />
              <InfoRow label={AR.disputeOrder}  value={`#${selected.orderNumber}`} />
              <InfoRow label={AR.amount}        value={<MoneyDisplay amount={selected.orderTotal} bold />} />
              <InfoRow label={AR.date}          value={formatArabicDate(selected.createdAt)} />
              <InfoRow label={AR.disputeAge}    value={<SlaTag dispute={selected} />} />
            </div>

            {selected.description && (
              <div style={{
                background: 'var(--surface-2)', borderRadius: 8, padding: '10px 14px',
                fontSize: 13, color: 'var(--ink-2)', lineHeight: 1.6,
              }}>
                {selected.description}
              </div>
            )}

            {selected.photoUrl && (
              <img
                src={selected.photoUrl}
                alt="صورة النزاع"
                style={{ borderRadius: 8, maxHeight: 180, objectFit: 'cover', border: '1px solid var(--line)' }}
              />
            )}

            {/* Resolution only if open/under review */}
            {(selected.status === 'Open' || selected.status === 'UnderReview') && (
              <>
                <div>
                  <label style={{ fontSize: 12.5, fontWeight: 600, color: 'var(--ink-2)', display: 'block', marginBottom: 8 }}>
                    القرار
                  </label>
                  <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 8 }}>
                    {ACTIONS.map((a) => (
                      <button
                        key={a.value}
                        onClick={() => setAction(a.value)}
                        style={{
                          height: 36, borderRadius: 8, border: 'none', cursor: 'pointer',
                          fontFamily: 'inherit', fontSize: 12.5, fontWeight: 600,
                          background: action === a.value
                            ? (a.value === 'Reject' ? 'var(--red)' : 'var(--ink)')
                            : 'var(--surface-2)',
                          color: action === a.value ? '#fff' : 'var(--ink-2)',
                          transition: 'all .15s',
                        }}
                      >
                        {a.label}
                      </button>
                    ))}
                  </div>
                </div>

                {action === 'PartialRefund' && (
                  <div>
                    <label style={{ fontSize: 12.5, fontWeight: 600, color: 'var(--ink-2)', display: 'block', marginBottom: 6 }}>
                      مبلغ الاسترداد (د.ع)
                    </label>
                    <input
                      type="number"
                      value={refundAmt}
                      onChange={(e) => setRefundAmt(e.target.value)}
                      placeholder="0"
                      dir="ltr"
                      style={{
                        width: '100%', height: 36, border: '1px solid var(--line)', borderRadius: 8,
                        padding: '0 12px', fontSize: 13, fontFamily: 'var(--font-mono)',
                        background: 'var(--bg)', color: 'var(--ink)', outline: 'none', boxSizing: 'border-box',
                      }}
                    />
                  </div>
                )}

                <div>
                  <label style={{ fontSize: 12.5, fontWeight: 600, color: 'var(--ink-2)', display: 'block', marginBottom: 6 }}>
                    {AR.resolutionNote}
                  </label>
                  <textarea
                    value={resolution}
                    onChange={(e) => setResolution(e.target.value)}
                    rows={3}
                    placeholder="وصف القرار…"
                    style={{
                      width: '100%', border: '1px solid var(--line)', borderRadius: 8,
                      padding: '8px 12px', fontSize: 13, fontFamily: 'inherit',
                      background: 'var(--bg)', color: 'var(--ink)', outline: 'none',
                      resize: 'vertical', boxSizing: 'border-box',
                    }}
                  />
                </div>
              </>
            )}

            {/* Already resolved — show resolution */}
            {selected.status === 'Resolved' && selected.resolution && (
              <div>
                <div style={{ fontSize: 11, fontWeight: 600, color: 'var(--ink-4)', marginBottom: 4, textTransform: 'uppercase', letterSpacing: '.4px' }}>
                  القرار
                </div>
                <div style={{
                  background: 'var(--green-soft)', borderRadius: 8, padding: '10px 14px',
                  fontSize: 13, color: 'var(--green)',
                }}>
                  {selected.resolution}
                </div>
              </div>
            )}
          </div>
        )}
      </Modal>
    </>
  )
}

function MiniKpi({ label, value, accent }: { label: string; value: string; accent: 'amber' | 'red' | 'green' }) {
  const colorMap = { amber: 'var(--amber)', red: 'var(--red)', green: 'var(--green)' }
  const bgMap    = { amber: 'var(--amber-soft)', red: 'var(--red-soft)', green: 'var(--green-soft)' }
  return (
    <div style={{
      background: bgMap[accent], borderRadius: 'var(--radius-lg)',
      padding: '14px 18px', border: `1px solid ${colorMap[accent]}22`,
    }}>
      <div style={{ fontSize: 11.5, color: colorMap[accent], fontWeight: 600, marginBottom: 4 }}>{label}</div>
      <div style={{ fontSize: 26, fontWeight: 800, color: colorMap[accent], lineHeight: 1 }} className="num">{value}</div>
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
