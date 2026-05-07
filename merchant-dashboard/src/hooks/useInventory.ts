import { useQuery } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import type { ApiResponse, InventoryAlert } from '../types'

export function useInventoryAlerts() {
  return useQuery({
    queryKey: ['inventory'],
    queryFn: () =>
      client
        .get<ApiResponse<InventoryAlert[]>>(EP.INVENTORY_ALERTS)
        .then((r) => r.data.data),
    staleTime: 60_000,
  })
}
