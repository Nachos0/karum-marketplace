import { useQuery } from '@tanstack/react-query'
import { useEffect, useRef } from 'react'
import toast from 'react-hot-toast'
import client from '../api/client'
import { EP } from '../api/endpoints'
import type { ApiResponse, CountsData } from '../types'
import { AR } from '../constants/arabic'

function playNotificationSound() {
  try {
    const ctx = new AudioContext()
    const osc = ctx.createOscillator()
    const gain = ctx.createGain()
    osc.connect(gain)
    gain.connect(ctx.destination)
    osc.frequency.setValueAtTime(880, ctx.currentTime)
    osc.frequency.setValueAtTime(1100, ctx.currentTime + 0.1)
    gain.gain.setValueAtTime(0.15, ctx.currentTime)
    gain.gain.exponentialRampToValueAtTime(0.001, ctx.currentTime + 0.4)
    osc.start(ctx.currentTime)
    osc.stop(ctx.currentTime + 0.4)
  } catch {
    // AudioContext not available
  }
}

export function useCounts() {
  const prevPending = useRef<number | null>(null)

  const query = useQuery({
    queryKey: ['counts'],
    queryFn: () =>
      client
        .get<ApiResponse<CountsData>>(EP.COUNTS)
        .then((r) => r.data.data),
    refetchInterval: 30_000,
    staleTime: 20_000,
  })

  useEffect(() => {
    if (!query.data) return
    const current = query.data.pendingOrders
    if (prevPending.current !== null && current > prevPending.current) {
      playNotificationSound()
      toast.success(AR.newOrderNotification('عميل جديد'), { duration: 5000 })
    }
    prevPending.current = current
  }, [query.data])

  return query
}
