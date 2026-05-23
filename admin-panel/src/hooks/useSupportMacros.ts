import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import type { ApiResponse, SupportMacro } from '../types'

export function useSupportMacros(activeOnly = false) {
  const url = `${EP.SUPPORT_MACROS}?activeOnly=${activeOnly ? 'true' : 'false'}`
  return useQuery({
    queryKey: ['admin-support-macros', activeOnly],
    queryFn: () => client.get<ApiResponse<SupportMacro[]>>(url).then((r) => r.data.data),
  })
}

export function useCreateSupportMacro() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (body: { title: string; body: string; category: string; isActive: boolean; sortOrder: number }) =>
      client.post(EP.SUPPORT_MACROS, body).then((r) => r.data),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['admin-support-macros'] }),
  })
}

export function useUpdateSupportMacro() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, ...body }: { id: string; title?: string; body?: string; category?: string; isActive?: boolean; sortOrder?: number }) =>
      client.patch(EP.SUPPORT_MACRO(id), body).then((r) => r.data),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['admin-support-macros'] }),
  })
}
