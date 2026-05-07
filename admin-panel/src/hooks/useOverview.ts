import { useQuery } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import type { ApiResponse, AdminOverview } from '../types'

export function useOverview(period: string) {
  return useQuery({
    queryKey: ['admin-overview', period],
    queryFn: () => client.get<ApiResponse<AdminOverview>>(EP.OVERVIEW(period)).then((r) => r.data.data),
    staleTime: 60_000,
    refetchInterval: 60_000,
  })
}
