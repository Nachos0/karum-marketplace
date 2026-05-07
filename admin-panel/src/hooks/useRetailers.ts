import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import type { ApiResponse, AdminRetailer } from '../types'

export function useRetailers(search?: string) {
  const url = search ? `${EP.RETAILERS}?search=${encodeURIComponent(search)}` : EP.RETAILERS
  return useQuery({
    queryKey: ['admin-retailers', search],
    queryFn: () => client.get<ApiResponse<AdminRetailer[]>>(url).then((r) => r.data.data),
    staleTime: 30_000,
  })
}

export function useUpdateCreditLimit() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, newLimitIQD, reason }: { id: string; newLimitIQD: number; reason?: string }) =>
      client.patch(EP.RETAILER_CREDIT(id), { newLimitIQD, reason }).then((r) => r.data),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['admin-retailers'] }),
  })
}

export function useSuspendRetailer() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (id: string) => client.patch(EP.RETAILER_SUSPEND(id), {}).then((r) => r.data),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['admin-retailers'] }),
  })
}
