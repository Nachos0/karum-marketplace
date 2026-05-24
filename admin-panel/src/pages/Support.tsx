import { useMemo, useState } from 'react'
import toast from 'react-hot-toast'
import { TopBar } from '../components/layout/TopBar'
import { Card, CardBody } from '../components/ui/Card'
import { Badge } from '../components/ui/Badge'
import { Button } from '../components/ui/Button'
import { Modal } from '../components/ui/Modal'
import { TableSkeleton } from '../components/ui/Skeleton'
import { EmptyState } from '../components/ui/EmptyState'
import { formatArabicDate, hoursAgo } from '../utils/dates'
import { can } from '../hooks/usePermissions'
import { useClaimSupportTicket, useSupportReply, useSupportStatus, useSupportTicket, useSupportTickets } from '../hooks/useSupportTickets'
import { useRealtimeMetrics } from '../hooks/useRealtimeMetrics'
import { useCreateSupportMacro, useSupportMacros, useUpdateSupportMacro } from '../hooks/useSupportMacros'
import { useSupportMetrics } from '../hooks/useSupportMetrics'
import type { SupportTicket } from '../types'

const STATUS_TABS = ['', 'Open', 'InProgress', 'WaitingCustomer', 'Resolved', 'Closed']
const STATUS_ACTIONS: Record<string, Array<{ label: string; value: string }>> = {
  Open: [
    { label: 'بدء المعالجة', value: 'InProgress' },
    { label: 'بانتظار العميل', value: 'WaitingCustomer' },
    { label: 'حل التذكرة', value: 'Resolved' },
    { label: 'إغلاق', value: 'Closed' },
  ],
  InProgress: [
    { label: 'بانتظار العميل', value: 'WaitingCustomer' },
    { label: 'حل التذكرة', value: 'Resolved' },
    { label: 'إغلاق', value: 'Closed' },
  ],
  WaitingCustomer: [
    { label: 'استئناف المعالجة', value: 'InProgress' },
    { label: 'حل التذكرة', value: 'Resolved' },
    { label: 'إغلاق', value: 'Closed' },
  ],
  Resolved: [
    { label: 'إعادة فتح', value: 'InProgress' },
    { label: 'إغلاق', value: 'Closed' },
  ],
  Closed: [{ label: 'إعادة فتح', value: 'InProgress' }],
}

function statusTone(s: string): 'default' | 'green' | 'red' | 'amber' | 'blue' {
  switch (s) {
    case 'Open': return 'amber'
    case 'InProgress': return 'blue'
    case 'WaitingCustomer': return 'default'
    case 'Resolved': return 'green'
    case 'Closed': return 'default'
    default: return 'default'
  }
}

function slaTone(ageHours: number): 'default' | 'amber' | 'red' {
  if (ageHours >= 24) return 'red'
  if (ageHours >= 8) return 'amber'
  return 'default'
}

