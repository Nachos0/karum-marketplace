import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import toast from 'react-hot-toast'
import client from '../api/client'
import { EP } from '../api/endpoints'
import type { ApiResponse, Order } from '../types'

interface OrdersParams {
  status?: string
  page?: number
  pageSize?: number
}

export function useOrders(params: OrdersParams = {}) {
  return useQuery({
    queryKey: ['orders', params],
    queryFn: () =>
      client
        .get<ApiResponse<Order[]>>(EP.ORDERS, { params })
        .then((r) => r.data),
    refetchInterval: 15_000,
    staleTime: 10_000,
  })
}

export function useUpdateOrderStatus() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, status, note }: { id: string; status: string; note?: string }) =>
      client.patch(EP.ORDER_STATUS(id), { status, note }).then((r) => r.data),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['orders'] })
      qc.invalidateQueries({ queryKey: ['counts'] })
      qc.invalidateQueries({ queryKey: ['overview'] })
    },
    onError: () => {
      toast.error('فشل تحديث حالة الطلب')
    },
  })
}
