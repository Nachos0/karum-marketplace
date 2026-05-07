import { useQuery } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import { AR } from '../constants/arabic'
import { TopBar } from '../components/layout/TopBar'
import { Card, CardBody } from '../components/ui/Card'
import { Badge } from '../components/ui/Badge'
import { MoneyDisplay } from '../components/ui/MoneyDisplay'
import { TableSkeleton } from '../components/ui/Skeleton'
import { EmptyState } from '../components/ui/EmptyState'
import { formatArabicDate } from '../utils/dates'
import type { ApiResponse, AdminPromotion } from '../types'

function usePromotions() {
  return useQuery({
    queryKey: ['admin-promotions'],
    queryFn: () => client.get<ApiResponse<AdminPromotion[]>>(EP.PROMOTIONS).then(r => r.data.data),
    staleTime: 30_000,
  })
}

export default function Promotions() {
  const { data: promos, isLoading } = usePromotions()

  const active  = promos?.filter(p => p.isActive).length ?? 0
  const expired = promos?.filter(p => !p.isActive).length ?? 0
  const totalRedemptions = promos?.reduce((s, p) => s + p.redeemedCount, 0) ?? 0

  return (
    <>
      <TopBar title={AR.promotions} />

      <div style={{ padding: 24, display: 'flex', flexDirection: 'column', gap: 16, flex: 1, overflow: 'hidden' }}>

        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 14 }}>
          <MiniKpi label={AR.promoActive}        value={active.toLocaleString('ar-IQ')} accent="green" />
          <MiniKpi label={AR.promoExpired}       value={expired.toLocaleString('ar-IQ')} />
          <MiniKpi label={AR.totalRedemptions}   value={totalRedemptions.toLocaleString('ar-IQ')} accent="blue" />
        </div>

        <Card style={{ flex: 1, overflow: 'hidden', display: 'flex', flexDirection: 'column' }}>
          <CardBody tight style={{ flex: 1, overflow: 'auto' }}>
            {isLoading ? <TableSkeleton rows={8} /> : !promos?.length ? <EmptyState message={AR.noPromotions} /> : (
              <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 12.5 }}>
                <thead style={{ position: 'sticky', top: 0, background: 'var(--surface)', zIndex: 1 }}>
                  <tr style={{ borderBottom: '1px solid var(--line-2)' }}>
                    {['المنتج', AR.merchant, 'الخصم', 'يبدأ', 'ينتهي', AR.totalRedemptions, AR.status].map((h, i) => (
                      <th key={i} style={{ padding: '10px 14px', textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11, whiteSpace: 'nowrap' }}>{h}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {promos.map(p => (
                    <tr key={p.id} style={{ borderBottom: '1px solid var(--line-2)' }}>
                      <td style={{ padding: '10px 14px', fontWeight: 700 }}>{p.productName}</td>
                      <td style={{ padding: '10px 14px', color: 'var(--ink-2)' }}>{p.merchantName}</td>
                      <td style={{ padding: '10px 14px' }}>
                        {p.discountType === 'Percentage'
                          ? <span style={{ fontWeight: 700, color: 'var(--brand)' }}>{AR.discountPct(p.discountValue)}</span>
                          : <MoneyDisplay amount={p.discountValue} bold color="var(--brand)" />
                        }
                      </td>
                      <td style={{ padding: '10px 14px', color: 'var(--ink-2)', whiteSpace: 'nowrap' }}>{formatArabicDate(p.startsAt)}</td>
                      <td style={{ padding: '10px 14px', color: 'var(--ink-2)', whiteSpace: 'nowrap' }}>{formatArabicDate(p.endsAt)}</td>
                      <td style={{ padding: '10px 14px' }} className="num">{p.redeemedCount.toLocaleString('ar-IQ')}</td>
                      <td style={{ padding: '10px 14px' }}>
                        <Badge variant={p.isActive ? 'green' : 'default'}>{p.isActive ? AR.promoActive : AR.promoExpired}</Badge>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            )}
          </CardBody>
        </Card>
      </div>
    </>
  )
}

function MiniKpi({ label, value, accent }: { label: string; value: string; accent?: 'green' | 'amber' | 'blue' }) {
  const colorMap = { green: 'var(--green)', amber: 'var(--amber)', blue: 'var(--blue)' }
  const bgMap    = { green: 'var(--green-soft)', amber: 'var(--amber-soft)', blue: 'var(--blue-soft)' }
  const color = accent ? colorMap[accent] : 'var(--ink-2)'
  const bg    = accent ? bgMap[accent] : 'var(--surface)'
  return (
    <div style={{ background: bg, borderRadius: 'var(--radius-lg)', padding: '14px 18px', border: '1px solid var(--line)' }}>
      <div style={{ fontSize: 11.5, color, fontWeight: 600, marginBottom: 4 }}>{label}</div>
      <div style={{ fontSize: 22, fontWeight: 800, color, lineHeight: 1 }} className="num">{value}</div>
    </div>
  )
}