export default function Support() {
  const [tab, setTab] = useState('')
  const [mine, setMine] = useState(false)
  const [source, setSource] = useState('')
  const [category, setCategory] = useState('')
  const [priority, setPriority] = useState('')
  const [selected, setSelected] = useState<SupportTicket | null>(null)
  const [reply, setReply] = useState('')
  const [internalNote, setInternalNote] = useState(false)
  const [nextStatus, setNextStatus] = useState('')
  const [newMacroTitle, setNewMacroTitle] = useState('')
  const [newMacroBody, setNewMacroBody] = useState('')

  const listQ = useSupportTickets({
    status: tab || undefined,
    mine,
    source: source || undefined,
    category: category || undefined,
    priority: priority || undefined,
  })
  const detailQ = useSupportTicket(selected?.id)
  const claim = useClaimSupportTicket()
  const setStatus = useSupportStatus()
  const sendReply = useSupportReply()
  const macrosQ = useSupportMacros(false)
  const createMacro = useCreateSupportMacro()
  const updateMacro = useUpdateSupportMacro()
  const opsMetrics = useSupportMetrics().data
  const realtime = useRealtimeMetrics().data

  const tickets = listQ.data ?? []
  const selectedTicket = detailQ.data ?? selected
  const openCount = useMemo(() => tickets.filter(t => t.status === 'Open').length, [tickets])
  const unassigned = useMemo(() => tickets.filter(t => !t.assignedToAdminId).length, [tickets])
  const avgAge = useMemo(() => {
    if (!tickets.length) return 0
    return Math.round(tickets.reduce((s, t) => s + hoursAgo(t.createdAt), 0) / tickets.length)
  }, [tickets])
  const activeConn = realtime?.activeConnections ?? 0
  const totalConn = Math.max(realtime?.totalConnections ?? 0, 1)
  const connRatio = activeConn / totalConn
  const highLoad = connRatio > 0.75
  const actions = selectedTicket ? STATUS_ACTIONS[selectedTicket.status] ?? [] : []
  const macros = macrosQ.data ?? []

  const applyStatus = async (id: string, status: string) => {
    try {
      await setStatus.mutateAsync({ id, status })
      setNextStatus('')
      toast.success('تم تحديث الحالة')
    } catch {
      toast.error('فشل تحديث الحالة')
    }
  }

  return (
    <>
      <TopBar title="الدعم الفني" actions={
        <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
          <Badge variant={highLoad ? 'red' : 'blue'}>{highLoad ? 'حمولة عالية' : 'Realtime مستقر'}</Badge>
          <Badge variant="brand">{activeConn.toLocaleString('ar-IQ')} اتصال حي</Badge>
        </div>
      } />
      <div style={{ padding: 24, display: 'flex', flexDirection: 'column', gap: 16, flex: 1, overflow: 'hidden' }}>
        <div
          style={{
            borderRadius: 12,
            border: '1px solid color-mix(in srgb, var(--brand) 28%, var(--line))',
            background:
              'linear-gradient(135deg, color-mix(in srgb, var(--brand) 14%, white), color-mix(in srgb, var(--surface) 86%, var(--brand) 14%))',
            padding: 12,
          }}
        >
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(6, minmax(0,1fr))', gap: 10 }}>
            <LiveStat label="الاتصالات الحية" value={activeConn.toLocaleString('ar-IQ')} />
            <LiveStat label="إجمالي الاتصالات" value={(realtime?.totalConnections ?? 0).toLocaleString('ar-IQ')} />
            <LiveStat label="إجمالي الفصل" value={(realtime?.totalDisconnections ?? 0).toLocaleString('ar-IQ')} />
            <LiveStat label="أحداث realtime" value={(realtime?.totalEventsPublished ?? 0).toLocaleString('ar-IQ')} />
            <LiveStat label="معدل الفصل/دقيقة" value={(realtime?.disconnectRatePerMinute ?? 0).toLocaleString('ar-IQ', { maximumFractionDigits: 2 })} />
            <LiveStat label="متوسط إعادة الاتصال" value={(realtime?.reconnectSamples ?? 0) > 0 ? `${Math.round(realtime?.reconnectLatencyAvgMs ?? 0).toLocaleString('ar-IQ')}ms` : '—'} />
          </div>
          <div style={{ height: 6, borderRadius: 999, background: 'color-mix(in srgb, var(--line) 80%, white)', overflow: 'hidden', marginTop: 10 }}>
            <div style={{
              width: `${Math.max(3, Math.min(100, connRatio * 100))}%`,
              height: '100%',
              background: highLoad ? 'var(--red)' : 'var(--brand)',
              transition: 'width .35s ease',
            }} />
          </div>
        </div>

        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(6, 1fr)', gap: 14 }}>
          <MiniKpi label="تذاكر مفتوحة" value={openCount.toLocaleString('ar-IQ')} />
          <MiniKpi label="غير مُسندة" value={unassigned.toLocaleString('ar-IQ')} />
          <MiniKpi label="متوسط العمر (ساعة)" value={avgAge.toLocaleString('ar-IQ')} />
          <MiniKpi label="متوسط أول رد (دقيقة)" value={(opsMetrics?.firstResponseAvgMinutes ?? 0).toLocaleString('ar-IQ', { maximumFractionDigits: 1 })} />
          <MiniKpi label="متوسط الحل (ساعة)" value={(opsMetrics?.resolutionAvgHours ?? 0).toLocaleString('ar-IQ', { maximumFractionDigits: 1 })} />
          <MiniKpi label="معدل إعادة الفتح" value={`${(opsMetrics?.reopenRatePercent ?? 0).toLocaleString('ar-IQ', { maximumFractionDigits: 1 })}%`} />
        </div>

        <div style={{ display: 'flex', gap: 8, alignItems: 'center', flexWrap: 'wrap' }}>
          {STATUS_TABS.map(s => (
            <button key={s} onClick={() => setTab(s)} style={{
              height: 34, padding: '0 12px', borderRadius: 8, border: '1px solid var(--line)', cursor: 'pointer',
              background: tab === s ? 'var(--ink)' : 'var(--surface)', color: tab === s ? '#fff' : 'var(--ink-2)',
              fontWeight: 600, fontFamily: 'inherit', fontSize: 12,
            }}>{s || 'الكل'}</button>
          ))}
          <button onClick={() => setMine(v => !v)} style={{
            height: 34, padding: '0 12px', borderRadius: 8, border: '1px solid var(--line)', cursor: 'pointer',
            background: mine ? 'var(--brand-soft)' : 'var(--surface)', color: mine ? 'var(--brand)' : 'var(--ink-2)',
            fontWeight: 700, fontFamily: 'inherit', fontSize: 12,
          }}>تذاكري فقط</button>
          <select value={source} onChange={(e) => setSource(e.target.value)} style={{ height: 34, borderRadius: 8, border: '1px solid var(--line)', padding: '0 8px', fontFamily: 'inherit', background: 'var(--surface)' }}>
            <option value="">كل المصادر</option>
            <option value="HelpCenter">HelpCenter</option>
            <option value="InActionOrder">InActionOrder</option>
          </select>
          <select value={category} onChange={(e) => setCategory(e.target.value)} style={{ height: 34, borderRadius: 8, border: '1px solid var(--line)', padding: '0 8px', fontFamily: 'inherit', background: 'var(--surface)' }}>
            <option value="">كل الفئات</option>
            <option value="General">General</option>
            <option value="OrderIssue">OrderIssue</option>
            <option value="PaymentIssue">PaymentIssue</option>
            <option value="AddressIssue">AddressIssue</option>
            <option value="Technical">Technical</option>
          </select>
          <select value={priority} onChange={(e) => setPriority(e.target.value)} style={{ height: 34, borderRadius: 8, border: '1px solid var(--line)', padding: '0 8px', fontFamily: 'inherit', background: 'var(--surface)' }}>
            <option value="">كل الأولويات</option>
            <option value="Low">Low</option>
            <option value="Normal">Normal</option>
            <option value="High">High</option>
            <option value="Urgent">Urgent</option>
          </select>
        </div>

        <Card style={{ flex: 1, overflow: 'hidden', display: 'flex', flexDirection: 'column' }}>
          <CardBody tight style={{ flex: 1, overflow: 'auto' }}>
            {listQ.isLoading ? <TableSkeleton rows={8} /> : !tickets.length ? <EmptyState message="لا توجد تذاكر حالياً" /> : (
              <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 12.5 }}>
                <thead style={{ position: 'sticky', top: 0, background: 'var(--surface)', zIndex: 1 }}>
                  <tr style={{ borderBottom: '1px solid var(--line-2)' }}>
                    {['الموضوع', 'الحالة', 'SLA', 'الأولوية', 'العميل', 'الطلب', 'آخر تحديث', ''].map((h, i) => (
                      <th key={i} style={{ padding: '10px 14px', textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11, whiteSpace: 'nowrap' }}>{h}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {tickets.map((t) => (
                    (() => {
                      const age = hoursAgo(t.createdAt)
                      return (
                    <tr key={t.id} style={{ borderBottom: '1px solid var(--line-2)' }}>
                      <td style={{ padding: '10px 14px', maxWidth: 260 }}>
                        <div style={{ fontWeight: 700 }}>{t.subject}</div>
                        <div style={{ fontSize: 11, color: 'var(--ink-3)' }}>{t.category} · {t.source}</div>
                      </td>
                      <td style={{ padding: '10px 14px' }}><Badge variant={statusTone(t.status)}>{t.status}</Badge></td>
                      <td style={{ padding: '10px 14px' }}><Badge variant={slaTone(age)}>{age.toLocaleString('ar-IQ')} س</Badge></td>
                      <td style={{ padding: '10px 14px' }}><Badge variant={t.priority === 'Urgent' ? 'red' : t.priority === 'High' ? 'amber' : 'default'}>{t.priority}</Badge></td>
                      <td style={{ padding: '10px 14px' }}>
                        <div>{t.retailerName}</div>
                        <div style={{ fontSize: 11, color: 'var(--ink-3)' }}>{t.retailerPhone}</div>
                      </td>
                      <td style={{ padding: '10px 14px' }}>{t.orderNumber ? `#${t.orderNumber}` : '—'}</td>
                      <td style={{ padding: '10px 14px', whiteSpace: 'nowrap' }}>{formatArabicDate(t.updatedAt)}</td>
                      <td style={{ padding: '10px 14px', display: 'flex', gap: 6 }}>
                        {!t.assignedToAdminId && can('support.claim') && (
                          <Button size="sm" variant="default" onClick={async () => {
                            try { await claim.mutateAsync(t.id); toast.success('تم الاستلام') } catch { toast.error('فشل الاستلام') }
                          }}>استلام</Button>
                        )}
                        <Button size="sm" variant="primary" onClick={() => setSelected(t)}>فتح</Button>
                      </td>
                    </tr>
                      )
                    })()
                  ))}
                </tbody>
              </table>
            )}
          </CardBody>
        </Card>
      </div>

      <Modal
        open={!!selected}
        onClose={() => setSelected(null)}
        title={selected ? `تذكرة: ${selected.subject}` : ''}
        width={980}
      >
        {selected && (
          <div style={{ padding: 18, display: 'grid', gridTemplateColumns: '340px minmax(0,1fr)', gap: 14, minHeight: 560 }}>
            <Card>
              <CardBody style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
                <Info k="العميل" v={selectedTicket?.retailerName ?? selected.retailerName} />
                <Info k="الهاتف" v={selectedTicket?.retailerPhone ?? selected.retailerPhone} />
                <Info k="الطلب" v={(selectedTicket?.orderNumber ?? selected.orderNumber) ? `#${selectedTicket?.orderNumber ?? selected.orderNumber}` : '—'} />
                <Info k="الحالة" v={selectedTicket?.status ?? selected.status} />
                <Info k="الأولوية" v={selectedTicket?.priority ?? selected.priority} />
                <Info k="المسؤول" v={selectedTicket?.assignedToAdminName ?? selected.assignedToAdminName ?? 'غير مُسند'} />
                <Info k="آخر تحديث" v={formatArabicDate(selectedTicket?.updatedAt ?? selected.updatedAt)} />

                {!selectedTicket?.assignedToAdminId && can('support.claim') && (
                  <Button variant="default" onClick={async () => {
                    try {
                      await claim.mutateAsync(selected.id)
                      toast.success('تم استلام التذكرة')
                    } catch {
                      toast.error('فشل الاستلام')
                    }
                  }}>استلام التذكرة</Button>
                )}

                {can('support.status') && (
                  <div style={{ display: 'flex', flexDirection: 'column', gap: 8, marginTop: 8 }}>
                    <div style={{ fontSize: 12, color: 'var(--ink-3)', fontWeight: 700 }}>تحديث حالة القضية</div>
                    <select
                      value={nextStatus}
                      onChange={(e) => setNextStatus(e.target.value)}
                      style={{
                        height: 36,
                        border: '1px solid var(--line)',
                        borderRadius: 8,
                        padding: '0 10px',
                        background: 'var(--surface)',
                        color: 'var(--ink)',
                        fontFamily: 'inherit',
                      }}
                    >
                      <option value="">اختر الحالة التالية</option>
                      {actions.map(a => <option key={a.value} value={a.value}>{a.label}</option>)}
                    </select>
                    <Button
                      variant="primary"
                      disabled={!nextStatus || setStatus.isPending}
                      onClick={() => applyStatus(selected.id, nextStatus)}
                    >
                      حفظ الحالة
                    </Button>
                  </div>
                )}

                <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap', marginTop: 8 }}>
                  {actions.slice(0, 3).map(a => (
                    <Button
                      key={a.value}
                      size="sm"
                      variant="ghost"
                      disabled={setStatus.isPending}
                      onClick={() => applyStatus(selected.id, a.value)}
                    >
                      {a.label}
                    </Button>
                  ))}
                </div>
              </CardBody>
            </Card>

            <Card>
              <CardBody style={{ display: 'flex', flexDirection: 'column', height: '100%', gap: 12 }}>
                <div style={{
                  borderRadius: 10,
                  border: '1px solid var(--line-2)',
                  background: 'linear-gradient(170deg, color-mix(in srgb, var(--brand-soft) 55%, #fff), #fff)',
                  padding: '10px 12px',
                  fontSize: 12,
                  color: 'var(--ink-2)',
                }}>
                  {selectedTicket?.orderNumber ? `سياق الطلب #${selectedTicket.orderNumber}` : 'تذكرة عامة بدون رقم طلب'}
                </div>

                <div style={{
                  flex: 1,
                  minHeight: 320,
                  maxHeight: 420,
                  overflowY: 'auto',
                  display: 'flex',
                  flexDirection: 'column',
                  gap: 10,
                  padding: 8,
                  background: 'color-mix(in srgb, var(--surface-2) 42%, #fff)',
                  borderRadius: 12,
                  border: '1px solid var(--line-2)',
                }}>
                  {(detailQ.data?.messages ?? []).length === 0 && (
                    <div style={{ margin: 'auto', color: 'var(--ink-3)', fontSize: 12 }}>لا توجد رسائل بعد</div>
                  )}
                  {(detailQ.data?.messages ?? []).map(m => (
                    <div key={m.id} style={{
                      alignSelf: m.isFromSupportAgent ? 'flex-start' : 'flex-end',
                      maxWidth: '82%',
                      display: 'flex',
                      flexDirection: 'column',
                      gap: 3,
                    }}>
                      <div style={{
                        background: m.isInternalNote
                          ? 'color-mix(in srgb, var(--amber-soft) 70%, #fff)'
                          : m.isFromSupportAgent ? 'var(--surface)' : 'var(--brand-soft)',
                        border: m.isInternalNote
                          ? '1px solid color-mix(in srgb, var(--amber) 30%, var(--line))'
                          : m.isFromSupportAgent ? '1px solid var(--line)' : '1px solid color-mix(in srgb, var(--brand) 16%, var(--line))',
                        borderRadius: 12,
                        padding: '9px 11px',
                        boxShadow: 'var(--shadow-1)',
                        lineHeight: 1.5,
                      }}>
                        {m.isInternalNote && (
                          <div style={{ fontSize: 10.5, color: 'var(--amber)', fontWeight: 800, marginBottom: 4 }}>ملاحظة داخلية</div>
                        )}
                        {m.message}
                      </div>
                      <div style={{ fontSize: 10.5, color: 'var(--ink-3)', paddingInline: 4, display: 'flex', justifyContent: 'space-between', gap: 8 }}>
                        <span>{m.senderName}</span>
                        <span>{formatArabicDate(m.createdAt)}</span>
                      </div>
                    </div>
                  ))}
                </div>

                {can('support.reply') && (
                  <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
                    <label style={{ display: 'flex', alignItems: 'center', gap: 6, fontSize: 12, color: 'var(--ink-2)' }}>
                      <input
                        type="checkbox"
                        checked={internalNote}
                        onChange={(e) => setInternalNote(e.target.checked)}
                      />
                      إرسال كملاحظة داخلية (لا تظهر للعميل)
                    </label>
                    <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                      {macros.filter(m => m.isActive).map((m) => (
                        <Button key={m.id} size="sm" variant="ghost" onClick={() => setReply(m.body)}>
                          {m.title}
                        </Button>
                      ))}
                    </div>
                    <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
                      <input
                        value={reply}
                        onChange={(e) => setReply(e.target.value)}
                        placeholder="اكتب رد الدعم..."
                        style={{
                          flex: 1,
                          height: 40,
                          border: '1px solid var(--line)',
                          borderRadius: 10,
                          padding: '0 12px',
                          fontFamily: 'inherit',
                        }}
                      />
                      <Button variant="primary" disabled={!reply.trim() || sendReply.isPending} onClick={async () => {
                        if (!selected || !reply.trim()) return
                        try {
                          await sendReply.mutateAsync({ id: selected.id, message: reply.trim(), isInternalNote: internalNote })
                          setReply('')
                          setInternalNote(false)
                          toast.success('تم إرسال الرسالة')
                        } catch {
                          toast.error('فشل الإرسال')
                        }
                      }}>إرسال</Button>
                    </div>
                  </div>
                )}

                <div style={{ borderTop: '1px solid var(--line-2)', paddingTop: 10, marginTop: 4 }}>
                  <div style={{ fontSize: 12, fontWeight: 800, marginBottom: 8 }}>إدارة الردود الجاهزة</div>
                  <div style={{ display: 'grid', gridTemplateColumns: '1fr auto', gap: 6, marginBottom: 8 }}>
                    <input value={newMacroTitle} onChange={(e) => setNewMacroTitle(e.target.value)} placeholder="عنوان الرد" style={{ height: 34, border: '1px solid var(--line)', borderRadius: 8, padding: '0 10px', fontFamily: 'inherit' }} />
                    <Button size="sm" variant="default" onClick={async () => {
                      if (!newMacroTitle.trim() || !newMacroBody.trim()) return
                      try {
                        await createMacro.mutateAsync({ title: newMacroTitle.trim(), body: newMacroBody.trim(), category: 'General', isActive: true, sortOrder: 0 })
                        setNewMacroTitle('')
                        setNewMacroBody('')
                        toast.success('تمت إضافة الرد الجاهز')
                      } catch {
                        toast.error('فشل إضافة الرد')
                      }
                    }}>إضافة</Button>
                  </div>
                  <textarea value={newMacroBody} onChange={(e) => setNewMacroBody(e.target.value)} placeholder="نص الرد الجاهز" style={{ width: '100%', minHeight: 62, border: '1px solid var(--line)', borderRadius: 8, padding: 8, resize: 'vertical', fontFamily: 'inherit' }} />
                  <div style={{ marginTop: 8, display: 'flex', flexDirection: 'column', gap: 6, maxHeight: 150, overflowY: 'auto' }}>
                    {macros.map((m) => (
                      <div key={m.id} style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 8, border: '1px solid var(--line-2)', borderRadius: 8, padding: '6px 8px' }}>
                        <div style={{ minWidth: 0 }}>
                          <div style={{ fontSize: 12, fontWeight: 700 }}>{m.title}</div>
                          <div style={{ fontSize: 11, color: 'var(--ink-3)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{m.body}</div>
                        </div>
                        <Button size="sm" variant={m.isActive ? 'danger' : 'success'} onClick={async () => {
                          try {
                            await updateMacro.mutateAsync({ id: m.id, isActive: !m.isActive })
                          } catch {
                            toast.error('فشل تحديث الرد')
                          }
                        }}>{m.isActive ? 'تعطيل' : 'تفعيل'}</Button>
                      </div>
                    ))}
                  </div>
                </div>
              </CardBody>
            </Card>
          </div>
        )}
      </Modal>
    </>
  )
}

function MiniKpi({ label, value }: { label: string; value: string }) {
  return (
    <Card>
      <CardBody style={{ padding: '10px 12px' }}>
        <div style={{ fontSize: 11, color: 'var(--ink-3)' }}>{label}</div>
        <div style={{ fontSize: 18, fontWeight: 800 }}>{value}</div>
      </CardBody>
    </Card>
  )
}

function Info({ k, v }: { k: string; v: string }) {
  return <div style={{ background: 'var(--surface-2)', borderRadius: 8, padding: '8px 10px', fontSize: 12 }}><b>{k}: </b>{v}</div>
}

function LiveStat({ label, value }: { label: string; value: string }) {
  return (
    <div style={{ background: 'var(--surface)', border: '1px solid var(--line-2)', borderRadius: 8, padding: '8px 10px' }}>
      <div style={{ fontSize: 10.5, color: 'var(--ink-3)' }}>{label}</div>
      <div style={{ fontSize: 14, fontWeight: 800 }}>{value}</div>
    </div>
  )
}
