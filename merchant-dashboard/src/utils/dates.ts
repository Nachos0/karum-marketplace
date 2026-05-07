import { formatDistance, parseISO } from 'date-fns'
import { ar } from 'date-fns/locale'

export function formatArabicDate(dateStr: string): string {
  try {
    const date = typeof dateStr === 'string' ? parseISO(dateStr) : new Date(dateStr)
    return date.toLocaleDateString('ar-IQ', {
      weekday: 'long',
      day: 'numeric',
      month: 'long',
      year: 'numeric',
    })
  } catch {
    return dateStr
  }
}

export function formatArabicDateShort(dateStr: string): string {
  try {
    const date = typeof dateStr === 'string' ? parseISO(dateStr) : new Date(dateStr)
    return date.toLocaleDateString('ar-IQ', {
      day: 'numeric',
      month: 'long',
    })
  } catch {
    return dateStr
  }
}

export function formatTimeAgo(dateStr: string): string {
  try {
    const date = typeof dateStr === 'string' ? parseISO(dateStr) : new Date(dateStr)
    return formatDistance(date, new Date(), { addSuffix: true, locale: ar })
  } catch {
    return dateStr
  }
}

export function formatMinutesAgo(minutes: number): string {
  if (minutes < 60) return `منذ ${minutes.toLocaleString('ar-IQ')} دقيقة`
  if (minutes < 120) return 'منذ ساعة'
  if (minutes < 1440) return `منذ ${Math.floor(minutes / 60).toLocaleString('ar-IQ')} ساعات`
  return `منذ ${Math.floor(minutes / 1440).toLocaleString('ar-IQ')} أيام`
}
