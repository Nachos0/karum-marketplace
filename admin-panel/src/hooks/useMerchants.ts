import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import type { ApiResponse, AdminMerchant } from '../types'

export function useMerchants(params: { verificationStatus?: string; search?: string } = {}) {
  const qs = new URLSearchParams()
  if (params.verificationStatus) qs.set('verificationStatus', params.verificationStatus)
  if (params.search) qs.set('search', params.search)
  return useQuery({
    queryKey: ['admin-merchants', params],
    queryFn: () => client.get<ApiResponse<AdminMerchant[]>>(`${EP.MERCHANTS}?${qs}`).then((r) => r.data.data),
    staleTime: 30_000,
  })
}

export function useCreateMerchant() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (data: { fullName: string; storeName: string; phoneNumber: string; city?: string }) =>
      client.post(EP.MERCHANT_CREATE, data).then((r) => r.data),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['admin-merchants'] }),
  })
}

export function useVerifyMerchant() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, status, note }: { id: string; status: string; note?: string }) =>
      client.patch(EP.MERCHANT_VERIFY(id), { status, note }).then((r) => r.data),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-merchants'] })
      qc.invalidateQueries({ queryKey: ['admin-counts'] })
    },
  })
}

export function useDeactivateMerchant() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (id: string) => client.patch(EP.MERCHANT_DEACTIVATE(id), {}).then((r) => r.data),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['admin-merchants'] }),
  })
}
