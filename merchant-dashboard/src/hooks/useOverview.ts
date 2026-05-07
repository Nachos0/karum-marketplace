import { useQuery } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import type { ApiResponse, OverviewData } from '../types'

export function useOverview(period = '30d') {
  return useQuery({
    queryKey: ['overview', period],
    queryFn: () =>
      client
        .get<ApiResponse<OverviewData>>(EP.OVERVIEW, { params: { period } })
        .then((r) => r.data.data),
    staleTime: 60_000,
  })
}
