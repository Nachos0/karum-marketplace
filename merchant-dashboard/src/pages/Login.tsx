import { useState, useEffect } from 'react'
import { useNavigate } from 'react-router-dom'
import toast from 'react-hot-toast'
import { useSendOtp, useVerifyOtp } from '../hooks/useAuth'
import { useAuthStore } from '../store/authStore'
import { AR } from '../constants/arabic'
import { ROUTES } from '../constants/routes'

function latinDigits(value: string) {
  return value.replace(/[٠-٩۰-۹]/g, digit => String(digit.charCodeAt(0) & 15))
}

export function Login() {
  const navigate = useNavigate()
  const isAuthenticated = useAuthStore((s) => s.isAuthenticated)
  const [step, setStep] = useState<'phone' | 'otp'>('phone')
  const [phone, setPhone] = useState('')
  const [otp, setOtp] = useState('')

  const [devCode, setDevCode] = useState('')
  const { mutate: sendOtp, isPending: sendingOtp } = useSendOtp()
  const { mutate: verifyOtp, isPending: verifyingOtp } = useVerifyOtp()

  function normalizeIraqiPhone(input: string): string {
    const digits = input.replace(/\D/g, '')
    let local = digits
    if (local.startsWith('00964')) local = local.slice(5)
    else if (local.startsWith('964')) local = local.slice(3)
    else if (local.startsWith('0')) local = local.slice(1)
    if (local.length === 10 && local.startsWith('7')) return `0${local}`
    return input.trim()
  }

  useEffect(() => {
    if (isAuthenticated) navigate(ROUTES.OVERVIEW, { replace: true })
  }, [isAuthenticated, navigate])

  function handleSendOtp(e: React.FormEvent) {
    e.preventDefault()
    if (!phone.trim()) return
    sendOtp(normalizeIraqiPhone(phone), {
      onSuccess: (res: any) => {
        if (import.meta.env.DEV) setDevCode(res?.devCode ?? '')
        setStep('otp')
      },
      onError: (err: any) => toast.error(err?.response?.data?.message ?? 'تعذّر إرسال رمز التحقق'),
    })
  }

  function handleVerifyOtp(e: React.FormEvent) {
    e.preventDefault()
    if (!otp.trim()) return
    verifyOtp({ phone: normalizeIraqiPhone(phone), code: otp.trim() }, {
      onSuccess: (data) => {
        if (data.data?.role !== 'Merchant') {
          toast.error('هذا الحساب ليس حساب تاجر')
          return
        }
        navigate(ROUTES.OVERVIEW, { replace: true })
      },
      onError: (err: any) => toast.error(err?.response?.data?.message ?? 'رمز التحقق غير صحيح'),
    })
  }

  return (
    <div style={{
      width: '100%', minHeight: '100dvh',
      display: 'grid',
      placeItems: 'center',
      background: 'var(--bg)',
      padding: 24,
    }}>
      <div style={{ width: '100%', maxWidth: 380 }}>
        {/* Logo */}
        <div style={{ textAlign: 'center', marginBottom: 40 }}>
          <div style={{
            display: 'inline-flex',
            alignItems: 'center',
            gap: 10,
            marginBottom: 8,
          }}>
            <div style={{
              width: 40,
              height: 40,
              borderRadius: 4,
              background: 'var(--ink)',
              color: '#fff',
              display: 'grid',
              placeItems: 'center',
              fontWeight: 800,
              fontSize: 18,
              letterSpacing: '-1px',
            }}>ك</div>
            <span style={{ fontSize: 22, fontWeight: 800, letterSpacing: '-0.5px' }}>كارم</span>
          </div>
          <p style={{ color: 'var(--ink-3)', fontSize: 13.5, marginTop: 4 }}>لوحة تحكم التاجر</p>
        </div>

        {/* Card */}
        <div style={{
          background: 'var(--surface)',
          border: '1px solid var(--line)',
          borderRadius: 'var(--radius-lg)',
          padding: '32px 28px',
          borderTop: '3px solid #195844',
        }}>
          {step === 'phone' ? (
            <form onSubmit={handleSendOtp}>
              <h1 style={{ fontSize: 20, fontWeight: 700, marginBottom: 6 }}>{AR.loginTitle}</h1>
              <p style={{ color: 'var(--ink-3)', fontSize: 13.5, marginBottom: 24 }}>{AR.loginSubtitle}</p>

              <label htmlFor="phone" style={{ display: 'block', fontSize: 14, fontWeight: 600, color: 'var(--ink-2)', marginBottom: 6 }}>
                {AR.phone}
              </label>
              <input
                id="phone" type="tel" autoComplete="tel-national"
                value={phone}
                onChange={(e) => setPhone(latinDigits(e.target.value))}
                placeholder={AR.phonePlaceholder}
                dir="ltr"
                autoFocus
                style={{
                  width: '100%',
                  height: 42,
                  border: '1px solid var(--line)',
                  borderRadius: 8,
                  padding: '0 12px',
                  fontSize: 15,
                  fontFamily: 'IBM Plex Mono, monospace',
                  outline: 'none',
                  background: 'var(--bg)',
                  color: 'var(--ink)',
                  boxSizing: 'border-box',
                  transition: 'border-color .15s',
                }}
                onFocus={(e) => e.target.style.borderColor = 'var(--ink)'}
                onBlur={(e) => e.target.style.borderColor = 'var(--line)'}
              />

              <button
                type="submit"
                disabled={sendingOtp || !phone.trim()}
                style={{
                  marginTop: 16,
                  width: '100%',
                  height: 42,
                  borderRadius: 8,
                  fontSize: 14,
                  fontWeight: 600,
                  color: '#fff',
                  border: 'none',
                  background: sendingOtp || !phone.trim() ? 'var(--ink-4)' : '#195844',
                  cursor: sendingOtp || !phone.trim() ? 'not-allowed' : 'pointer',
                  fontFamily: 'inherit',
                  transition: 'background .15s',
                }}
              >
                {sendingOtp ? '…' : AR.sendOtp}
              </button>
            </form>
          ) : (
            <form onSubmit={handleVerifyOtp}>
              <h1 style={{ fontSize: 20, fontWeight: 700, marginBottom: 6 }}>{AR.otpTitle}</h1>
              <p style={{ color: 'var(--ink-3)', fontSize: 13.5, marginBottom: 24 }}>{AR.otpSubtitle(phone)}</p>

              {import.meta.env.DEV && devCode && (
                <div style={{ marginBottom: 14, padding: '8px 12px', background: 'rgba(245,166,35,.12)', borderRadius: 8, display: 'flex', alignItems: 'center', gap: 8, border: '1px solid rgba(245,166,35,.3)' }}>
                  <span style={{ fontSize: 11, fontWeight: 700, color: '#b07d10', letterSpacing: '.5px' }}>DEV</span>
                  <span style={{ fontSize: 22, fontWeight: 800, letterSpacing: 6, fontFamily: 'IBM Plex Mono, monospace', color: 'var(--ink)' }}>{devCode}</span>
                </div>
              )}
              <label htmlFor="otp" style={{ display: 'block', fontSize: 14, fontWeight: 600, color: 'var(--ink-2)', marginBottom: 6 }}>
                رمز التحقق
              </label>
              <input
                id="otp" type="text" autoComplete="one-time-code"
                inputMode="numeric"
                value={otp}
                onChange={(e) => setOtp(latinDigits(e.target.value).replace(/\D/g, '').slice(0, 6))}
                placeholder={AR.otpPlaceholder}
                dir="ltr"
                autoFocus
                maxLength={6}
                style={{
                  width: '100%',
                  height: 52,
                  border: '1px solid var(--line)',
                  borderRadius: 8,
                  padding: '0 12px',
                  fontSize: 24,
                  letterSpacing: 10,
                  fontFamily: 'IBM Plex Mono, monospace',
                  outline: 'none',
                  background: 'var(--bg)',
                  color: 'var(--ink)',
                  boxSizing: 'border-box',
                  textAlign: 'center',
                  transition: 'border-color .15s',
                }}
                onFocus={(e) => e.target.style.borderColor = 'var(--ink)'}
                onBlur={(e) => e.target.style.borderColor = 'var(--line)'}
              />

              <button
                type="submit"
                disabled={verifyingOtp || otp.length < 4}
                style={{
                  marginTop: 16,
                  width: '100%',
                  height: 42,
                  borderRadius: 8,
                  fontSize: 14,
                  fontWeight: 600,
                  color: '#fff',
                  border: 'none',
                  background: verifyingOtp || otp.length < 4 ? 'var(--ink-4)' : '#195844',
                  cursor: verifyingOtp || otp.length < 4 ? 'not-allowed' : 'pointer',
                  fontFamily: 'inherit',
                  transition: 'background .15s',
                }}
              >
                {verifyingOtp ? '…' : AR.verifyOtp}
              </button>

              <div style={{ display: 'flex', justifyContent: 'space-between', marginTop: 16 }}>
                <button
                  type="button"
                  onClick={() => { setStep('phone'); setDevCode(''); setOtp('') }}
                  style={{ fontSize: 13, color: 'var(--ink-3)', background: 'none', border: 'none', cursor: 'pointer', fontFamily: 'inherit', padding: 0 }}
                >
                  {AR.back}
                </button>
                <button
                  type="button"
                  onClick={() => sendOtp(normalizeIraqiPhone(phone), { onSuccess: (res) => { if (import.meta.env.DEV) setDevCode(res?.devCode ?? ''); toast.success('تم إعادة الإرسال') } })}
                  style={{ fontSize: 13, color: 'var(--brand)', background: 'none', border: 'none', cursor: 'pointer', fontFamily: 'inherit', padding: 0, fontWeight: 600 }}
                >
                  {AR.resendOtp}
                </button>
              </div>
            </form>
          )}
        </div>

        <p style={{ textAlign: 'center', marginTop: 20, fontSize: 12, color: 'var(--ink-4)' }}>
          للتجار المسجّلين في كارم فقط
        </p>
      </div>
    </div>
  )
}
