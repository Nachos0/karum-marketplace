export function formatIQD(n: number): string {
  return n.toLocaleString('ar-IQ', { maximumFractionDigits: 0 }) + ' د.ع'
}

export function formatIQDCompact(n: number): string {
  if (n >= 1_000_000) return (n / 1_000_000).toLocaleString('ar-IQ', { maximumFractionDigits: 1 }) + ' م'
  if (n >= 1_000)     return (n / 1_000).toLocaleString('ar-IQ', { maximumFractionDigits: 1 }) + ' ك'
  return n.toLocaleString('ar-IQ', { maximumFractionDigits: 0 })
}
