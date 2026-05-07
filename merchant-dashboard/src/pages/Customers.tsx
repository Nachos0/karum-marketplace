import { useQuery } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import { AR } from '../constants/arabic'
import { formatIQD } from '../utils/money'
import { KpiCard, KpiStrip } from '../components/ui/KpiCard'
import { KpiStripSkeleton, TableSkeleton } from '../components/ui/Skeleton'
import { Card, CardBody } from '../components/ui/Card'
import { Badge } from '../components/ui/Badge'
import { MoneyDisplay } from '../components/ui/MoneyDisplay'
import { ReputationStars } from '../components/ui/ReputationStars'
import { WhatsAppButton } from '../components/ui/WhatsAppButton'
import { EmptyState } from '../components/ui/EmptyState'
import type { ApiResponse, Customer } from '../types'

function useCustomers() {
  return useQuery({
    queryKey: ['customers'],
    queryFn: () => client.get<ApiResponse<Customer[]>>(EP.CUSTOMERS).then((r) => r.data),
    staleTime: 60_000,
  })
}

function creditBadge(status: string) {
  switch (status) {
    case 'clear': return <Badge variant="green">{AR.creditClear}</Badge>
    case 'active': return <Badge variant="blue">{AR.creditActive}</Badge>
    case 'maxed': return <Badge variant="red">{AR.creditMaxed}</Badge>
    default: return <Badge>{AR.creditNone}</Badge>
  }
}

function initials(name: string) { return name?.trim().substring(0, 1) ?? '؟' }

export function Customers() {
  const { data, isLoading } = useCustomers()
  const customers: Customer[] = data?.data ?? []
  const total = data?.pagination?.total ?? customers.length
  const active = customers.filter((c) => {
    const days = (Date.now() - new Date(c.lastOrderDate).getTime()) / 86400000
    return days <= 30
  }).length
  const avgSpent = customers.length > 0 ? customers.reduce((s, c) => s + c.totalSpentIQD, 0) / customers.length : 0
  const totalCredit = customers.reduce((s, c) => s + c.usedCreditIQD, 0)

  return (
    <div>
      <div style={{ display: 'flex', alignItems: 'flex-end', justifyContent: 'space-between', marginBottom: 22, gap: 20, flexWrap: 'wrap' }}>
        <div>
          <h1 style={{ fontSize: 24, fontWeight: 700, letterSpacing: '-.4px' }}>{AR.customers}</h1>
          <p style={{ color: 'var(--ink-3)', fontSize: 13.5, marginTop: 4 }}>{AR.customersSubtitle}</p>
        </div>
        <div style={{ display: 'flex', gap: 8 }}>
          <button style={{ display: 'inline-flex', alignItems: 'center', gap: 7, height: 34, padding: '0 12px', borderRadius: 8, fontSize: 13, fontWeight: 500, color: 'var(--ink-2)', border: '1px solid var(--line)', background: 'var(--surface)', cursor: 'pointer', fontFamily: 'inherit' }}>
            {AR.exportCustomers}
          </button>
          <button style={{ display: 'inline-flex', alignItems: 'center', gap: 7, height: 34, padding: '0 12px', borderRadius: 8, fontSize: 13, fontWeight: 500, color: '#fff', border: '1px solid var(--ink)', background: 'var(--ink)', cursor: 'pointer', fontFamily: 'inherit' }}>
            {AR.inviteCustomer}
          </button>
        </div>
      </div>

      {isLoading ? (
        <KpiStripSkeleton />
      ) : (
        <KpiStrip>
          <KpiCard label={AR.totalCustomers} value={total.toLocaleString('ar-IQ')} />
          <KpiCard label={AR.activeThirtyDays} value={active.toLocaleString('ar-IQ')} />
          <KpiCard label={AR.avgCustomerValue} value={formatIQD(avgSpent)} />
          <KpiCard label={AR.outstandingCreditAll} value={formatIQD(totalCredit)} />
        </KpiStrip>
      )}

      <Card>
        <CardBody tight>
          {isLoading ? (
            <TableSkeleton rows={8} />
          ) : customers.length === 0 ? (
            <EmptyState message={AR.noCustomers} />
          ) : (
            <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 13 }}>
              <thead>
                <tr>
                  {[AR.customer, AR.location, AR.firstOrder, AR.ordersCount, AR.totalSpent, AR.creditBalance, AR.status, ''].map((h, i) => (
                    <th key={i} style={{ textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11.5, letterSpacing: '.4px', textTransform: 'uppercase', padding: '10px 16px', background: 'var(--surface-2)', borderBottom: '1px solid var(--line)', whiteSpace: 'nowrap' }}>
                      {h}
                    </th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {customers.map((c) => (
                  <tr key={c.retailerId}>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }}>
                      <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                        <div style={{ width: 32, height: 32, borderRadius: 8, background: 'var(--brand-soft)', color: 'var(--brand)', display: 'grid', placeItems: 'center', fontWeight: 700, fontSize: 13, flexShrink: 0 }}>
                          {initials(c.retailerName)}
                        </div>
                        <div>
                          <div style={{ fontWeight: 600, color: 'var(--ink)' }}>{c.retailerName}</div>
                          <ReputationStars score={c.reputationScore} />
                        </div>
                      </div>
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', color: 'var(--ink-3)' }}>
                      {c.neighborhoodZoneId ? `منطقة ${c.neighborhoodZoneId.toLocaleString('ar-IQ')}` : '—'}
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }} className="num">
                      —
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', fontWeight: 600 }} className="num">
                      {c.orderCount.toLocaleString('ar-IQ')}
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', fontWeight: 600 }} className="num">
                      <MoneyDisplay amount={c.totalSpentIQD} bold />
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }} className="num">
                      {c.usedCreditIQD > 0 ? (
                        <div>
                          <div style={{ fontWeight: 600 }}><MoneyDisplay amount={c.usedCreditIQD} /></div>
                          <div style={{ fontSize: 11.5, color: 'var(--ink-4)' }}>من {formatIQD(c.creditLimitIQD)}</div>
                        </div>
                      ) : '—'}
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }}>
                      {creditBadge(c.creditStatus)}
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', textAlign: 'end' }}>
                      {c.phoneNumber && <WhatsAppButton phone={c.phoneNumber} />}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </CardBody>
      </Card>
    </div>
  )
}
