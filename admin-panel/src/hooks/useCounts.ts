import { useQuery } from '@tanstack/react-query'
import { useEffect, useRef } from 'react'
import toast from 'react-hot-toast'
import client from '../api/client'
import { EP } from '../api/endpoints'
import type { ApiResponse, AdminCounts } from '../types'

export function useCounts() {
  const prev = useRef<AdminCounts | null>(null)

  const query = useQuery({
    queryKey: ['admin-counts'],
    queryFn: () => client.get<ApiResponse<AdminCounts>>(EP.COUNTS).then((r) => r.data.data),
    refetchInterval: 30_000,
  })

  useEffect(() => {
    if (!query.data) return
    if (prev.current !== null) {
      if (query.data.activeDisputes > prev.current.activeDisputes)
        toast.error('نزاع جديد يحتاج مراجعة ⚠️')
      if (query.data.pendingMerchantVerifications > prev.current.pendingMerchantVerifications)
        toast('تاجر جديد بانتظار التحقق', { icon: '🔔' })
    }
    prev.current = query.data
  }, [query.data])

  return query
}
