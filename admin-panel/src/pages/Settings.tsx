import { useState, useEffect } from 'react'
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query'
import client from '../api/client'
import { EP } from '../api/endpoints'
import { AR } from '../constants/arabic'
import { can } from '../hooks/usePermissions'
import { TopBar } from '../components/layout/TopBar'
import { Card, CardHeader, CardTitle, CardBody } from '../components/ui/Card'
import { Button } from '../components/ui/Button'
import type { ApiResponse, PlatformSettings } from '../types'
import toast from 'react-hot-toast'
import { useFontSize } from '../hooks/useFontSize'

function useSettings() {
  return useQuery({
    queryKey: ['platform-settings'],
    queryFn: () => client.get<ApiResponse<PlatformSettings>>(EP.PLATFORM_SETTINGS).then(r => r.data.data),
    staleTime: 60_000,
  })
}

function useSaveSettings() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (data: Partial<PlatformSettings>) => client.patch(EP.PLATFORM_SETTINGS, data).then(r => r.data),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['platform-settings'] }),
  })
}

export default function Settings() {
  const { data: settings, isLoading } = useSettings()
  const saveMut = useSaveSettings()
  const { zoom: fontSize, change: changeFont, sizes: fontSizes } = useFontSize()

  const [commissionRate, setCommissionRate]   = useState('')
  const [minOrder, setMinOrder]               = useState('')
  const [maintenance, setMaintenance]         = useState(false)

  useEffect(() => {
    if (settings) {
      setCommissionRate(String(settings.commissionRate))
      setMinOrder(String(settings.minOrderIQD))
      setMaintenance(settings.maintenanceMode)
    }
  }, [settings])

  async function handleSave() {
    try {
      await saveMut.mutateAsync({
        commissionRate: Number(commissionRate),
        minOrderIQD: Number(minOrder),
        maintenanceMode: maintenance,
      })
      toast.success(AR.settingsSaved)
    } catch { toast.error(AR.errorGeneric) }
  }

  return (
    <>
      <TopBar title={AR.settings} />

      <div style={{ padding: 24, display: 'flex', flexDirection: 'column', gap: 20, maxWidth: 880 }}>
        <Card>
          <CardHeader><CardTitle>إعدادات المنصة</CardTitle></CardHeader>
          <CardBody>
            {isLoading ? (
              <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
                {[1,2,3].map(i => <div key={i} style={{ height: 40, borderRadius: 8, background: 'var(--surface-2)', animation: 'skeleton 1.4s ease infinite' }} />)}
              </div>
            ) : (
              <div>
                <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(260px, 1fr))', gap: 14 }}>
                  <MetricBox
                    label={AR.commissionRate}
                    value={`${Number(commissionRate || 0).toFixed(1)}%`}
                    hint="نسبة اقتطاع المنصة من الطلبات المكتملة"
                  />
                  <MetricBox
                    label={AR.minOrder}
                    value={`${Number(minOrder || 0).toLocaleString('ar-IQ')} د.ع`}
                    hint="الحد الأدنى الافتراضي عند تفعيل سياسات عامة"
                  />
                  <MetricBox
                    label={AR.maintenanceMode}
                    value={maintenance ? 'مفعّل' : 'متوقف'}
                    hint={maintenance ? AR.maintenanceWarning : 'المنصة متاحة حالياً'}
                    danger={maintenance}
                  />
                </div>

                <div style={{ marginTop: 18, display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 14 }}>
                  <Field label={`${AR.commissionRate} (%)`}>
                    <input type="number" value={commissionRate} onChange={e => setCommissionRate(e.target.value)}
                      min="0" max="100" step="0.1" dir="ltr"
                      style={inputStyle} />
                  </Field>

                  <Field label={`${AR.minOrder} (د.ع)`}>
                    <input type="number" value={minOrder} onChange={e => setMinOrder(e.target.value)}
                      min="0" step="1000" dir="ltr"
                      style={inputStyle} />
                  </Field>
                </div>

                <div style={{ marginTop: 14 }}>
                  <Field label={AR.maintenanceMode}>
                    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 12, padding: '10px 12px', border: '1px solid var(--line)', borderRadius: 10 }}>
                      <div>
                        <div style={{ fontSize: 13, fontWeight: 700 }}>{maintenance ? 'وضع الصيانة مفعّل' : 'وضع الصيانة متوقف'}</div>
                        <div style={{ fontSize: 11.5, color: 'var(--ink-3)' }}>
                          {maintenance ? AR.maintenanceWarning : 'لن يتأثر المستخدمون حالياً.'}
                        </div>
                      </div>
                      <button
                        onClick={() => setMaintenance(v => !v)}
                        style={{
                          width: 44, height: 24, borderRadius: 12, border: 'none', cursor: 'pointer',
                          background: maintenance ? 'var(--red)' : 'var(--surface-2)',
                          position: 'relative', transition: 'background .2s', flexShrink: 0,
                        }}
                      >
                        <span style={{
                          position: 'absolute', top: 3, width: 18, height: 18, borderRadius: '50%',
                          background: '#fff', transition: 'left .2s',
                          left: maintenance ? 23 : 3,
                        }} />
                      </button>
                    </div>
                  </Field>
                </div>

                {can('settings.edit') && (
                  <div style={{ paddingTop: 12 }}>
                    <Button variant="primary" onClick={handleSave} disabled={saveMut.isPending}>
                      {saveMut.isPending ? '…' : AR.saveSettings}
                    </Button>
                  </div>
                )}
              </div>
            )}
          </CardBody>
        </Card>

        {/* Display */}
        <Card>
          <CardHeader><CardTitle>العرض</CardTitle></CardHeader>
          <CardBody>
            <Field label="حجم الخط">
              <div style={{ display: 'flex', gap: 8 }}>
                {fontSizes.map(s => (
                  <button key={s.value} onClick={() => changeFont(s.value)}
                    style={{ height: 34, padding: '0 16px', borderRadius: 8, border: 'none', cursor: 'pointer', fontFamily: 'inherit',
                      fontSize: 13, fontWeight: 600,
                      background: fontSize === s.value ? 'var(--ink)' : 'var(--surface-2)',
                      color: fontSize === s.value ? '#fff' : 'var(--ink-2)',
                    }}>
                    {s.label}
                  </button>
                ))}
              </div>
            </Field>
          </CardBody>
        </Card>
      </div>
    </>
  )
}

