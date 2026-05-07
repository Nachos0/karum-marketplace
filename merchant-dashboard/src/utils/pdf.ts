import jsPDF from 'jspdf'
import autoTable from 'jspdf-autotable'
import type { Order } from '../types'
import { formatIQD } from './money'
import { formatArabicDate } from './dates'

export function generateInvoicePdf(order: Order, storeName: string): void {
  const doc = new jsPDF({ orientation: 'portrait', unit: 'mm', format: 'a4' })

  // Header
  doc.setFontSize(20)
  doc.setFont('helvetica', 'bold')
  doc.text('KARUM - كارم', 105, 20, { align: 'center' })

  doc.setFontSize(10)
  doc.setFont('helvetica', 'normal')
  doc.text('منصة الجملة الرقمية · العراق', 105, 27, { align: 'center' })

  // Divider
  doc.setLineWidth(0.5)
  doc.line(15, 32, 195, 32)

  // Invoice meta
  doc.setFontSize(11)
  doc.setFont('helvetica', 'bold')
  doc.text(`Invoice / فاتورة`, 15, 40)
  doc.setFont('helvetica', 'normal')
  doc.setFontSize(10)
  doc.text(`Order: ${order.orderNumber}`, 15, 47)
  doc.text(`Date: ${formatArabicDate(order.orderDate)}`, 15, 53)
  doc.text(`Payment: ${order.paymentMethod}`, 15, 59)

  // From / To
  doc.setFont('helvetica', 'bold')
  doc.text('From / من', 15, 70)
  doc.setFont('helvetica', 'normal')
  doc.text(storeName, 15, 77)

  doc.setFont('helvetica', 'bold')
  doc.text('To / إلى', 120, 70)
  doc.setFont('helvetica', 'normal')
  doc.text(order.retailerName, 120, 77)
  doc.text(order.retailerPhone, 120, 83)

  // Items table
  const rows = order.items.map((item) => [
    item.productName,
    item.quantity.toLocaleString('ar-IQ'),
    formatIQD(item.unitPriceIQD),
    formatIQD(item.subtotalIQD),
  ])

  autoTable(doc, {
    startY: 95,
    head: [['Product / المنتج', 'Qty / الكمية', 'Unit Price / السعر', 'Total / المجموع']],
    body: rows,
    styles: { fontSize: 10, halign: 'right' },
    headStyles: { fillColor: [14, 14, 12], textColor: [255, 255, 255] },
    alternateRowStyles: { fillColor: [244, 242, 237] },
  })

  const finalY = (doc as any).lastAutoTable.finalY + 10
  const commission = order.finalTotalIQD * 0.02
  const net = order.finalTotalIQD - commission

  doc.setFont('helvetica', 'normal')
  doc.text(`Subtotal: ${formatIQD(order.finalTotalIQD)}`, 130, finalY)
  doc.text(`Commission (2%): ${formatIQD(commission)}`, 130, finalY + 7)
  doc.setFont('helvetica', 'bold')
  doc.text(`Total / الإجمالي: ${formatIQD(net)}`, 130, finalY + 14)

  // Footer
  doc.setFont('helvetica', 'normal')
  doc.setFontSize(9)
  doc.text('شكراً لتعاملكم معنا · Issued via Karum Platform', 105, 280, { align: 'center' })

  doc.save(`karum-invoice-${order.orderNumber}.pdf`)
}
