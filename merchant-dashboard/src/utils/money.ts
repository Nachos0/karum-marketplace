export function formatIQD(amount: number): string {
  const rounded = Math.round(amount)
  return `${rounded.toLocaleString('ar-IQ')} د.ع`
}

export function formatIQDCompact(amount: number): string {
  if (amount >= 1_000_000_000) {
    return `${(amount / 1_000_000_000).toLocaleString('ar-IQ', { maximumFractionDigits: 1 })} مليار د.ع`
  }
  if (amount >= 1_000_000) {
    return `${(amount / 1_000_000).toLocaleString('ar-IQ', { maximumFractionDigits: 1 })} مليون د.ع`
  }
  if (amount >= 1_000) {
    return `${(amount / 1_000).toLocaleString('ar-IQ', { maximumFractionDigits: 0 })} ألف د.ع`
  }
  return formatIQD(amount)
}
