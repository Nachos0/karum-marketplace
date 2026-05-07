import { create } from 'zustand'

interface AuthStore {
  token: string | null
  storeName: string | null
  avatarInitials: string | null
  isAuthenticated: boolean
  setAuth: (token: string, storeName: string, avatarInitials: string) => void
  clearAuth: () => void
}

export const useAuthStore = create<AuthStore>((set) => ({
  token: localStorage.getItem('karum_token'),
  storeName: localStorage.getItem('karum_store_name'),
  avatarInitials: localStorage.getItem('karum_initials'),
  isAuthenticated: !!localStorage.getItem('karum_token'),

  setAuth: (token, storeName, avatarInitials) => {
    localStorage.setItem('karum_token', token)
    localStorage.setItem('karum_store_name', storeName)
    localStorage.setItem('karum_initials', avatarInitials)
    set({ token, storeName, avatarInitials, isAuthenticated: true })
  },

  clearAuth: () => {
    localStorage.removeItem('karum_token')
    localStorage.removeItem('karum_store_name')
    localStorage.removeItem('karum_initials')
    set({ token: null, storeName: null, avatarInitials: null, isAuthenticated: false })
  },
}))
