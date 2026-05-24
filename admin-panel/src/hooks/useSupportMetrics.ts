import { useQuery } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import type { ApiResponse, SupportOpsMetrics } from '../types'

export function useSupportMetrics() {
  return useQuery({
    queryKey: ['admin-support-metrics'],
    queryFn: () => client.get<ApiResponse<SupportOpsMetrics>>(EP.SUPPORT_METRICS).then((r) => r.data.data),
    refetchInterval: 20_000,
    staleTime: 10_000,
  })
}
