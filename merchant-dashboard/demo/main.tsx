import { useState } from 'react'
import { createRoot } from 'react-dom/client'
import { MerchantDesk, type Period } from '../src/pages/MerchantDesk'
import { sample } from './sample'

function Preview() {
  const [period, setPeriod] = useState<Period>('30d')
  return (
    <>
      <header>
        <strong>كارم</strong>
        <span>لوحة التاجر · بيانات تجريبية</span>
        <a href="https://github.com/Nachos0/karum-marketplace">GitHub ↗</a>
      </header>
      <main>
        <MerchantDesk data={sample(period)} period={period} changePeriod={setPeriod} />
      </main>
      <footer>
        الأرقام وأسماء المحلات في هذا العرض افتراضية. آخر يوم في التقرير هو ٣٠ تشرين الثاني ٢٠٢٦.
      </footer>
    </>
  )
}
createRoot(document.getElementById('root')!).render(<Preview />)
