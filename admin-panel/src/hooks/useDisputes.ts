import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import type { ApiResponse, Dispute } from '../types'

export function useDisputes(status?: string) {
  const url = status ? `${EP.DISPUTES}?status=${status}` : EP.DISPUTES
  return useQuery({
    queryKey: ['admin-disputes', status],
    queryFn: () => client.get<ApiResponse<Dispute[]>>(url).then((r) => r.data.data),
    refetchInterval: 30_000,
    staleTime: 20_000,
  })
}

export function useResolveDispute() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, resolution, action, refundAmountIQD }: {
      id: number; resolution: string; action: string; refundAmountIQD?: number
    }) => client.patch(EP.DISPUTE_RESOLVE(id), { resolution, action, refundAmountIQD }).then((r) => r.data),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-disputes'] })
      qc.invalidateQueries({ queryKey: ['admin-counts'] })
    },
  })
}
