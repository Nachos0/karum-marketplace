import { useState, useRef } from 'react'
import toast from 'react-hot-toast'
import client from '../../api/client'
import { EP } from '../../api/endpoints'
import { useQueryClient } from '@tanstack/react-query'

interface BulkResult {
  created: number
  updated: number
  errors: { row: number; message: string }[]
}

interface Props {
  onClose: () => void
}

export function BulkUploadZone({ onClose }: Props) {
  const qc = useQueryClient()
  const inputRef = useRef<HTMLInputElement>(null)
  const [file, setFile] = useState<File | null>(null)
  const [dragging, setDragging] = useState(false)
  const [uploading, setUploading] = useState(false)
  const [progress, setProgress] = useState(0)
  const [result, setResult] = useState<BulkResult | null>(null)
  const [errorsExpanded, setErrorsExpanded] = useState(false)

  const handleFile = (f: File) => {
    if (!f.name.endsWith('.xlsx')) { toast.error('الملف يجب أن يكون بصيغة .xlsx'); return }
    if (f.size > 10 * 1024 * 1024) { toast.error('حجم الملف أكبر من 10MB'); return }
    setFile(f)
    setResult(null)
  }

  const onDrop = (e: React.DragEvent) => {
    e.preventDefault(); setDragging(false)
    const f = e.dataTransfer.files[0]
    if (f) handleFile(f)
  }

  const downloadTemplate = () => {
    const token = localStorage.getItem('karum_token')
    const baseUrl = import.meta.env.VITE_API_URL ?? '/api'
    const a = document.createElement('a')
    a.href = `${baseUrl}${EP.PRODUCT_BULK_TEMPLATE}`
    if (token) {
      // fetch with auth then trigger download
      fetch(`${baseUrl}${EP.PRODUCT_BULK_TEMPLATE}`, { headers: { Authorization: `Bearer ${token}` } })
        .then((r) => r.blob())
        .then((blob) => {
          const url = URL.createObjectURL(blob)
          a.href = url
          a.download = 'كارم-قالب-المنتجات.xlsx'
          a.click()
          URL.revokeObjectURL(url)
        })
    } else {
      a.download = 'كارم-قالب-المنتجات.xlsx'
      a.click()
    }
  }

  const upload = async () => {
    if (!file) return
    setUploading(true)
    setProgress(0)
    try {
      const formData = new FormData()
      formData.append('file', file)
      const res = await client.post<{ success: boolean; data: BulkResult }>(EP.PRODUCT_BULK, formData, {
        headers: { 'Content-Type': 'multipart/form-data' },
        onUploadProgress: (e) => {
          if (e.total) setProgress(Math.round((e.loaded / e.total) * 100))
        },
      })
      setResult(res.data.data)
      qc.invalidateQueries({ queryKey: ['products'] })
      toast.success(`تم رفع الملف بنجاح`)
    } catch (err: unknown) {
      const msg = (err as { response?: { data?: { message?: string } } })?.response?.data?.message
      toast.error(msg || 'حدث خطأ أثناء الرفع')
    } finally {
      setUploading(false)
    }
  }

  return (
    <div style={{ border: '1px solid var(--line)', borderRadius: 12, padding: 20, background: 'var(--surface)' }}>
      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 16 }}>
        <div style={{ fontSize: 14, fontWeight: 700 }}>رفع Excel جماعي</div>
        <div style={{ display: 'flex', gap: 8 }}>
          <button
            onClick={downloadTemplate}
            style={{ display: 'inline-flex', alignItems: 'center', gap: 6, height: 32, padding: '0 12px', borderRadius: 8, fontSize: 12, fontWeight: 500, color: 'var(--brand)', border: '1.5px solid var(--brand)', background: 'var(--brand-soft)', cursor: 'pointer', fontFamily: 'inherit' }}
          >
            <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M21 15v4a2 2 0 01-2 2H5a2 2 0 01-2-2v-4M7 10l5 5 5-5M12 15V3" /></svg>
            تحميل القالب
          </button>
          <button onClick={onClose} style={{ background: 'none', border: 'none', cursor: 'pointer', color: 'var(--ink-3)', padding: 4 }}>
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2"><path d="M18 6L6 18M6 6l12 12" /></svg>
          </button>
        </div>
      </div>

      {/* Drop zone */}
      <div
        onDragOver={(e) => { e.preventDefault(); setDragging(true) }}
        onDragLeave={() => setDragging(false)}
        onDrop={onDrop}
        onClick={() => inputRef.current?.click()}
        style={{
          border: `2px dashed ${dragging ? 'var(--brand)' : 'var(--line)'}`,
          borderRadius: 10, padding: '28px 20px',
          display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', gap: 10,
          cursor: 'pointer', background: dragging ? 'var(--brand-soft)' : 'var(--surface-2)',
          transition: 'all .15s',
        }}
      >
        <svg width="32" height="32" viewBox="0 0 24 24" fill="none" stroke="var(--brand)" strokeWidth="1.6">
          <path d="M21 15v4a2 2 0 01-2 2H5a2 2 0 01-2-2v-4M17 8l-5-5-5 5M12 3v12" />
        </svg>
        {file ? (
          <div style={{ textAlign: 'center' }}>
            <div style={{ fontSize: 14, fontWeight: 600, color: 'var(--ink)' }}>{file.name}</div>
            <div style={{ fontSize: 12, color: 'var(--ink-3)', marginTop: 2 }}>{(file.size / 1024).toFixed(1)} KB</div>
          </div>
        ) : (
          <div style={{ textAlign: 'center' }}>
            <div style={{ fontSize: 14, fontWeight: 600, color: 'var(--ink)' }}>اسحب ملف Excel هنا أو اضغط للاختيار</div>
            <div style={{ fontSize: 12, color: 'var(--ink-3)', marginTop: 2 }}>يدعم .xlsx فقط · الحد الأقصى 10MB</div>
          </div>
        )}
        <input ref={inputRef} type="file" accept=".xlsx" style={{ display: 'none' }} onChange={(e) => { const f = e.target.files?.[0]; if (f) handleFile(f) }} />
      </div>

      {/* Progress bar */}
      {uploading && (
        <div style={{ marginTop: 14 }}>
          <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: 12, color: 'var(--ink-3)', marginBottom: 4 }}>
            <span>جاري الرفع…</span>
            <span>{progress}٪</span>
          </div>
          <div style={{ height: 6, background: 'var(--line)', borderRadius: 3, overflow: 'hidden' }}>
            <div style={{ height: '100%', width: `${progress}%`, background: 'var(--brand)', borderRadius: 3, transition: 'width .2s' }} />
          </div>
        </div>
      )}

      {/* Upload button */}
      {file && !result && (
        <button
          onClick={upload}
          disabled={uploading}
          style={{
            marginTop: 14, width: '100%', height: 40, borderRadius: 8, border: 'none',
            background: uploading ? 'var(--line)' : 'var(--brand)',
            color: '#fff', fontSize: 14, fontWeight: 600, cursor: uploading ? 'not-allowed' : 'pointer',
            fontFamily: 'inherit', display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 8,
          }}
        >
          {uploading ? 'جاري الرفع…' : 'رفع الملف'}
        </button>
      )}

      {/* Results */}
      {result && (
        <div style={{ marginTop: 16, display: 'flex', flexDirection: 'column', gap: 10 }}>
          <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap' }}>
            <div style={{ flex: 1, minWidth: 120, padding: '12px 14px', background: '#DCFCE7', borderRadius: 8, border: '1px solid #86EFAC' }}>
              <div style={{ fontSize: 11, color: '#166534', fontWeight: 600 }}>✅ تم الإضافة</div>
              <div style={{ fontSize: 22, fontWeight: 700, color: '#166534', marginTop: 2 }}>{result.created}</div>
              <div style={{ fontSize: 11, color: '#166534' }}>منتج جديد</div>
            </div>
            <div style={{ flex: 1, minWidth: 120, padding: '12px 14px', background: '#EFF6FF', borderRadius: 8, border: '1px solid #93C5FD' }}>
              <div style={{ fontSize: 11, color: '#1D4ED8', fontWeight: 600 }}>🔄 تم التحديث</div>
              <div style={{ fontSize: 22, fontWeight: 700, color: '#1D4ED8', marginTop: 2 }}>{result.updated}</div>
              <div style={{ fontSize: 11, color: '#1D4ED8' }}>منتج موجود</div>
            </div>
            {result.errors.length > 0 && (
              <div style={{ flex: 1, minWidth: 120, padding: '12px 14px', background: '#FEE2E2', borderRadius: 8, border: '1px solid #FCA5A5' }}>
                <div style={{ fontSize: 11, color: '#991B1B', fontWeight: 600 }}>❌ أخطاء</div>
                <div style={{ fontSize: 22, fontWeight: 700, color: '#991B1B', marginTop: 2 }}>{result.errors.length}</div>
                <div style={{ fontSize: 11, color: '#991B1B' }}>صف</div>
              </div>
            )}
          </div>

          {result.errors.length > 0 && (
            <div style={{ border: '1px solid var(--line)', borderRadius: 8, overflow: 'hidden' }}>
              <button
                onClick={() => setErrorsExpanded((v) => !v)}
                style={{ width: '100%', padding: '10px 14px', background: 'var(--surface-2)', border: 'none', cursor: 'pointer', fontSize: 13, fontWeight: 600, color: 'var(--ink-2)', fontFamily: 'inherit', textAlign: 'start', display: 'flex', justifyContent: 'space-between' }}
              >
                <span>تفاصيل الأخطاء ({result.errors.length})</span>
                <span>{errorsExpanded ? '▲' : '▼'}</span>
              </button>
              {errorsExpanded && (
                <div style={{ maxHeight: 200, overflowY: 'auto' }}>
                  {result.errors.map((e, i) => (
                    <div key={i} style={{ padding: '8px 14px', borderTop: '1px solid var(--line-2)', fontSize: 12, display: 'flex', gap: 10, color: 'var(--ink-2)' }}>
                      <span style={{ color: 'var(--red)', fontWeight: 600, flexShrink: 0 }}>الصف {e.row}</span>
                      <span>{e.message}</span>
                    </div>
                  ))}
                </div>
              )}
            </div>
          )}

          <button
            onClick={() => { setFile(null); setResult(null) }}
            style={{ height: 36, borderRadius: 8, border: '1px solid var(--line)', background: 'var(--surface)', cursor: 'pointer', fontSize: 13, fontFamily: 'inherit', color: 'var(--ink-2)' }}
          >
            رفع ملف آخر
          </button>
        </div>
      )}
    </div>
  )
}
