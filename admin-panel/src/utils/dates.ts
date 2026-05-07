const arabicMonths = ['يناير','فبراير','مارس','أبريل','مايو','يونيو','يوليو','أغسطس','سبتمبر','أكتوبر','نوفمبر','ديسمبر']

export function formatArabicDate(d: string | Date): string {
  const dt = new Date(d)
  return `${dt.getDate().toLocaleString('ar-IQ')} ${arabicMonths[dt.getMonth()]} ${dt.getFullYear().toLocaleString('ar-IQ')}`
}

export function formatArabicDateShort(d: string | Date): string {
  const dt = new Date(d)
  return `${dt.getDate().toLocaleString('ar-IQ')} ${arabicMonths[dt.getMonth()]}`
}

export function formatTimeAgo(d: string | Date): string {
  const diff = (Date.now() - new Date(d).getTime()) / 1000
  if (diff < 60)   return 'منذ لحظات'
  if (diff < 3600) return `منذ ${Math.floor(diff / 60).toLocaleString('ar-IQ')} دقيقة`
  if (diff < 86400) return `منذ ${Math.floor(diff / 3600).toLocaleString('ar-IQ')} ساعة`
  return `منذ ${Math.floor(diff / 86400).toLocaleString('ar-IQ')} يوم`
}

export function hoursAgo(d: string | Date): number {
  return (Date.now() - new Date(d).getTime()) / 3_600_000
}
