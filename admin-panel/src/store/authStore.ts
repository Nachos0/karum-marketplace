import { create } from 'zustand'

interface AuthStore {
  token: string | null
  adminName: string | null
  isAuthenticated: boolean
  setAuth: (token: string, adminName: string) => void
  clearAuth: () => void
}

export const useAuthStore = create<AuthStore>((set) => ({
  token: localStorage.getItem('karum_admin_token'),
  adminName: localStorage.getItem('karum_admin_name'),
  isAuthenticated: !!localStorage.getItem('karum_admin_token'),

  setAuth: (token, adminName) => {
    localStorage.setItem('karum_admin_token', token)
    localStorage.setItem('karum_admin_name', adminName)
    set({ token, adminName, isAuthenticated: true })
  },

  clearAuth: () => {
    localStorage.removeItem('karum_admin_token')
    localStorage.removeItem('karum_admin_name')
    set({ token: null, adminName: null, isAuthenticated: false })
  },
}))
