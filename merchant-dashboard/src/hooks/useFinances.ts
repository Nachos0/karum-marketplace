import { useQuery } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import type { ApiResponse, FinancesData } from '../types'

export function useFinances(month?: number, year?: number) {
  return useQuery({
    queryKey: ['finances', month, year],
    queryFn: () =>
      client
        .get<ApiResponse<FinancesData>>(EP.FINANCES, { params: { month, year } })
        .then((r) => r.data.data),
    staleTime: 60_000,
  })
}
