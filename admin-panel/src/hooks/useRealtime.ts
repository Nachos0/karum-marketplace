import { useEffect } from 'react'
import { HubConnectionBuilder, LogLevel, HttpTransportType } from '@microsoft/signalr'
import { useQueryClient } from '@tanstack/react-query'

function resolveHubUrl(): string {
  const api = import.meta.env.VITE_API_URL ?? '/api'

  if (api.startsWith('http://') || api.startsWith('https://')) {
    const root = api.endsWith('/api') ? api.slice(0, -4) : api
    return `${root}/hubs/realtime`
  }

  return `${window.location.origin}/hubs/realtime`
}

export function useRealtime() {
  const qc = useQueryClient()

  useEffect(() => {
    const token = localStorage.getItem('karum_admin_token')
    if (!token) return

    const conn = new HubConnectionBuilder()
      .withUrl(resolveHubUrl(), {
        accessTokenFactory: () => token,
        transport: HttpTransportType.WebSockets | HttpTransportType.LongPolling,
      })
      .withAutomaticReconnect([0, 2000, 5000, 10000])
      .configureLogging(LogLevel.Warning)
      .build()

    const refreshSupport = () => {
      qc.invalidateQueries({ queryKey: ['admin-support-tickets'] })
      qc.invalidateQueries({ queryKey: ['admin-counts'] })
    }

    conn.on('ticket.created', refreshSupport)
    conn.on('ticket.updated', refreshSupport)
    conn.on('ticket.message.created', refreshSupport)

    conn.on('order.updated', () => {
      qc.invalidateQueries({ queryKey: ['admin-orders'] })
      qc.invalidateQueries({ queryKey: ['admin-counts'] })
    })

    conn.on('notification.created', () => {
      qc.invalidateQueries({ queryKey: ['admin-counts'] })
    })

    conn.start().catch(() => {
      // Realtime is best-effort. Polling remains fallback.
    })

    return () => {
      conn.stop().catch(() => {})
    }
  }, [qc])
}
