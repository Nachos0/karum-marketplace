import { useState } from 'react'
import { useFinances } from '../hooks/useFinances'
import { AR } from '../constants/arabic'
import { formatIQD } from '../utils/money'
import { KpiCard, KpiStrip } from '../components/ui/KpiCard'
import { KpiStripSkeleton, Skeleton } from '../components/ui/Skeleton'
import { Card, CardHeader, CardTitle, CardBody } from '../components/ui/Card'
import { Badge } from '../components/ui/Badge'
import { MoneyDisplay } from '../components/ui/MoneyDisplay'
import { EmptyState } from '../components/ui/EmptyState'

export function Finances() {
  const now = new Date()
  const [month, setMonth] = useState(now.getMonth() + 1)
  const [year, setYear] = useState(now.getFullYear())
  const { data, isLoading } = useFinances(month, year)

  const months = [
    'يناير','فبراير','مارس','أبريل','مايو','يونيو',
    'يوليو','أغسطس','سبتمبر','أكتوبر','نوفمبر','ديسمبر',
  ]

  return (
    <div>
      <div style={{ display: 'flex', alignItems: 'flex-end', justifyContent: 'space-between', marginBottom: 22, gap: 20, flexWrap: 'wrap' }}>
        <div>
          <h1 style={{ fontSize: 24, fontWeight: 700, letterSpacing: '-.4px' }}>{AR.payments}</h1>
          <p style={{ color: 'var(--ink-3)', fontSize: 13.5, marginTop: 4 }}>{AR.paymentsSubtitle}</p>
        </div>
        <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
          <select
            value={month}
            onChange={(e) => setMonth(Number(e.target.value))}
            style={{ height: 34, border: '1px solid var(--line)', background: 'var(--surface)', borderRadius: 8, padding: '0 10px', fontSize: 13, fontFamily: 'inherit', outline: 'none', cursor: 'pointer' }}
          >
            {months.map((m, i) => <option key={i} value={i + 1}>{m}</option>)}
          </select>
          <select
            value={year}
            onChange={(e) => setYear(Number(e.target.value))}
            style={{ height: 34, border: '1px solid var(--line)', background: 'var(--surface)', borderRadius: 8, padding: '0 10px', fontSize: 13, fontFamily: 'inherit', outline: 'none', cursor: 'pointer' }}
          >
            {[2024, 2025, 2026].map((y) => <option key={y} value={y}>{y}</option>)}
          </select>
          <button style={{ display: 'inline-flex', alignItems: 'center', gap: 7, height: 34, padding: '0 12px', borderRadius: 8, fontSize: 13, fontWeight: 500, color: 'var(--ink-2)', border: '1px solid var(--line)', background: 'var(--surface)', cursor: 'pointer', fontFamily: 'inherit' }}>
            {AR.exportStatement}
          </button>
        </div>
      </div>

      {isLoading ? (
        <KpiStripSkeleton />
      ) : data ? (
        <KpiStrip>
          <KpiCard label={AR.totalSales} value={formatIQD(data.totalRevenueIQD)} />
          <KpiCard label="صافي الربح" value={formatIQD(data.netProfitIQD)} />
          <KpiCard label={AR.platformCommission} value={formatIQD(data.platformCommissionIQD)} />
          <KpiCard label={AR.outstandingCredit} value={formatIQD(data.pendingCreditCollections)} />
        </KpiStrip>
      ) : null}

      <div style={{ display: 'grid', gridTemplateColumns: '2fr 1fr', gap: 18 }}>
        <Card>
          <CardHeader>
            <CardTitle>{AR.recentTransactions}</CardTitle>
          </CardHeader>
          <CardBody tight>
            {isLoading ? (
              <Skeleton height={300} borderRadius={0} />
            ) : data ? (
              <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 13 }}>
                <thead>
                  <tr>
                    {[AR.date, 'الوصف', 'الطلب', AR.status, AR.total].map((h, i) => (
                      <th key={i} style={{ textAlign: i === 4 ? 'end' : 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11.5, letterSpacing: '.4px', textTransform: 'uppercase', padding: '10px 16px', background: 'var(--surface-2)', borderBottom: '1px solid var(--line)', whiteSpace: 'nowrap' }}>
                        {h}
                      </th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {data.revenueByDay.map((d, i) => (
                    <tr key={i}>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }} className="num">
                        {d.day.toLocaleString('ar-IQ')} {months[data.month - 1]}
                      </td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }}>إيرادات اليوم</td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', color: 'var(--ink-3)' }}>—</td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }}>
                        <Badge variant="green" dot>مكتمل</Badge>
                      </td>
                      <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', textAlign: 'end', fontWeight: 600 }} className="num">
                        <MoneyDisplay amount={d.revenueIQD} color="var(--green)" bold />
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            ) : (
              <EmptyState message="لا توجد معاملات لهذا الشهر" />
            )}
          </CardBody>
        </Card>

        <Card>
          <CardHeader>
            <CardTitle>{AR.bankAccount}</CardTitle>
          </CardHeader>
          <CardBody>
            <div style={{ fontSize: 12, color: 'var(--ink-3)' }}>{AR.bank}</div>
            <div style={{ fontWeight: 600, marginTop: 2 }}>بنك العراق الوطني</div>
            <div style={{ fontSize: 12, color: 'var(--ink-3)', marginTop: 14 }}>{AR.accountNumber}</div>
            <div className="num" style={{ fontWeight: 600, marginTop: 2 }}>•••• •••• ٤٢١٨</div>
            <hr style={{ border: 0, borderTop: '1px solid var(--line-2)', margin: '18px 0' }} />
            <div style={{ fontSize: 12, color: 'var(--ink-3)' }}>{AR.nextTransfer}</div>
            <div className="num" style={{ fontWeight: 700, fontSize: 22, marginTop: 4 }}>
              {data ? formatIQD(data.netProfitIQD) : '—'}
            </div>
            <div style={{ fontSize: 12, color: 'var(--ink-3)', marginTop: 2 }}>الإثنين القادم</div>
            <button style={{ marginTop: 16, width: '100%', display: 'inline-flex', alignItems: 'center', justifyContent: 'center', gap: 7, height: 34, padding: '0 12px', borderRadius: 8, fontSize: 13, fontWeight: 500, color: 'var(--ink-2)', border: '1px solid var(--line)', background: 'var(--surface)', cursor: 'pointer', fontFamily: 'inherit' }}>
              {AR.editBank}
            </button>
          </CardBody>
        </Card>
      </div>
    </div>
  )
}
