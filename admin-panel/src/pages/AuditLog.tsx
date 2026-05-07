import { useQuery } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import { AR } from '../constants/arabic'
import { TopBar } from '../components/layout/TopBar'
import { Card, CardBody } from '../components/ui/Card'
import { Badge } from '../components/ui/Badge'
import { TableSkeleton } from '../components/ui/Skeleton'
import { EmptyState } from '../components/ui/EmptyState'
import { formatArabicDate } from '../utils/dates'
import type { ApiResponse, AuditLogEntry } from '../types'

function useAuditLog() {
  return useQuery({
    queryKey: ['admin-audit-log'],
    queryFn: () => client.get<ApiResponse<AuditLogEntry[]>>(EP.AUDIT_LOG).then(r => r.data.data),
    staleTime: 30_000,
  })
}

const METHOD_VARIANT: Record<string, 'default' | 'green' | 'red' | 'amber' | 'blue'> = {
  GET:    'default',
  POST:   'green',
  PATCH:  'amber',
  PUT:    'amber',
  DELETE: 'red',
}

export default function AuditLog() {
  const { data: logs, isLoading } = useAuditLog()

  return (
    <>
      <TopBar title={AR.auditLog} />

      <div style={{ padding: 24, display: 'flex', flexDirection: 'column', gap: 16, flex: 1, overflow: 'hidden' }}>
        <Card style={{ flex: 1, overflow: 'hidden', display: 'flex', flexDirection: 'column' }}>
          <CardBody tight style={{ flex: 1, overflow: 'auto' }}>
            {isLoading ? <TableSkeleton rows={12} /> : !logs?.length ? <EmptyState message={AR.noLogs} /> : (
              <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 12.5 }}>
                <thead style={{ position: 'sticky', top: 0, background: 'var(--surface)', zIndex: 1 }}>
                  <tr style={{ borderBottom: '1px solid var(--line-2)' }}>
                    {[AR.time, 'الطريقة', AR.action, 'المدة (ms)', 'الخطأ'].map((h, i) => (
                      <th key={i} style={{ padding: '10px 14px', textAlign: 'start', fontWeight: 600, color: 'var(--ink-3)', fontSize: 11, whiteSpace: 'nowrap' }}>{h}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {logs.map(log => (
                    <tr key={log.id} style={{ borderBottom: '1px solid var(--line-2)', background: log.exceptionMessage ? 'var(--red-soft)' : 'transparent' }}>
                      <td style={{ padding: '8px 14px', color: 'var(--ink-3)', whiteSpace: 'nowrap', fontSize: 11.5 }}>
                        {formatArabicDate(log.timestamp)}
                      </td>
                      <td style={{ padding: '8px 14px' }}>
                        <Badge variant={METHOD_VARIANT[log.method] ?? 'default'}>{log.method}</Badge>
                      </td>
                      <td style={{ padding: '8px 14px', fontFamily: 'var(--font-mono)', fontSize: 12, color: 'var(--ink-2)', maxWidth: 400, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                        {log.endpoint}
                      </td>
                      <td style={{ padding: '8px 14px' }} className="num">
                        <span style={{ color: log.durationMs > 1000 ? 'var(--red)' : log.durationMs > 500 ? 'var(--amber)' : 'var(--green)', fontWeight: 600 }}>
                          {log.durationMs.toLocaleString('ar-IQ')}
                        </span>
                      </td>
                      <td style={{ padding: '8px 14px', fontSize: 12, color: 'var(--red)', maxWidth: 300, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                        {log.exceptionMessage ?? '—'}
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
