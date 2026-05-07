import { useState } from 'react'
import { BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer } from 'recharts'
import { useFinances } from '../hooks/useFinances'
import { AR } from '../constants/arabic'
import { TopBar } from '../components/layout/TopBar'
import { Card, CardHeader, CardTitle, CardBody } from '../components/ui/Card'
import { MoneyDisplay } from '../components/ui/MoneyDisplay'
import { TableSkeleton } from '../components/ui/Skeleton'
import { EmptyState } from '../components/ui/EmptyState'
import { formatIQD, formatIQDCompact } from '../utils/money'

export default function Finances() {
  const now = new Date()
  const [month, setMonth] = useState(now.getMonth() + 1)
  const [year, setYear]   = useState(now.getFullYear())

  const { data, isLoading } = useFinances(month, year)

  const months = Array.from({ length: 12 }, (_, i) => ({
    value: i + 1,
    label: new Date(2024, i, 1).toLocaleString('ar-IQ', { month: 'long' }),
  }))

  return (
    <>
      <TopBar
        title={AR.payments}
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

      <div style={{ padding: 24, display: 'flex', flexDirection: 'column', gap: 20, flex: 1, overflow: 'auto' }}>
        {/* KPIs */}
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: 14 }}>
          {[
            { label: AR.gmv,                  value: data?.totalGMV ?? 0 },
            { label: AR.commissionRevenue,     value: data?.totalCommission ?? 0 },
            { label: AR.scheduledPayments,     value: data?.pendingCollections ?? 0 },
            { label: AR.netRevenue,            value: data?.netRevenue ?? 0 },
          ].map(k => (
            <div key={k.label} style={{ background: 'var(--surface)', border: '1px solid var(--line)', borderRadius: 'var(--radius-lg)', padding: '14px 18px', boxShadow: 'var(--shadow-1)' }}>
              <div style={{ fontSize: 11.5, color: 'var(--ink-3)', fontWeight: 500, marginBottom: 6 }}>{k.label}</div>
              <div style={{ fontSize: 20, fontWeight: 800 }}><MoneyDisplay amount={k.value} bold /></div>
            </div>
          ))}
        </div>

        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 20 }}>
          {/* Revenue by day */}
          <Card>
            <CardHeader><CardTitle>{AR.revenueByDay}</CardTitle></CardHeader>
            <CardBody>
              {isLoading ? <div style={{ height: 200 }} /> : !data?.revenueByDay?.length ? <EmptyState message={AR.noFinances} /> : (
                <ResponsiveContainer width="100%" height={200}>
                  <BarChart data={data.revenueByDay} margin={{ top: 4, right: 4, left: 0, bottom: 0 }}>
                    <CartesianGrid strokeDasharray="3 3" stroke="var(--line)" vertical={false} />
                    <XAxis dataKey="day" tick={{ fontSize: 10, fill: 'var(--ink-4)', fontFamily: 'Cairo' }} axisLine={false} tickLine={false} />
                    <YAxis tickFormatter={v => formatIQDCompact(v)} tick={{ fontSize: 10, fill: 'var(--ink-4)', fontFamily: 'Cairo' }} axisLine={false} tickLine={false} width={60} />
                    <Tooltip formatter={(v) => [formatIQD(Number(v)), AR.commissionRevenue]} contentStyle={{ fontFamily: 'Cairo', fontSize: 12, border: '1px solid var(--line)', borderRadius: 8 }} />
                    <Bar dataKey="revenueIQD" fill="var(--brand)" radius={[4, 4, 0, 0]} />
                  </BarChart>
                </ResponsiveContainer>
              )}
            </CardBody>
          </Card>

          {/* By merchant */}
          <Card>
            <CardHeader><CardTitle>{AR.byMerchant}</CardTitle></CardHeader>
            <CardBody tight>
              {isLoading ? <TableSkeleton rows={5} /> : !data?.byMerchant?.length ? <EmptyState message={AR.noFinances} /> : (
                <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 12.5 }}>
                  <thead>
                    <tr style={{ borderBottom: '1px solid var(--line-2)' }}>
                      {[AR.merchant, AR.gmv, AR.commission, AR.totalOrders].map((h, i) => (
                        <th key={i} style={{ padding: '8px 14px', textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11 }}>{h}</th>
                      ))}
                    </tr>
                  </thead>
                  <tbody>
                    {data.byMerchant.map(m => (
                      <tr key={m.merchantId} style={{ borderBottom: '1px solid var(--line-2)' }}>
                        <td style={{ padding: '8px 14px', fontWeight: 600 }}>{m.storeName}</td>
                        <td style={{ padding: '8px 14px' }}><MoneyDisplay amount={m.gmvIQD} /></td>
                        <td style={{ padding: '8px 14px' }}><MoneyDisplay amount={m.commissionIQD} color="var(--green)" /></td>
                        <td style={{ padding: '8px 14px' }} className="num">{m.orderCount.toLocaleString('ar-IQ')}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              )}
            </CardBody>
          </Card>
        </div>
      </div>
    </>
  )
}
