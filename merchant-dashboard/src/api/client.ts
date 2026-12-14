import { useAuthStore } from '../store/authStore'
import axios from 'axios'
import toast from 'react-hot-toast'
import { AR } from '../constants/arabic'

const client = axios.create({
  baseURL: import.meta.env.VITE_API_URL ?? '/api',
  headers: { 'Content-Type': 'application/json' },
  timeout: 15000,
})

client.interceptors.request.use((config) => {
  const token = localStorage.getItem('karum_token')
  if (token) config.headers.Authorization = `Bearer ${token}`
  return config
})

client.interceptors.response.use(
  (res) => res,
  (error) => {
    if (axios.isCancel(error)) return Promise.reject(error)
    if (error.response?.status === 401) {
      useAuthStore.getState().clearAuth()
      toast.error(AR.authError)
      window.location.href = '/login'
      return Promise.reject(error)
    }

    if (!error.response) {
      toast.error(AR.networkError)
    } else {
      toast.error(AR.serverError)
    }

    return Promise.reject(error)
  }
)

export default client
