export function buildWhatsAppUrl(phone: string, message = ''): string {
  const cleaned = phone.replace(/\D/g, '')
  const encoded = encodeURIComponent(message)
  return `https://wa.me/${cleaned}${message ? `?text=${encoded}` : ''}`
}
