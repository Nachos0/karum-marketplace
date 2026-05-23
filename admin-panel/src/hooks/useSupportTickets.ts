import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import type { ApiResponse, SupportTicket, SupportTicketMessage } from '../types'

export interface SupportTicketFilters {
  status?: string
  mine?: boolean
  source?: string
  category?: string
  priority?: string
}

export function useSupportTickets(filters: SupportTicketFilters = {}) {
  const { status, mine = false, source, category, priority } = filters
  const q = new URLSearchParams()
  if (status) q.set('status', status)
  if (mine) q.set('mine', 'true')
  if (source) q.set('source', source)
  if (category) q.set('category', category)
  if (priority) q.set('priority', priority)
  const url = q.toString() ? `${EP.SUPPORT_TICKETS}?${q.toString()}` : EP.SUPPORT_TICKETS

  return useQuery({
    queryKey: ['admin-support-tickets', status, mine, source, category, priority],
    queryFn: () => client.get<ApiResponse<SupportTicket[]>>(url).then((r) => r.data.data),
    refetchInterval: 20_000,
    staleTime: 10_000,
  })
}

export function useSupportTicket(id?: string) {
  return useQuery({
    enabled: !!id,
    queryKey: ['admin-support-ticket', id],
    queryFn: async () => {
      const r = await client.get<ApiResponse<{ messages: SupportTicketMessage[] } & SupportTicket>>(EP.SUPPORT_TICKET(id!))
      return r.data.data
    },
    refetchInterval: 7_000,
  })
}

export function useClaimSupportTicket() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (id: string) => client.patch(EP.SUPPORT_TICKET_CLAIM(id)).then((r) => r.data),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-support-tickets'] })
      qc.invalidateQueries({ queryKey: ['admin-counts'] })
    },
  })
}

export function useSupportStatus() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, status }: { id: string; status: string }) =>
      client.patch(EP.SUPPORT_TICKET_STATUS(id), { status }).then((r) => r.data),
    onSuccess: (_, vars) => {
      qc.invalidateQueries({ queryKey: ['admin-support-tickets'] })
      qc.invalidateQueries({ queryKey: ['admin-support-ticket', vars.id] })
      qc.invalidateQueries({ queryKey: ['admin-counts'] })
    },
  })
}

export function useSupportReply() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: ({ id, message, isInternalNote }: { id: string; message: string; isInternalNote?: boolean }) =>
      client.post(EP.SUPPORT_TICKET_MESSAGES(id), { message, isInternalNote: !!isInternalNote }).then((r) => r.data),
    onSuccess: (_, vars) => {
      qc.invalidateQueries({ queryKey: ['admin-support-ticket', vars.id] })
      qc.invalidateQueries({ queryKey: ['admin-support-tickets'] })
    },
  })
}
