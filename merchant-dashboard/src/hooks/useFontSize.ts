import { useState } from 'react'

const KEY = 'karum_font_size'
export const FONT_SIZES = [
  { label: 'صغير',  value: 0.9 },
  { label: 'متوسط', value: 1   },
  { label: 'كبير',  value: 1.12 },
]

function applyZoom(zoom: number) {
  const root = document.getElementById('root')
  if (root) root.style.zoom = String(zoom)
}

export function initFontSize() {
  const stored = Number(localStorage.getItem(KEY)) || 1
  applyZoom(stored)
}

export function useFontSize() {
  const stored = Number(localStorage.getItem(KEY)) || 1
  const [zoom, setZoom] = useState(stored)

  function change(z: number) {
    setZoom(z)
    localStorage.setItem(KEY, String(z))
    applyZoom(z)
  }

  return { zoom, change, sizes: FONT_SIZES }
}
