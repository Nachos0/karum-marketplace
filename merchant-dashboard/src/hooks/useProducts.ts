import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import type { ApiResponse, Product } from '../types'

export function useProducts(page = 1, pageSize = 50) {
  return useQuery({
    queryKey: ['products', page, pageSize],
    queryFn: () =>
      client
        .get<ApiResponse<Product[]>>(EP.PRODUCTS, { params: { page, pageSize } })
        .then((r) => r.data),
    staleTime: 30_000,
  })
}

export function usePatchProduct() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({
      id,
      patch,
    }: {
      id: string
      patch: { isActive?: boolean; isFeatured?: boolean; basePriceIQD?: number; stockQuantity?: number }
    }) => client.patch(EP.PRODUCT_PATCH(id), patch).then((r) => r.data),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['products'] }),
  })
}

export function useUpdateStock() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, newQuantity }: { id: string; newQuantity: number }) =>
      client.patch(EP.PRODUCT_STOCK(id), { newQuantity }).then((r) => r.data),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['products'] })
      qc.invalidateQueries({ queryKey: ['inventory'] })
      qc.invalidateQueries({ queryKey: ['counts'] })
    },
  })
}

export function useCreateProduct() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (data: unknown) => client.post(EP.PRODUCTS, data).then((r) => r.data),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['products'] }),
  })
}

export function useUpdateProduct() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, data }: { id: string; data: unknown }) =>
      client.put(EP.PRODUCT(id), data).then((r) => r.data),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['products'] }),
  })
}

export function useDeleteProduct() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (id: string) => client.delete(EP.PRODUCT(id)).then((r) => r.data),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['products'] }),
  })
}
