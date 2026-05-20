import { useState } from 'react'
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import toast from 'react-hot-toast'
import client from '../api/client'
import { EP } from '../api/endpoints'
import { AR } from '../constants/arabic'
import { formatArabicDateShort } from '../utils/dates'
import { Card, CardHeader, CardTitle, CardBody } from '../components/ui/Card'
import { Badge } from '../components/ui/Badge'
import { TableSkeleton } from '../components/ui/Skeleton'
import { EmptyState } from '../components/ui/EmptyState'
import { PromotionModal } from '../components/promotions/PromotionModal'
import type { ApiResponse, Promotion } from '../types'

function usePromotions() {
  return useQuery({
    queryKey: ['promotions'],
    queryFn: () => client.get<ApiResponse<Promotion[]>>(EP.PROMOTIONS).then((r) => r.data.data),
    staleTime: 30_000,
  })
}

function daysBetween(a: string, b: string) {
  return Math.ceil((new Date(b).getTime() - new Date(a).getTime()) / 86400000)
}

export function Promotions() {
  const { data, isLoading } = usePromotions()
  const qc = useQueryClient()
  const [modalOpen, setModalOpen] = useState(false)
  const { mutate: deactivate } = useMutation({
    mutationFn: (id: number) => client.patch(EP.PROMOTION(id), { isActive: false }).then((r) => r.data),
    onSuccess: () => { toast.success('تم إيقاف العرض'); qc.invalidateQueries({ queryKey: ['promotions'] }) },
  })

  const active = data?.filter((p) => p.isActive) ?? []
  const inactive = data?.filter((p) => !p.isActive) ?? []

  return (
    <div>
      <div style={{ display: 'flex', alignItems: 'flex-end', justifyContent: 'space-between', marginBottom: 22, gap: 20, flexWrap: 'wrap' }}>
        <div>
          <h1 style={{ fontSize: 24, fontWeight: 700, letterSpacing: '-.4px' }}>{AR.promotions}</h1>
          <p style={{ color: 'var(--ink-3)', fontSize: 13.5, marginTop: 4 }}>{AR.promotionsSubtitle}</p>
        </div>
        <button
          onClick={() => setModalOpen(true)}
          style={{ display: 'inline-flex', alignItems: 'center', gap: 7, height: 34, padding: '0 12px', borderRadius: 8, fontSize: 13, fontWeight: 500, color: '#fff', border: '1px solid var(--ink)', background: 'var(--ink)', cursor: 'pointer', fontFamily: 'inherit' }}
        >
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2"><path d="M12 5v14M5 12h14" /></svg>
          {AR.newPromotion}
        </button>
      </div>

      {/* Active promo cards */}
      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 18, marginBottom: 18 }}>
        {isLoading ? (
          [...Array(2)].map((_, i) => (
            <div key={i} style={{ background: 'var(--surface)', border: '1px solid var(--line)', borderRadius: 'var(--radius-lg)', padding: 18, minHeight: 180 }} />
          ))
        ) : active.length === 0 ? null : (
          active.map((p) => {
            const daysLeft = daysBetween(new Date().toISOString(), p.endsAt)
            return (
              <Card key={p.id}>
                <CardBody>
                  <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 12 }}>
                    <Badge variant="green" dot>نشط</Badge>
                    <span style={{ fontSize: 12, color: 'var(--ink-3)' }}>
                      {daysLeft > 0 ? AR.expiresIn(daysLeft) : 'ينتهي اليوم'}
                    </span>
                  </div>
                  <div style={{ fontSize: 18, fontWeight: 700, letterSpacing: '-.3px' }}>
                    {p.discountType === 'Percentage' ? `خصم ${p.discountValue}٪` : `خصم ${p.discountValue.toLocaleString('ar-IQ')} د.ع`}
                  </div>
                  <div style={{ fontSize: 13, color: 'var(--ink-3)', marginTop: 4 }}>
                    {p.productName}
                  </div>
                  <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 12, marginTop: 18 }}>
                    <div>
                      <div style={{ fontSize: 11.5, color: 'var(--ink-3)' }}>{AR.usedBy}</div>
                      <div className="num" style={{ fontWeight: 700, fontSize: 18 }}>{p.redeemedCount.toLocaleString('ar-IQ')} {AR.clients}</div>
                    </div>
                  </div>
                  <button
                    onClick={() => deactivate(p.id)}
                    style={{ marginTop: 16, width: '100%', display: 'inline-flex', alignItems: 'center', justifyContent: 'center', gap: 7, height: 32, borderRadius: 8, fontSize: 12, fontWeight: 500, color: 'var(--red)', border: '1px solid var(--line)', background: 'transparent', cursor: 'pointer', fontFamily: 'inherit' }}
                  >
                    {AR.deactivate}
                  </button>
                </CardBody>
              </Card>
            )
          })
        )}
        {/* Create new card */}
        <Card style={{ borderStyle: 'dashed', background: 'transparent' }}>
          <button
            onClick={() => setModalOpen(true)}
            style={{ width: '100%', minHeight: 180, color: 'var(--ink-3)', display: 'grid', placeItems: 'center', gap: 8, background: 'none', border: 'none', cursor: 'pointer', fontFamily: 'inherit', fontSize: 13 }}
          >
            <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.6"><path d="M12 5v14M5 12h14" /></svg>
            <span style={{ fontWeight: 600 }}>{AR.createNewPromo}</span>
          </button>
        </Card>
      </div>

      {/* History */}
      <Card>
        <CardHeader>
          <CardTitle>{AR.promoHistory}</CardTitle>
        </CardHeader>
        <CardBody tight>
          {isLoading ? (
            <TableSkeleton rows={4} />
          ) : inactive.length === 0 ? (
            <EmptyState message={AR.noPromotions} />
          ) : (
            <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 13 }}>
              <thead>
                <tr>
                  {[AR.promoName, AR.promoType, AR.promoPeriod, AR.promoUsage, AR.productStatus].map((h, i) => (
                    <th key={i} style={{ textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11.5, letterSpacing: '.4px', textTransform: 'uppercase', padding: '10px 16px', background: 'var(--surface-2)', borderBottom: '1px solid var(--line)', whiteSpace: 'nowrap' }}>
                      {h}
                    </th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {inactive.map((p) => (
                  <tr key={p.id}>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', fontWeight: 600 }}>{p.productName}</td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)', color: 'var(--ink-3)' }}>{p.discountType}</td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }} className="num">
                      {formatArabicDateShort(p.startsAt)} – {formatArabicDateShort(p.endsAt)}
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }} className="num">
                      {p.redeemedCount.toLocaleString('ar-IQ')} مرة
                    </td>
                    <td style={{ padding: '13px 16px', borderBottom: '1px solid var(--line-2)' }}>
                      <Badge>{AR.promoExpired}</Badge>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </CardBody>
      </Card>

      <PromotionModal open={modalOpen} onClose={() => setModalOpen(false)} />
    </div>
  )
}