function MetricBox({ label, value, hint, danger }: { label: string; value: string; hint: string; danger?: boolean }) {
  return (
    <div style={{ border: `1px solid ${danger ? 'rgba(214,62,62,.35)' : 'var(--line)'}`, background: danger ? 'rgba(214,62,62,.06)' : 'var(--surface)', borderRadius: 12, padding: 12 }}>
      <div style={{ fontSize: 11, color: 'var(--ink-3)', marginBottom: 6 }}>{label}</div>
      <div style={{ fontSize: 18, fontWeight: 800, color: danger ? 'var(--red)' : 'var(--ink)' }}>{value}</div>
      <div style={{ fontSize: 11.5, color: danger ? 'var(--red)' : 'var(--ink-3)', marginTop: 3 }}>{hint}</div>
    </div>
  )
}

const inputStyle: React.CSSProperties = {
  width: '100%', height: 36, border: '1px solid var(--line)', borderRadius: 8,
  padding: '0 12px', fontSize: 14, fontFamily: 'var(--font-mono)',
  background: 'var(--bg)', color: 'var(--ink)', outline: 'none', boxSizing: 'border-box',
}

function Field({ label, children }: { label: string; children: React.ReactNode }) {
  return (
    <div>
      <label style={{ fontSize: 12.5, fontWeight: 600, color: 'var(--ink-2)', display: 'block', marginBottom: 6 }}>{label}</label>
      {children}
    </div>
  )
}
