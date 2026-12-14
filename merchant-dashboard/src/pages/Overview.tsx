import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { useOverview } from '../hooks/useOverview'
import { ROUTES } from '../constants/routes'
import { MerchantDesk, type Period } from './MerchantDesk'

export function Overview() {
  const [period, setPeriod] = useState<Period>('30d')
  const { data, isLoading, refetch, isError } = useOverview(period)
  const navigate = useNavigate()
  if (isLoading) return <p role="status">جارٍ تحميل ملخّص المتجر…</p>
  if (isError || !data)
    return (
      <p role="alert">
        تعذر تحميل ملخص المتجر. <button onClick={() => refetch()}>إعادة المحاولة</button>
      </p>
    )
  return (
    <MerchantDesk
      data={data}
      period={period}
      changePeriod={setPeriod}
      open={(target) => navigate(target === 'orders' ? ROUTES.ORDERS : ROUTES.INVENTORY)}
    />
  )
}
