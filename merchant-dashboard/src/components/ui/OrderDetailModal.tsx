import { Modal } from './Modal'
import { Button } from './Button'
import { StatusBadge } from './StatusBadge'
import { MoneyDisplay } from './MoneyDisplay'
import { Badge } from './Badge'
import { AR } from '../../constants/arabic'
import { formatArabicDate } from '../../utils/dates'
import { generateInvoicePdf } from '../../utils/pdf'
import { useAuthStore } from '../../store/authStore'
import type { Order } from '../../types'

interface Props {
  order: Order | null
  onClose: () => void
  onAccept?: (id: string) => void
  onReject?: (id: string) => void
}

const paymentLabels: Record<string, string> = {
  COD: AR.paymentCOD,
  Credit: AR.paymentCredit,
  Wallet: AR.paymentWallet,
}

export function OrderDetailModal({ order, onClose, onAccept }: Props) {
  const storeName = useAuthStore((s) => s.storeName) ?? ''

  if (!order) return null

  const handlePrint = () => {
    generateInvoicePdf(order, storeName)
  }

  return (
    <Modal
      open={!!order}
      onClose={onClose}
      title={`طلب ${order.orderNumber}`}
      footer={
        <>
          <Button variant="default" onClick={onClose}>{AR.cancel}</Button>
          <Button variant="default" onClick={handlePrint}>
            <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
              <path d="M6 2h9l5 5v15a1 1 0 01-1 1H6a1 1 0 01-1-1V3a1 1 0 011-1z" />
              <path d="M14 2v6h6M9 13h6M9 17h6" />
            </svg>
            {AR.printInvoice}
          </Button>
          {order.status === 'Pending' && onAccept && (
            <Button
              variant="accept"
              onClick={() => { onAccept(order.id); onClose() }}
            >
              {AR.accept}
            </Button>
          )}
        </>
      }
    >
      <div style={{ padding: '20px 22px', fontSize: 13.5 }}>
        <div style={{ display: 'flex', gap: 24, marginBottom: 20 }}>
          <div style={{ flex: 1 }}>
            <div style={{ fontSize: 11, color: 'var(--ink-3)', fontWeight: 600, textTransform: 'uppercase', letterSpacing: '.5px', marginBottom: 4 }}>العميل</div>
            <div style={{ fontWeight: 700, fontSize: 15 }}>{order.retailerName}</div>
            <div style={{ color: 'var(--ink-3)', marginTop: 2 }}>{order.retailerPhone}</div>
          </div>
          <div style={{ flex: 1 }}>
            <div style={{ fontSize: 11, color: 'var(--ink-3)', fontWeight: 600, textTransform: 'uppercase', letterSpacing: '.5px', marginBottom: 4 }}>التاريخ</div>
            <div>{formatArabicDate(order.orderDate)}</div>
          </div>
          <div>
            <div style={{ fontSize: 11, color: 'var(--ink-3)', fontWeight: 600, textTransform: 'uppercase', letterSpacing: '.5px', marginBottom: 4 }}>الحالة</div>
            <StatusBadge status={order.status} />
          </div>
        </div>

        <div style={{ marginBottom: 16 }}>
          <Badge variant="default">{paymentLabels[order.paymentMethod] ?? order.paymentMethod}</Badge>
        </div>

        <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 13 }}>
          <thead>
            <tr>
              {[AR.product, AR.qty, AR.unitPrice, AR.lineTotal].map((h) => (
                <th key={h} style={{ textAlign: 'start', fontSize: 11, textTransform: 'uppercase', letterSpacing: '.5px', color: 'var(--ink-3)', padding: '8px 10px', borderBottom: '1px solid var(--ink-2)', fontWeight: 600 }}>
                  {h}
                </th>
              ))}
            </tr>
          </thead>
          <tbody>
            {order.items.map((item) => (
              <tr key={item.id}>
                <td style={{ padding: '10px 10px', borderBottom: '1px solid var(--line-2)' }}>{item.productName}</td>
                <td style={{ padding: '10px 10px', borderBottom: '1px solid var(--line-2)' }} className="num">{item.quantity.toLocaleString('ar-IQ')}</td>
                <td style={{ padding: '10px 10px', borderBottom: '1px solid var(--line-2)' }}><MoneyDisplay amount={item.unitPriceIQD} /></td>
                <td style={{ padding: '10px 10px', borderBottom: '1px solid var(--line-2)' }}><MoneyDisplay amount={item.subtotalIQD} bold /></td>
              </tr>
            ))}
          </tbody>
        </table>

        <div style={{ display: 'flex', justifyContent: 'flex-end', marginTop: 12 }}>
          <div style={{ width: 260 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', padding: '6px 0', fontSize: 13 }}>
              <span>{AR.subtotal}</span>
              <MoneyDisplay amount={order.finalTotalIQD} />
            </div>
            <div style={{ display: 'flex', justifyContent: 'space-between', padding: '6px 0', fontSize: 13 }}>
              <span>{AR.commission}</span>
              <MoneyDisplay amount={order.finalTotalIQD * 0.02} color="var(--red)" />
            </div>
            <div style={{ display: 'flex', justifyContent: 'space-between', padding: '10px 0', fontSize: 16, fontWeight: 700, borderTop: '2px solid var(--ink)', marginTop: 6 }}>
              <span>{AR.grandTotal}</span>
              <MoneyDisplay amount={order.finalTotalIQD * 0.98} bold size={16} />
            </div>
          </div>
        </div>

        {order.notes && (
          <div style={{ marginTop: 16, padding: 12, background: 'var(--surface-2)', borderRadius: 8, fontSize: 13, color: 'var(--ink-3)' }}>
            {order.notes}
          </div>
        )}
      </div>
    </Modal>
  )
}
