import { useEffect } from 'react'
import { useQueryClient } from '@tanstack/react-query'
import { HubConnectionBuilder, HttpTransportType, LogLevel } from '@microsoft/signalr'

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
    const token = localStorage.getItem('karum_token')
    if (!token) return

    const conn = new HubConnectionBuilder()
      .withUrl(resolveHubUrl(), {
        accessTokenFactory: () => token,
        transport: HttpTransportType.WebSockets | HttpTransportType.LongPolling,
      })
      .withAutomaticReconnect([0, 2000, 5000, 10000])
      .configureLogging(LogLevel.Warning)
      .build()

    const refreshCore = () => {
      qc.invalidateQueries({ queryKey: ['overview'] })
      qc.invalidateQueries({ queryKey: ['orders'] })
      qc.invalidateQueries({ queryKey: ['counts'] })
      qc.invalidateQueries({ queryKey: ['notifications'] })
    }

    conn.on('order.updated', refreshCore)
    conn.on('notification.created', refreshCore)

    conn.start().catch(() => {
      // Keep polling behavior as fallback.
    })

    return () => {
      conn.stop().catch(() => {})
    }
  }, [qc])
}
