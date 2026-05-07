import { useState } from 'react'
import { AR } from '../constants/arabic'
import { TopBar } from '../components/layout/TopBar'
import { Card, CardBody } from '../components/ui/Card'
import { Button } from '../components/ui/Button'
import toast from 'react-hot-toast'

const REPORT_TYPES = [
  { key: 'gmv',        label: AR.gmvMonthly,      desc: 'إجمالي حجم التداول الشهري مقسّماً حسب التاجر واليوم.' },
  { key: 'commission', label: AR.commissionReport, desc: 'العمولات المحصّلة لكل تاجر خلال الفترة.' },
  { key: 'disputes',   label: AR.disputeReport,    desc: 'النزاعات المفتوحة والمحلولة مع متوسط وقت الحل.' },
  { key: 'growth',     label: AR.growthReport,     desc: 'نمو المستخدمين الجدد (تجار وبقّالين) شهرياً.' },
]

export default function Reports() {
  const now = new Date()
  const [month, setMonth] = useState(now.getMonth() + 1)
  const [year, setYear]   = useState(now.getFullYear())

  function handleExport(type: string, format: 'pdf' | 'excel') {
    toast.success(`جاري تحضير ${format === 'pdf' ? 'PDF' : 'Excel'}…`)
    // Placeholder — wire to backend export endpoint when available
    console.log('export', type, format, month, year)
  }

  const months = Array.from({ length: 12 }, (_, i) => ({
    value: i + 1,
    label: new Date(2024, i, 1).toLocaleString('ar-IQ', { month: 'long' }),
  }))

  return (
    <>
      <TopBar
        title={AR.reports}
        actions={
          <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
            <select value={month} onChange={e => setMonth(Number(e.target.value))}
              style={{ height: 32, border: '1px solid var(--line)', borderRadius: 7, padding: '0 8px', fontSize: 12.5, fontFamily: 'inherit', background: 'var(--bg)', color: 'var(--ink)', outline: 'none' }}>
              {months.map(m => <option key={m.value} value={m.value}>{m.label}</option>)}
            </select>
            <select value={year} onChange={e => setYear(Number(e.target.value))}
              style={{ height: 32, border: '1px solid var(--line)', borderRadius: 7, padding: '0 8px', fontSize: 12.5, fontFamily: 'var(--font-mono)', background: 'var(--bg)', color: 'var(--ink)', outline: 'none' }}>
              {[now.getFullYear(), now.getFullYear() - 1, now.getFullYear() - 2].map(y => <option key={y} value={y}>{y}</option>)}
            </select>
          </div>
        }
      />

      <div style={{ padding: 24, display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 16, alignContent: 'start' }}>
        {REPORT_TYPES.map(r => (
          <Card key={r.key}>
            <CardBody>
              <div style={{ fontWeight: 700, fontSize: 14, marginBottom: 6 }}>{r.label}</div>
              <div style={{ fontSize: 12.5, color: 'var(--ink-3)', marginBottom: 16, lineHeight: 1.6 }}>{r.desc}</div>
              <div style={{ display: 'flex', gap: 8 }}>
                <Button size="sm" variant="default" onClick={() => handleExport(r.key, 'pdf')}>
                  <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M14 2H6a2 2 0 00-2 2v16a2 2 0 002 2h12a2 2 0 002-2V8z"/><polyline points="14 2 14 8 20 8"/></svg>
                  {AR.exportPdf}
                </Button>
                <Button size="sm" variant="default" onClick={() => handleExport(r.key, 'excel')}>
                  <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><rect x="3" y="3" width="18" height="18" rx="2"/><path d="M3 9h18M3 15h18M9 3v18"/></svg>
                  {AR.exportExcel}
                </Button>
              </div>
            </CardBody>
          </Card>
        ))}
      </div>
    </>
  )
}
