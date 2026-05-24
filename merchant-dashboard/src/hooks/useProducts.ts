import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import type { ApiResponse, Product } from '../types'

function normalizeProduct(input: any): Product {
  return {
    id: String(input?.id ?? input?.Id ?? ''),
    nameAr: String(input?.nameAr ?? input?.NameAr ?? ''),
    nameEn: String(input?.nameEn ?? input?.NameEn ?? ''),
    category: String(input?.category ?? input?.Category ?? 'عام'),
    subCategory: String(input?.subCategory ?? input?.SubCategory ?? ''),
    basePriceIQD: Number(input?.basePriceIQD ?? input?.BasePriceIQD ?? 0),
    basePriceUSD: Number(input?.basePriceUSD ?? input?.BasePriceUSD ?? 0),
    imageUrl: String(input?.imageUrl ?? input?.ImageUrl ?? ''),
    unit: String(input?.unit ?? input?.Unit ?? 'Piece'),
    stockQuantity: Number(input?.stockQuantity ?? input?.StockQuantity ?? 0),
    minOrderQuantity: Number(input?.minOrderQuantity ?? input?.MinOrderQuantity ?? 1),
    reorderPoint: Number(input?.reorderPoint ?? input?.ReorderPoint ?? 0),
    isActive: Boolean(input?.isActive ?? input?.IsActive ?? false),
    isFeatured: Boolean(input?.isFeatured ?? input?.IsFeatured ?? false),
    createdAt: String(input?.createdAt ?? input?.CreatedAt ?? ''),
    priceTiers: Array.isArray(input?.priceTiers ?? input?.PriceTiers)
      ? (input.priceTiers ?? input.PriceTiers).map((t: any) => ({
          id: String(t?.id ?? t?.Id ?? ''),
          minQuantity: Number(t?.minQuantity ?? t?.MinQuantity ?? 1),
          priceIQD: Number(t?.priceIQD ?? t?.PriceIQD ?? 0),
        }))
      : [],
  }
}

export function useProducts(page = 1, pageSize = 50) {
  return useQuery({
    queryKey: ['products', page, pageSize],
    queryFn: () =>
      client
        .get<ApiResponse<Product[]>>(EP.PRODUCTS, { params: { page, pageSize } })
        .then((r) => {
          const raw = r.data
          const arr = Array.isArray(raw?.data) ? raw.data : []
          return { ...raw, data: arr.map(normalizeProduct) }
        }),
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
