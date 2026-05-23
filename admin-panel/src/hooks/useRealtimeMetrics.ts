import { useQuery } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import type { ApiResponse, RealtimeMetrics } from '../types'

export function useRealtimeMetrics() {
  return useQuery({
    queryKey: ['admin-realtime-metrics'],
    queryFn: () => client.get<ApiResponse<RealtimeMetrics>>(EP.REALTIME_METRICS).then((r) => r.data.data),
    refetchInterval: 10_000,
    staleTime: 7_000,
  })
}
