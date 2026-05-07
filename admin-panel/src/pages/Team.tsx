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
import { TableSkeleton } from '../components/ui/Skeleton'
import { EmptyState } from '../components/ui/EmptyState'
import { formatArabicDate } from '../utils/dates'
import type { ApiResponse, TeamMember } from '../types'
import toast from 'react-hot-toast'

const ROLES = ['SuperAdmin', 'مدير العمليات', 'دعم العملاء', 'المالية', 'كتالوج المنتجات']

function useTeam() {
  return useQuery({
    queryKey: ['admin-team'],
    queryFn: () => client.get<ApiResponse<TeamMember[]>>(EP.TEAM).then(r => r.data.data),
    staleTime: 60_000,
  })
}

function useInviteTeam() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (data: { fullName: string; phoneNumber: string; email?: string; displayRole?: string }) =>
      client.post(EP.TEAM_INVITE, data).then(r => r.data),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['admin-team'] }),
  })
}

function useUpdateRole() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, displayRole }: { id: string; displayRole: string }) =>
      client.patch(EP.TEAM_ROLE(id), { displayRole }).then(r => r.data),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['admin-team'] }),
  })
}

function RolePopover({ memberId, currentRole }: { memberId: string; currentRole: string }) {
  const [open, setOpen] = useState(false)
  const updateRole = useUpdateRole()

  async function pick(role: string) {
    if (role === currentRole) { setOpen(false); return }
    try {
      await updateRole.mutateAsync({ id: memberId, displayRole: role })
      toast.success('تم تغيير الدور')
    } catch {
      toast.error(AR.errorGeneric)
    }
    setOpen(false)
  }

  return (
    <div style={{ position: 'relative', display: 'inline-block' }}>
      <button
        type="button"
        onClick={() => setOpen(o => !o)}
        disabled={updateRole.isPending}
        style={{
          display: 'inline-flex', alignItems: 'center', gap: 4,
          padding: '3px 10px', borderRadius: 6, border: '1.5px solid var(--brand)',
          background: 'var(--brand-soft)', color: 'var(--brand)',
          fontSize: 12, fontWeight: 700, fontFamily: 'inherit',
          cursor: 'pointer', whiteSpace: 'nowrap',
        }}
      >
        {updateRole.isPending ? '…' : currentRole}
        <span style={{ fontSize: 10, opacity: 0.7 }}>▾</span>
      </button>
      {open && (
        <>
          <div
            onClick={() => setOpen(false)}
            style={{ position: 'fixed', inset: 0, zIndex: 10 }}
          />
          <div style={{
            position: 'absolute', top: '100%', insetInlineStart: 0, marginTop: 4,
            background: 'var(--surface)', border: '1px solid var(--line)',
            borderRadius: 10, boxShadow: '0 8px 24px rgba(0,0,0,.12)',
            zIndex: 11, minWidth: 160, overflow: 'hidden',
          }}>
            {ROLES.map(r => (
              <button
                key={r}
                type="button"
                onClick={() => pick(r)}
                style={{
                  width: '100%', display: 'block', padding: '9px 14px',
                  textAlign: 'start', border: 'none', background: r === currentRole ? 'var(--brand-soft)' : 'transparent',
                  color: r === currentRole ? 'var(--brand)' : 'var(--ink)',
                  fontSize: 12.5, fontWeight: r === currentRole ? 700 : 400,
                  fontFamily: 'inherit', cursor: 'pointer',
                }}
                onMouseEnter={e => { if (r !== currentRole) (e.currentTarget as HTMLButtonElement).style.background = 'var(--surface-2)' }}
                onMouseLeave={e => { if (r !== currentRole) (e.currentTarget as HTMLButtonElement).style.background = 'transparent' }}
              >
                {r}
              </button>
            ))}
          </div>
        </>
      )}
    </div>
  )
}

