import { useState, useRef } from 'react'
import { Navigate, useNavigate } from 'react-router-dom'
import { useSendOtp, useVerifyOtp } from '../hooks/useAuth'
import { useAuthStore } from '../store/authStore'
import { ROUTES } from '../constants/routes'
import { AR } from '../constants/arabic'

function latinDigits(value: string) {
  return value.replace(/[٠-٩۰-۹]/g, digit => String(digit.charCodeAt(0) & 15))
}

export default function Login() {
  const navigate = useNavigate()
  const isAuthenticated = useAuthStore((s) => s.isAuthenticated)
  const setAuth = useAuthStore((s) => s.setAuth)
  const [phone, setPhone] = useState('')
  const [code, setCode] = useState('')
  const [step, setStep] = useState<'phone' | 'otp'>('phone')
  const [error, setError] = useState('')
  const [devCode, setDevCode] = useState('')
  const inputRef = useRef<HTMLInputElement>(null)


  const sendOtp = useSendOtp()
  const verifyOtp = useVerifyOtp()

  if (isAuthenticated) return <Navigate to={ROUTES.OVERVIEW} replace />

  function normalizeIraqiPhone(input: string): string {
    const digits = input.replace(/\D/g, '')
    let local = digits
    if (local.startsWith('00964')) local = local.slice(5)
    else if (local.startsWith('964')) local = local.slice(3)
    else if (local.startsWith('0')) local = local.slice(1)
    if (local.length === 10 && local.startsWith('7')) return `0${local}`
    return input.trim()
  }

  async function handleSend(e: React.FormEvent) {
    e.preventDefault()
    setError('')
    try {
      const res = await sendOtp.mutateAsync(normalizeIraqiPhone(phone))
      if (res?.devCode) setDevCode(res.devCode)
      setStep('otp')
      setTimeout(() => inputRef.current?.focus(), 100)
    } catch (err: any) {
      setError(err?.response?.data?.message ?? AR.errorGeneric)
    }
  }

  async function handleVerify(e: React.FormEvent) {
    e.preventDefault()
    setError('')
    try {
      const res = await verifyOtp.mutateAsync({ phone: normalizeIraqiPhone(phone), code })
      if (res.data?.role !== 'SuperAdmin') {
        setError('هذا الحساب ليس حساب مسؤول')
        return
      }
      const { token, fullName, displayRole } = res.data
      setAuth(token, fullName)
      if (displayRole) localStorage.setItem('karum_admin_display_role', displayRole)
      navigate(ROUTES.OVERVIEW, { replace: true })
    } catch (err: any) {
      setError(err?.response?.data?.message ?? AR.errorInvalidOtp)
    }
  }

  return (
    <div style={{
      width: '100%', minHeight: '100dvh', display: 'grid', placeItems: 'center',
      background: 'var(--bg)', padding: 20,
    }}>
      <div style={{ width: '100%', maxWidth: 380 }}>
        {/* Logo */}
        <div style={{ textAlign: 'center', marginBottom: 32 }}>
          <div style={{
            width: 48, height: 48, borderRadius: 12, background: 'var(--ink)', color: '#fff',
            display: 'grid', placeItems: 'center', fontSize: 22, fontWeight: 800,
            letterSpacing: '-1px', margin: '0 auto 12px',
          }}>ك</div>
          <div style={{ fontSize: 20, fontWeight: 800 }}>kārum</div>
          <div style={{ fontSize: 13, color: 'var(--ink-3)', marginTop: 2 }}>{AR.adminPanel}</div>
        </div>

        <div style={{
          background: 'var(--surface)', borderRadius: 'var(--radius-lg)',
          border: '1px solid var(--line)', padding: 24,
          boxShadow: 'var(--shadow-sm)',
        }}>
          {step === 'phone' ? (
            <form onSubmit={handleSend}>
              <div style={{ marginBottom: 16 }}>
                <label htmlFor="phone" style={{ fontSize: 14, fontWeight: 600, color: 'var(--ink-2)', display: 'block', marginBottom: 6 }}>
                  {AR.phone}
                </label>
                <input
                  id="phone" type="tel" autoComplete="tel-national"
                  value={phone}
                  onChange={(e) => setPhone(latinDigits(e.target.value))}
                  placeholder="07xxxxxxxxx"
                  dir="ltr"
                  required
                  style={{
                    width: '100%', height: 38, border: '1px solid var(--line)', borderRadius: 8,
                    padding: '0 12px', fontSize: 14, fontFamily: 'inherit',
                    background: 'var(--bg)', color: 'var(--ink)', boxSizing: 'border-box',
                    outline: 'none',
                  }}
                />
              </div>
              {error && <p style={{ fontSize: 12, color: 'var(--red)', marginBottom: 12 }}>{error}</p>}
              <button
                type="submit"
                disabled={sendOtp.isPending || !phone}
                style={{
                  width: '100%', height: 38, background: 'var(--ink)', color: '#fff',
                  border: 'none', borderRadius: 8, fontSize: 13.5, fontWeight: 700,
                  cursor: sendOtp.isPending ? 'not-allowed' : 'pointer',
                  opacity: sendOtp.isPending ? .6 : 1, fontFamily: 'inherit',
                }}
              >
                {sendOtp.isPending ? '…' : AR.sendOtp}
              </button>
            </form>
          ) : (
            <form onSubmit={handleVerify}>
              <p style={{ fontSize: 13, color: 'var(--ink-2)', marginBottom: 16 }}>
                {AR.otpSentTo} <span className="num" style={{ fontWeight: 700 }}>{phone}</span>
              </p>
              <div style={{ marginBottom: 16 }}>
                <label htmlFor="otp" style={{ fontSize: 14, fontWeight: 600, color: 'var(--ink-2)', display: 'block', marginBottom: 6 }}>
                  {AR.otpCode}
                </label>
                <input
                  ref={inputRef}
                  id="otp" type="text" autoComplete="one-time-code"
                  inputMode="numeric"
                  value={code}
                  onChange={(e) => setCode(latinDigits(e.target.value))}
                  placeholder="123456"
                  dir="ltr"
                  maxLength={6}
                  required
                  style={{
                    width: '100%', height: 38, border: '1px solid var(--line)', borderRadius: 8,
                    padding: '0 12px', fontSize: 18, fontFamily: 'var(--font-mono)',
                    background: 'var(--bg)', color: 'var(--ink)', boxSizing: 'border-box',
                    letterSpacing: 6, textAlign: 'center', outline: 'none',
                  }}
                />
              </div>
              {devCode && (
                <div style={{ marginBottom: 12, padding: '8px 12px', background: 'var(--amber-soft)', borderRadius: 8, display: 'flex', alignItems: 'center', gap: 8 }}>
                  <span style={{ fontSize: 11.5, color: 'var(--amber)', fontWeight: 600 }}>DEV</span>
                  <span className="num" style={{ fontSize: 20, fontWeight: 800, letterSpacing: 4, color: 'var(--ink)' }}>{devCode}</span>
                </div>
              )}
              {error && <p style={{ fontSize: 12, color: 'var(--red)', marginBottom: 12 }}>{error}</p>}
              <button
                type="submit"
                disabled={verifyOtp.isPending || code.length < 4}
                style={{
                  width: '100%', height: 38, background: 'var(--ink)', color: '#fff',
                  border: 'none', borderRadius: 8, fontSize: 13.5, fontWeight: 700,
                  cursor: verifyOtp.isPending ? 'not-allowed' : 'pointer',
                  opacity: verifyOtp.isPending ? .6 : 1, fontFamily: 'inherit',
                  marginBottom: 10,
                }}
              >
                {verifyOtp.isPending ? '…' : AR.login}
              </button>
              <button
                type="button"
                onClick={() => { setStep('phone'); setDevCode(''); setCode(''); setError('') }}
                style={{
                  width: '100%', height: 32, background: 'transparent', color: 'var(--ink-3)',
                  border: 'none', borderRadius: 8, fontSize: 14, cursor: 'pointer', fontFamily: 'inherit',
                }}
              >
                {AR.changePhone}
              </button>
            </form>
          )}
        </div>
      </div>
    </div>
  )
}
