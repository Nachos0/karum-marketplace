import axios from 'axios'
import toast from 'react-hot-toast'
import { AR } from '../constants/arabic'

const client = axios.create({
  baseURL: import.meta.env.VITE_API_URL ?? '/api',
  timeout: 15_000,
})

client.interceptors.request.use((config) => {
  const token = localStorage.getItem('karum_admin_token')
  if (token) config.headers.Authorization = `Bearer ${token}`
  return config
})

client.interceptors.response.use(
  (r) => r,
  (err) => {
    const status = err.response?.status
    if (status === 401) {
      localStorage.removeItem('karum_admin_token')
      localStorage.removeItem('karum_admin_name')
      window.location.href = '/login'
      toast.error(AR.authError)
    } else if (status === 403) {
      toast.error(AR.forbiddenError)
    } else if (!err.response) {
      toast.error(AR.networkError)
    } else if (status >= 500) {
      toast.error(AR.serverError)
    }
    return Promise.reject(err)
  }
)

export default client
