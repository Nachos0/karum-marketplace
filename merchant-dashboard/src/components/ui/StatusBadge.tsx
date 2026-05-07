import { Badge } from './Badge'
import type { OrderStatus } from '../../types'
import { AR } from '../../constants/arabic'

interface Props {
  status: OrderStatus
}

const statusMap: Record<OrderStatus, { label: string; variant: 'default' | 'green' | 'red' | 'amber' | 'blue' }> = {
  Pending: { label: AR.statusPending, variant: 'amber' },
  Accepted: { label: AR.statusAccepted, variant: 'blue' },
  Preparing: { label: AR.statusPreparing, variant: 'blue' },
  OutForDelivery: { label: AR.statusOutForDelivery, variant: 'default' },
  Delivered: { label: AR.statusDelivered, variant: 'green' },
  Cancelled: { label: AR.statusCancelled, variant: 'red' },
  Disputed: { label: AR.statusDisputed, variant: 'red' },
}

export function StatusBadge({ status }: Props) {
  const { label, variant } = statusMap[status] ?? { label: status, variant: 'default' }
  return <Badge variant={variant} dot>{label}</Badge>
}
