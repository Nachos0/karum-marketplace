import { create } from 'zustand'

interface UiStore {
  sidebarCollapsed: boolean
  toggleSidebar: () => void
  selectedOrderId: string | null
  setSelectedOrderId: (id: string | null) => void
}

export const useUiStore = create<UiStore>((set) => ({
  sidebarCollapsed: false,
  toggleSidebar: () => set((s) => ({ sidebarCollapsed: !s.sidebarCollapsed })),
  selectedOrderId: null,
  setSelectedOrderId: (id) => set({ selectedOrderId: id }),
}))
