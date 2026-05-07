import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import type { ApiResponse, AdminOrder, AdminOrderDetail } from '../types'

export function useOrders(params: { status?: string; merchantId?: string; search?: string; page?: number }) {
  const qs = new URLSearchParams()
  if (params.status) qs.set('status', params.status)
  if (params.merchantId) qs.set('merchantId', params.merchantId)
  if (params.search) qs.set('search', params.search)
  if (params.page) qs.set('page', String(params.page))

  return useQuery({
    queryKey: ['admin-orders', params],
    queryFn: () => client.get<ApiResponse<AdminOrder[]>>(`${EP.ORDERS}?${qs}`).then((r) => r.data),
    staleTime: 15_000,
  })
}

export function useOrder(id: string | null) {
  return useQuery({
    queryKey: ['admin-order', id],
    queryFn: () => client.get<ApiResponse<AdminOrderDetail>>(EP.ORDER(id!)).then((r) => r.data.data),
    enabled: !!id,
  })
}

export function useForceOrderStatus() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, status, reason }: { id: string; status: string; reason?: string }) =>
      client.patch(EP.ORDER_STATUS(id), { status, reason }).then((r) => r.data),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['admin-orders'] }),
  })
}
