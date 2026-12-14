import { useState } from 'react'
import type { OverviewData, SalesByDay, OrderStatus } from '../types'
import { formatIQD } from '../utils/money'
import './desk.css'

export const periods = { '7d': '٧ أيام', '30d': '٣٠ يوماً', '90d': '٩٠ يوماً', '1y': 'سنة' }
export type Period = keyof typeof periods
const states: Record<OrderStatus, string> = {
  Pending: 'بانتظار التأكيد',
  Accepted: 'مقبول',
  Preparing: 'قيد التحضير',
  OutForDelivery: 'في الطريق',
  Delivered: 'تم التسليم',
  Disputed: 'قيد المراجعة',
  Cancelled: 'ملغي',
}
const number = (n: number) => n.toLocaleString('ar-IQ', { maximumFractionDigits: 1 })
const date = (value: string) =>
  new Date(value.slice(0, 10) + 'T12:00:00Z').toLocaleDateString('ar-IQ', {
    day: 'numeric',
    month: 'short',
    timeZone: 'UTC',
  })

function Sales({ rows }: { rows: SalesByDay[] }) {
  const [day, setDay] = useState<number | null>(null)
  const [compare, setCompare] = useState(true)
  if (!rows.length) return <p>لا توجد مبيعات مكتملة خلال هذه الفترة.</p>
  const index = Math.min(day ?? rows.length - 1, rows.length - 1)
  const selected = rows[index]
  const max = Math.max(1, ...rows.flatMap((d) => [d.currentIQD, compare ? d.previousIQD : 0]))
  const dates = rows.map((row) => Date.parse(row.date))
  const span = dates[dates.length - 1] - dates[0]
  const x = (i: number) => (span ? ((dates[i] - dates[0]) * 600) / span : 300)
  const y = (v: number) => 149 - (v / max) * 136
  const path = (key: 'currentIQD' | 'previousIQD') =>
    rows.map((r, i) => x(i) + ',' + y(r[key])).join(' ')
  return (
    <>
      <div className="desk-heading">
        <h2>المبيعات المكتملة</h2>
        <label>
          <input type="checkbox" checked={compare} onChange={(e) => setCompare(e.target.checked)} />{' '}
          مقارنة بالفترة السابقة
        </label>
      </div>
      <div className="desk-readout" aria-live="polite">
        <span>{date(selected.date)}</span>
        <b>{formatIQD(selected.currentIQD)}</b>
        {compare && <span>السابق {formatIQD(selected.previousIQD)}</span>}
      </div>
      <div className="desk-plot" dir="ltr">
        <svg viewBox="0 0 600 160" preserveAspectRatio="none" aria-hidden="true">
          {[13, 47, 81, 115, 149].map((n) => (
            <line key={n} x1="0" x2="600" y1={n} y2={n} stroke="#deded8" />
          ))}
          {compare && (
            <polyline
              points={path('previousIQD')}
              stroke="#888e89"
              strokeDasharray="5 5"
              strokeWidth="2"
              fill="none"
            />
          )}
          <polyline
            points={path('currentIQD')}
            stroke="currentColor"
            strokeWidth="3"
            fill="none"
            strokeLinejoin="round"
          />
          <line x1={x(index)} x2={x(index)} y1="0" y2="150" stroke="currentColor" opacity=".4" />
          <circle cx={x(index)} cy={y(selected.currentIQD)} r="5" fill="currentColor" />
        </svg>
        <input
          type="range"
          aria-label="يوم المبيعات"
          aria-valuetext={date(selected.date) + ' ' + formatIQD(selected.currentIQD)}
          min="0"
          max={rows.length - 1}
          value={index}
          onChange={(e) => setDay(Number(e.target.value))}
          onPointerMove={(e) => {
            if (e.pointerType === 'mouse') {
              const rect = e.currentTarget.getBoundingClientRect()
              const pointer = ((e.clientX - rect.left) / rect.width) * 600
              setDay(
                rows.reduce(
                  (best, _, i) => (Math.abs(x(i) - pointer) < Math.abs(x(best) - pointer) ? i : best),
                  0,
                ),
              )
            }
          }}
        />
        <div>
          <span>{date(rows[0].date)}</span>
          <span>أعلى قيمة {formatIQD(max)}</span>
          <span>{date(rows[rows.length - 1].date)}</span>
        </div>
      </div>
      <details>
        <summary>المبيعات حسب اليوم</summary>
        <div className="desk-days">
          <table>
            <thead>
              <tr>
                <th>التاريخ</th>
                <th>المبيعات</th>
                {compare && <th>الفترة السابقة</th>}
              </tr>
            </thead>
            <tbody>
              {rows.map((row) => (
                <tr key={row.date}>
                  <td>{row.date}</td>
                  <td>{formatIQD(row.currentIQD)}</td>
                  {compare && <td>{formatIQD(row.previousIQD)}</td>}
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </details>
    </>
  )
}

type Props = {
  data: OverviewData
  period: Period
  changePeriod: (value: Period) => void
  open?: (target: 'orders' | 'inventory') => void
}
export function MerchantDesk({ data, period, changePeriod, open }: Props) {
  const [filter, setFilter] = useState('all')
  const { kpis: k, todoItems: todo } = data
  const orders = data.recentOrders.filter((o) => filter === 'all' || o.status === filter)
  const metrics = [
    ['المبيعات المكتملة', formatIQD(k.totalSalesIQD), k.totalSalesTrend],
    ['الطلبات', number(k.totalOrders), k.ordersTrend],
    ['متوسط الطلب', formatIQD(k.avgOrderValueIQD), k.avgOrderTrend],
    ['العملاء', number(k.activeCustomers), k.customersTrend],
  ] as const
  return (
    <div className="desk">
      <div className="desk-heading">
        <h1>{data.storeName || 'ملخّص المتجر'}</h1>
        <div className="desk-period" role="group" aria-label="فترة التقرير">
          {(Object.keys(periods) as Period[]).map((p) => (
            <button
              key={p}
              aria-pressed={period === p}
              onClick={() => {
                setFilter('all')
                changePeriod(p)
              }}
            >
              {periods[p]}
            </button>
          ))}
        </div>
      </div>
      <dl className="desk-numbers">
        {metrics.map(([label, value, trend]) => (
          <div key={label}>
            <dt>{label}</dt>
            <dd>{value}</dd>
            <dd className="desk-change">
              {trend !== 0 && (
                <>
                  <bdi dir="ltr">
                    {trend > 0 ? '+' : '−'}
                    {number(Math.abs(trend))}%
                  </bdi>{' '}
                  عن الفترة السابقة
                </>
              )}
            </dd>
          </div>
        ))}
      </dl>
      <div className="desk-columns">
        <section>
          <Sales key={period} rows={data.salesByDay} />
        </section>
        <section>
          <h2>للمتابعة الآن</h2>
          <div className="desk-note">
            <strong>{number(todo.pendingOrdersCount)} طلبات بانتظار التأكيد</strong>
            {todo.pendingOrdersCount > 0 && (
              <p>أقدم طلب منذ {number(todo.oldestPendingMinutes)} دقيقة</p>
            )}
            {open && <button onClick={() => open('orders')}>فتح الطلبات ←</button>}
          </div>
          <div className="desk-note">
            <strong>مخزون منخفض ({number(todo.lowStockCount)})</strong>
            <p>{todo.lowStockNames.join('، ') || 'لا توجد منتجات قاربت على النفاد.'}</p>
            {open && <button onClick={() => open('inventory')}>فتح المخزون ←</button>}
          </div>
          {todo.newReviewsCount > 0 && (
            <p>
              تقييمات جديدة {number(todo.newReviewsCount)} · المعدل {number(todo.avgRating)}
            </p>
          )}
          {todo.scheduledPaymentIQD > 0 && (
            <p>
              دفعة مجدولة {formatIQD(todo.scheduledPaymentIQD)}{' '}
              {todo.scheduledPaymentDate && date(todo.scheduledPaymentDate)}
            </p>
          )}
        </section>
        <section id="recent">
          <div className="desk-heading">
            <h2>آخر الطلبات</h2>
            <select
              aria-label="تصفية آخر الطلبات"
              value={filter}
              onChange={(e) => setFilter(e.target.value)}
            >
              <option value="all">كل الحالات</option>
              {Object.entries(states).map(([key, label]) => (
                <option key={key} value={key}>
                  {label}
                </option>
              ))}
            </select>
          </div>
          {orders.length ? (
            <div className="desk-orders">
              <table>
                <thead>
                  <tr>
                    <th>الطلب</th>
                    <th>المحل</th>
                    <th>الحالة</th>
                    <th>الإجمالي</th>
                  </tr>
                </thead>
                <tbody>
                  {orders.map((o) => (
                    <tr key={o.orderNumber}>
                      <td>
                        <bdi dir="ltr">{o.orderNumber}</bdi>
                      </td>
                      <td>
                        {o.retailerName}
                        <small>
                          {o.neighborhood &&
                            (/^\d+$/.test(o.neighborhood) ? 'منطقة ' + o.neighborhood : o.neighborhood) +
                              ' · '}
                          {number(o.productCount)} أصناف
                        </small>
                      </td>
                      <td>{states[o.status] || o.status}</td>
                      <td>{formatIQD(o.totalIQD)}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          ) : (
            <p role="status">لا توجد طلبات بهذه الحالة ضمن آخر الطلبات.</p>
          )}
        </section>
        <section>
          <h2>الأكثر مبيعاً</h2>
          {data.topProducts.length ? (
            data.topProducts.map((p, i) => (
              <div className="desk-item" key={i}>
                <span>
                  {p.nameAr}
                  <small>
                    {number(p.unitsSold)} وحدة · {number(p.salesPercentage)}٪ من قائمة الأكثر مبيعاً
                  </small>
                </span>
                <b>{formatIQD(p.totalSalesIQD)}</b>
              </div>
            ))
          ) : (
            <p>لا توجد أصناف في هذه الفترة.</p>
          )}
        </section>
      </div>
    </div>
  )
}
