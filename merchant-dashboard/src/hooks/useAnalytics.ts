import { useQuery } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import type { ApiResponse, AnalyticsData } from '../types'

export function useAnalytics(period = '30d') {
  return useQuery({
    queryKey: ['analytics', period],
    queryFn: () =>
      client
        .get<ApiResponse<AnalyticsData>>(EP.ANALYTICS, { params: { period } })
        .then((r) => r.data.data),
    staleTime: 60_000,
  })
}
