import { useState } from 'react'
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import { AR } from '../constants/arabic'
import { can } from '../hooks/usePermissions'
import { TopBar } from '../components/layout/TopBar'
import { Card, CardHeader, CardTitle, CardBody } from '../components/ui/Card'
import { Button } from '../components/ui/Button'
import { Modal } from '../components/ui/Modal'
import { TableSkeleton } from '../components/ui/Skeleton'
import { EmptyState } from '../components/ui/EmptyState'
import { formatArabicDate } from '../utils/dates'
import type { ApiResponse, ExchangeRateData } from '../types'
import toast from 'react-hot-toast'

function useExchangeRate() {
  return useQuery({
    queryKey: ['exchange-rate'],
    queryFn: () => client.get<ApiResponse<ExchangeRateData>>(EP.EXCHANGE_RATE).then(r => r.data.data),
    staleTime: 60_000,
  })
}

function useSetExchangeRate() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (usDtoIQD: number) => client.post(EP.EXCHANGE_RATE, { usDtoIQD }).then(r => r.data),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['exchange-rate'] }),
  })
}

export default function Exchange() {
  const [showModal, setShowModal] = useState(false)
  const [newRate, setNewRate]     = useState('')
  const { data, isLoading }       = useExchangeRate()
  const setRateMut                = useSetExchangeRate()

  async function handleSet() {
    const n = Number(newRate)
    if (!n || n <= 0) { toast.error('أدخل سعراً صحيحاً'); return }
    try {
      await setRateMut.mutateAsync(n)
      toast.success('تم تحديث سعر الصرف')
      setShowModal(false)
      setNewRate('')
    } catch { toast.error(AR.errorGeneric) }
  }

  return (
    <>
      <TopBar title={AR.exchange} actions={
        can('exchange.setRate')
          ? <Button variant="primary" onClick={() => { setShowModal(true); setNewRate(String(data?.current?.usDtoIQD ?? '')) }}>{AR.updateNow}</Button>
          : undefined
      } />

      <div style={{ padding: 24, display: 'flex', flexDirection: 'column', gap: 20, flex: 1, overflow: 'auto' }}>

        {/* Current rate */}
        <Card style={{ maxWidth: 360 }}>
          <CardBody>
            <div style={{ fontSize: 12, color: 'var(--ink-3)', fontWeight: 500, marginBottom: 6 }}>{AR.currentRate}</div>
            {isLoading ? (
              <div style={{ height: 40, background: 'var(--surface-2)', borderRadius: 8, animation: 'skeleton 1.4s ease infinite' }} />
            ) : data?.current ? (
              <>
                <div style={{ fontSize: 32, fontWeight: 800, letterSpacing: '-1px', lineHeight: 1 }} className="num">
                  {data.current.usDtoIQD.toLocaleString('ar-IQ')} <span style={{ fontSize: 16, fontWeight: 500, color: 'var(--ink-3)' }}>د.ع / دولار</span>
                </div>
                <div style={{ fontSize: 11.5, color: 'var(--ink-3)', marginTop: 8 }}>
                  {AR.lastUpdated}: {formatArabicDate(data.current.createdAt)} · {AR.setBy}: {data.current.setByAdminName}
                </div>
              </>
            ) : (
              <div style={{ fontSize: 14, color: 'var(--ink-3)' }}>لم يُعيَّن سعر بعد</div>
            )}
          </CardBody>
        </Card>

        {/* History */}
        <Card>
          <CardHeader><CardTitle>{AR.rateHistory}</CardTitle></CardHeader>
          <CardBody tight>
            {isLoading ? <TableSkeleton rows={5} /> : !data?.history?.length ? <EmptyState message={AR.noRateHistory} /> : (
              <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 13 }}>
                <thead>
                  <tr style={{ borderBottom: '1px solid var(--line-2)' }}>
                    {['#', 'السعر (د.ع/دولار)', AR.date].map((h, i) => (
                      <th key={i} style={{ padding: '10px 16px', textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11 }}>{h}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {data.history.map((h, i) => (
                    <tr key={h.id} style={{ borderBottom: '1px solid var(--line-2)' }}>
                      <td style={{ padding: '10px 16px', color: 'var(--ink-4)' }} className="num">{(i + 1).toLocaleString('ar-IQ')}</td>
                      <td style={{ padding: '10px 16px', fontWeight: 700 }} className="num">{h.usDtoIQD.toLocaleString('ar-IQ')}</td>
                      <td style={{ padding: '10px 16px', color: 'var(--ink-2)' }}>{formatArabicDate(h.createdAt)}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            )}
          </CardBody>
        </Card>
      </div>

      <Modal open={showModal} onClose={() => setShowModal(false)} title={AR.setNewRate} width={360}
        footer={<>
          <Button variant="ghost" onClick={() => setShowModal(false)}>{AR.cancel}</Button>
          <Button variant="primary" onClick={handleSet} disabled={setRateMut.isPending}>{setRateMut.isPending ? '…' : AR.updateRate}</Button>
        </>}
      >
        <div style={{ padding: 20 }}>
          <label style={{ fontSize: 12.5, fontWeight: 600, color: 'var(--ink-2)', display: 'block', marginBottom: 6 }}>
            سعر USD/IQD
          </label>
          <input type="number" value={newRate} onChange={e => setNewRate(e.target.value)} dir="ltr" placeholder="1480"
            style={{ width: '100%', height: 40, border: '1px solid var(--line)', borderRadius: 8, padding: '0 12px', fontSize: 18, fontFamily: 'var(--font-mono)', background: 'var(--bg)', color: 'var(--ink)', outline: 'none', boxSizing: 'border-box' }} />
        </div>
      </Modal>
    </>
  )
}