export default function Team() {
  const { data: members, isLoading } = useTeam()
  const inviteMut = useInviteTeam()

  const [showInvite, setShowInvite]   = useState(false)
  const [inviteName, setInviteName]   = useState('')
  const [invitePhone, setInvitePhone] = useState('')
  const [inviteEmail, setInviteEmail] = useState('')
  const [inviteRole, setInviteRole]   = useState('SuperAdmin')

  async function handleInvite() {
    if (!inviteName.trim() || !invitePhone.trim()) { toast.error('أدخل الاسم ورقم الهاتف'); return }
    try {
      await inviteMut.mutateAsync({ fullName: inviteName, phoneNumber: invitePhone, email: inviteEmail || undefined, displayRole: inviteRole })
      toast.success('تمت إضافة العضو')
      setShowInvite(false)
      setInviteName(''); setInvitePhone(''); setInviteEmail(''); setInviteRole('SuperAdmin')
    } catch (e: any) {
      toast.error(e?.response?.data?.message ?? AR.errorGeneric)
    }
  }

  return (
    <>
      <TopBar title={AR.team} actions={
        can('team.invite') ? <Button variant="primary" onClick={() => setShowInvite(true)}>{AR.inviteMember}</Button> : undefined
      } />

      <div style={{ padding: 24, display: 'flex', flexDirection: 'column', gap: 16, flex: 1, overflow: 'hidden' }}>
        <Card style={{ flex: 1, overflow: 'hidden', display: 'flex', flexDirection: 'column' }}>
          <CardBody tight style={{ flex: 1, overflow: 'auto' }}>
            {isLoading ? <TableSkeleton rows={5} /> : !members?.length ? <EmptyState message={AR.noTeam} /> : (
              <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 12.5 }}>
                <thead style={{ position: 'sticky', top: 0, background: 'var(--surface)', zIndex: 1 }}>
                  <tr style={{ borderBottom: '1px solid var(--line-2)' }}>
                    {['العضو', AR.role, AR.phone, AR.joinDate, AR.status].map((h, i) => (
                      <th key={i} style={{ padding: '10px 14px', textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11, whiteSpace: 'nowrap' }}>{h}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {members.map(m => (
                    <tr key={m.id} style={{ borderBottom: '1px solid var(--line-2)' }}>
                      <td style={{ padding: '10px 14px' }}>
                        <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                          <div style={{ width: 32, height: 32, borderRadius: 8, background: 'var(--brand-soft)', color: 'var(--brand)', display: 'grid', placeItems: 'center', fontWeight: 700, fontSize: 13, flexShrink: 0 }}>
                            {m.fullName.substring(0, 1)}
                          </div>
                          <div>
                            <div style={{ fontWeight: 700 }}>{m.fullName}</div>
                            <div style={{ fontSize: 11.5, color: 'var(--ink-3)' }}>{m.email}</div>
                          </div>
                        </div>
                      </td>
                      <td style={{ padding: '10px 14px' }}>
                        {can('team.changeRole')
                          ? <RolePopover memberId={m.id} currentRole={m.role} />
                          : <Badge variant="blue">{m.role}</Badge>}
                      </td>
                      <td style={{ padding: '10px 14px', color: 'var(--ink-2)' }} className="num">{m.phoneNumber}</td>
                      <td style={{ padding: '10px 14px', color: 'var(--ink-2)', whiteSpace: 'nowrap' }}>{formatArabicDate(m.createdAt)}</td>
                      <td style={{ padding: '10px 14px' }}>
                        <Badge variant={m.isActive ? 'green' : 'default'}>{m.isActive ? AR.active : AR.inactive}</Badge>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            )}
          </CardBody>
        </Card>
      </div>

      <Modal open={showInvite} onClose={() => setShowInvite(false)} title={AR.inviteMember} width={420}
        footer={<>
          <Button variant="ghost" onClick={() => setShowInvite(false)}>{AR.cancel}</Button>
          <Button variant="primary" onClick={handleInvite} disabled={inviteMut.isPending}>{inviteMut.isPending ? '…' : AR.inviteMember}</Button>
        </>}
      >
        <div style={{ padding: 20, display: 'flex', flexDirection: 'column', gap: 14 }}>
          {[
            { label: 'الاسم الكامل',     value: inviteName,  set: setInviteName,  ph: 'أحمد محمد',      dir: 'rtl' },
            { label: AR.phone,           value: invitePhone, set: setInvitePhone, ph: '07xxxxxxxxx',    dir: 'ltr' },
            { label: 'البريد (اختياري)', value: inviteEmail, set: setInviteEmail, ph: 'admin@karum.iq', dir: 'ltr' },
          ].map(f => (
            <div key={f.label}>
              <label style={{ fontSize: 12.5, fontWeight: 600, color: 'var(--ink-2)', display: 'block', marginBottom: 6 }}>{f.label}</label>
              <input value={f.value} onChange={e => f.set(e.target.value)} placeholder={f.ph} dir={f.dir as 'rtl' | 'ltr'}
                style={{ width: '100%', height: 36, border: '1px solid var(--line)', borderRadius: 8, padding: '0 12px', fontSize: 13, fontFamily: 'inherit', background: 'var(--bg)', color: 'var(--ink)', outline: 'none', boxSizing: 'border-box' }} />
            </div>
          ))}
          <div>
            <label style={{ fontSize: 12.5, fontWeight: 600, color: 'var(--ink-2)', display: 'block', marginBottom: 6 }}>{AR.role}</label>
            <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
              {ROLES.map(r => (
                <button key={r} type="button" onClick={() => setInviteRole(r)}
                  style={{ height: 32, padding: '0 12px', borderRadius: 7, border: 'none', cursor: 'pointer', fontFamily: 'inherit', fontSize: 12.5, fontWeight: 600,
                    background: inviteRole === r ? 'var(--ink)' : 'var(--surface-2)',
                    color: inviteRole === r ? '#fff' : 'var(--ink-2)',
                  }}>
                  {r}
                </button>
              ))}
            </div>
          </div>
        </div>
      </Modal>
    </>
  )
}
