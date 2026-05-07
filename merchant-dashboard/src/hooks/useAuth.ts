import { useMutation } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import { useAuthStore } from '../store/authStore'

export function useSendOtp() {
  return useMutation({
    mutationFn: (phone: string) =>
      client.post(EP.SEND_OTP, { phoneNumber: phone }).then((r) => r.data),
  })
}

export function useVerifyOtp() {
  const setAuth = useAuthStore((s) => s.setAuth)
  return useMutation({
    mutationFn: ({ phone, code }: { phone: string; code: string }) =>
      client.post(EP.VERIFY_OTP, { phoneNumber: phone, code }).then((r) => r.data),
    onSuccess: (data) => {
      if (data.data?.token && data.data?.role === 'Merchant') {
        setAuth(
          data.data.token,
          data.data.storeName ?? '',
          data.data.storeName?.substring(0, 1) ?? 'م'
        )
      }
    },
  })
}
