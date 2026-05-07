import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import { AR } from '../constants/arabic'
import { can } from '../hooks/usePermissions'
import { TopBar } from '../components/layout/TopBar'
import { Card, CardBody } from '../components/ui/Card'
import { Badge } from '../components/ui/Badge'
import { Button } from '../components/ui/Button'
import { MoneyDisplay } from '../components/ui/MoneyDisplay'
import { TableSkeleton } from '../components/ui/Skeleton'
import { EmptyState } from '../components/ui/EmptyState'
import { formatArabicDate } from '../utils/dates'
import type { ApiResponse, ReferralReward } from '../types'
import toast from 'react-hot-toast'

function useReferrals() {
  return useQuery({
    queryKey: ['admin-referrals'],
    queryFn: () => client.get<ApiResponse<ReferralReward[]>>(EP.REFERRALS).then(r => r.data.data),
    staleTime: 30_000,
  })
}

function useCreditReward() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (id: number) => client.post(EP.REFERRAL_CREDIT(id), {}).then(r => r.data),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['admin-referrals'] }),
  })
}

const STATUS_VARIANT: Record<string, 'default' | 'green' | 'amber' | 'red'> = {
  Pending:  'amber',
  Credited: 'green',
  Expired:  'red',
}

const STATUS_LABEL: Record<string, string> = {
  Pending:  AR.rewardPending,
  Credited: AR.rewardCredited,
  Expired:  AR.rewardExpired,
}

export default function Referrals() {
  const { data: referrals, isLoading } = useReferrals()
  const creditMut = useCreditReward()

  const total = referrals?.length ?? 0
  const totalValue = referrals?.reduce((s, r) => s + r.rewardAmountIQD, 0) ?? 0
  const pending = referrals?.filter(r => r.status === 'Pending').length ?? 0

  async function handleCredit(id: number) {
    try {
      await creditMut.mutateAsync(id)
      toast.success('تم صرف المكافأة')
    } catch { toast.error(AR.errorGeneric) }
  }

  return (
    <>
      <TopBar title={AR.referrals} />

      <div style={{ padding: 24, display: 'flex', flexDirection: 'column', gap: 16, flex: 1, overflow: 'hidden' }}>

        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 14 }}>
          <MiniKpi label={AR.referralsThisMonth} value={total.toLocaleString('ar-IQ')} />
          <MiniKpi label={AR.rewardsValue} value={<MoneyDisplay amount={totalValue} bold />} accent="green" />
          <MiniKpi label="معلّقة" value={pending.toLocaleString('ar-IQ')} accent="amber" />
        </div>

        <Card style={{ flex: 1, overflow: 'hidden', display: 'flex', flexDirection: 'column' }}>
          <CardBody tight style={{ flex: 1, overflow: 'auto' }}>
            {isLoading ? <TableSkeleton rows={8} /> : !referrals?.length ? <EmptyState message={AR.noReferrals} /> : (
              <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 12.5 }}>
                <thead style={{ position: 'sticky', top: 0, background: 'var(--surface)', zIndex: 1 }}>
                  <tr style={{ borderBottom: '1px solid var(--line-2)' }}>
                    {[AR.referrer, AR.referred, AR.reward, AR.completedOrders, AR.date, AR.status, ''].map((h, i) => (
                      <th key={i} style={{ padding: '10px 14px', textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11, whiteSpace: 'nowrap' }}>{h}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {referrals.map(r => (
                    <tr key={r.id} style={{ borderBottom: '1px solid var(--line-2)' }}>
                      <td style={{ padding: '10px 14px' }}>
                        <div style={{ fontWeight: 600 }}>{r.referrerName}</div>
                        <div style={{ fontSize: 11.5, color: 'var(--ink-3)' }} className="num">{r.referrerPhone}</div>
                      </td>
                      <td style={{ padding: '10px 14px', color: 'var(--ink-2)' }}>{r.referredName}</td>
                      <td style={{ padding: '10px 14px' }}><MoneyDisplay amount={r.rewardAmountIQD} bold color="var(--green)" /></td>
                      <td style={{ padding: '10px 14px' }} className="num">{r.triggerOrderCount.toLocaleString('ar-IQ')}</td>
                      <td style={{ padding: '10px 14px', color: 'var(--ink-2)', whiteSpace: 'nowrap' }}>{formatArabicDate(r.createdAt)}</td>
                      <td style={{ padding: '10px 14px' }}>
                        <Badge variant={STATUS_VARIANT[r.status] ?? 'default'}>{STATUS_LABEL[r.status] ?? r.status}</Badge>
                      </td>
                      <td style={{ padding: '10px 14px' }}>
                        {r.status === 'Pending' && can('referral.credit') && (
                          <Button size="sm" variant="success" onClick={() => handleCredit(r.id)} disabled={creditMut.isPending}>
                            {AR.creditReward}
                          </Button>
                        )}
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
