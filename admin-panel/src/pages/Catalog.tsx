import { useState } from 'react'
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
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
import { formatArabicDate } from '../utils/dates'
import type { ApiResponse, AdminProduct } from '../types'
import toast from 'react-hot-toast'

const TABS = [
  { key: 'pending',  label: AR.pendingTab },
  { key: 'active',   label: AR.activeMerchantsTab },
  { key: 'inactive', label: AR.inactiveTab },
]

function useProducts(status: string) {
  return useQuery({
    queryKey: ['admin-products', status],
    queryFn: () => client.get<ApiResponse<AdminProduct[]>>(`${EP.PRODUCTS}?status=${status}`).then(r => r.data.data),
    staleTime: 20_000,
  })
}

function useApproveProduct() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, approved, reason }: { id: string; approved: boolean; reason?: string }) =>
      client.patch(EP.PRODUCT_APPROVE(id), { approved, reason }).then(r => r.data),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-products'] })
      qc.invalidateQueries({ queryKey: ['admin-counts'] })
    },
  })
}

export default function Catalog() {
  const [tab, setTab]           = useState('pending')
  const [selected, setSelected] = useState<AdminProduct | null>(null)
  const [rejectReason, setRejectReason] = useState('')

  const { data: products, isLoading } = useProducts(tab)
  const approveMut = useApproveProduct()

  async function handleApprove(approved: boolean) {
    if (!selected) return
    if (!approved && !rejectReason.trim()) { toast.error('أدخل سبب الرفض'); return }
    try {
      await approveMut.mutateAsync({ id: selected.id, approved, reason: rejectReason || undefined })
      toast.success(approved ? 'تم قبول المنتج' : 'تم رفض المنتج')
      setSelected(null)
      setRejectReason('')
    } catch { toast.error(AR.errorGeneric) }
  }

  return (
    <>
      <TopBar title={AR.catalog} />

      <div style={{ padding: 24, display: 'flex', flexDirection: 'column', gap: 16, flex: 1, overflow: 'hidden' }}>

        <div style={{ display: 'flex', gap: 4 }}>
          {TABS.map(t => (
            <button key={t.key} onClick={() => setTab(t.key)}
              style={{ height: 34, padding: '0 14px', borderRadius: 8, fontSize: 12.5, fontWeight: 600, cursor: 'pointer', fontFamily: 'inherit',
                background: tab === t.key ? 'var(--ink)' : 'var(--surface)', color: tab === t.key ? '#fff' : 'var(--ink-2)',
                border: tab === t.key ? '1px solid var(--ink)' : '1px solid var(--line)' }}>
              {t.label}
            </button>
          ))}
        </div>

        <Card style={{ flex: 1, overflow: 'hidden', display: 'flex', flexDirection: 'column' }}>
          <CardBody tight style={{ flex: 1, overflow: 'auto' }}>
            {isLoading ? <TableSkeleton rows={8} /> : !products?.length ? <EmptyState message={AR.noProducts} /> : (
              <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 12.5 }}>
                <thead style={{ position: 'sticky', top: 0, background: 'var(--surface)', zIndex: 1 }}>
                  <tr style={{ borderBottom: '1px solid var(--line-2)' }}>
                    {['المنتج', AR.merchant, 'الفئة', AR.amount, AR.date, AR.status, ''].map((h, i) => (
                      <th key={i} style={{ padding: '10px 14px', textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11, whiteSpace: 'nowrap' }}>{h}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {products.map(p => (
                    <tr key={p.id} onClick={() => { setSelected(p); setRejectReason('') }} style={{ borderBottom: '1px solid var(--line-2)', cursor: 'pointer' }}>
                      <td style={{ padding: '10px 14px' }}>
                        <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                          {p.imageUrl && <img src={p.imageUrl} alt="" style={{ width: 36, height: 36, borderRadius: 6, objectFit: 'cover', border: '1px solid var(--line)' }} />}
                          <div>
                            <div style={{ fontWeight: 700 }}>{p.nameAr}</div>
                            <div style={{ fontSize: 11.5, color: 'var(--ink-3)' }}>{p.nameEn}</div>
                          </div>
                        </div>
                      </td>
                      <td style={{ padding: '10px 14px', color: 'var(--ink-2)' }}>{p.merchantName}</td>
                      <td style={{ padding: '10px 14px', color: 'var(--ink-2)' }}>{p.category}</td>
                      <td style={{ padding: '10px 14px' }}><MoneyDisplay amount={p.basePriceIQD} /></td>
                      <td style={{ padding: '10px 14px', color: 'var(--ink-2)', whiteSpace: 'nowrap' }}>{formatArabicDate(p.createdAt)}</td>
                      <td style={{ padding: '10px 14px' }}>
                        <Badge variant={p.isActive ? 'green' : 'default'}>{p.isActive ? AR.active : AR.inactive}</Badge>
                      </td>
                      <td style={{ padding: '10px 14px' }} onClick={e => e.stopPropagation()}>
                        {tab === 'pending' && can('catalog.approve') && (
                          <div style={{ display: 'flex', gap: 6 }}>
                            <Button size="sm" variant="success" onClick={() => { setSelected(p); handleApproveDirectly(p.id, true) }}>{AR.approve}</Button>
                            <Button size="sm" variant="danger" onClick={() => { setSelected(p); setRejectReason('') }}>{AR.reject}</Button>
                          </div>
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

      <Modal open={!!selected && tab === 'pending' && !selected.isActive} onClose={() => setSelected(null)} title={`رفض: ${selected?.nameAr ?? ''}`} width={400}
        footer={<>
          <Button variant="ghost" onClick={() => setSelected(null)}>{AR.cancel}</Button>
          <Button variant="danger" onClick={() => handleApprove(false)} disabled={approveMut.isPending}>{approveMut.isPending ? '…' : AR.reject}</Button>
        </>}
      >
        <div style={{ padding: 20 }}>
          <label style={{ fontSize: 12.5, fontWeight: 600, color: 'var(--ink-2)', display: 'block', marginBottom: 6 }}>سبب الرفض</label>
          <textarea value={rejectReason} onChange={e => setRejectReason(e.target.value)} rows={3}
            style={{ width: '100%', border: '1px solid var(--line)', borderRadius: 8, padding: '8px 12px', fontSize: 13, fontFamily: 'inherit', background: 'var(--bg)', color: 'var(--ink)', outline: 'none', resize: 'vertical', boxSizing: 'border-box' }} />
        </div>
      </Modal>
    </>
  )

  function handleApproveDirectly(id: string, approved: boolean) {
    approveMut.mutate({ id, approved }, {
      onSuccess: () => toast.success('تم قبول المنتج'),
      onError: () => toast.error(AR.errorGeneric),
    })
  }
}
