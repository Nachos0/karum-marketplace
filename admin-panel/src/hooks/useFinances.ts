import { useQuery } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import type { ApiResponse, AdminFinances } from '../types'

export function useFinances(month: number, year: number) {
  return useQuery({
    queryKey: ['admin-finances', month, year],
    queryFn: () => client.get<ApiResponse<AdminFinances>>(EP.FINANCES(month, year)).then((r) => r.data.data),
    staleTime: 60_000,
  })
}
