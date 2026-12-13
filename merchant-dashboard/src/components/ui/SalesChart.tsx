import { BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer } from 'recharts'
import type { SalesByDay } from '../../types'
import { formatIQDCompact } from '../../utils/money'

interface SalesChartProps {
  data: SalesByDay[]
}

export function SalesChart({ data }: SalesChartProps) {
  const formatted = data.map((d) => ({
    ...d,
    label: d.date.slice(5, 10).replace('-', '/'),
  }))

  return (
    <div dir="ltr" style={{ height: 205 }}>
      <ResponsiveContainer width="100%" height="100%">
        <BarChart data={formatted} margin={{ top: 4, right: 4, left: 0, bottom: 0 }} barGap={2}>
          <CartesianGrid strokeDasharray="3 3" stroke="var(--line-2)" vertical={false} />
          <XAxis
            dataKey="label"
            tick={{ fontSize: 10.5, fill: 'var(--ink-4)', fontFamily: 'Cairo' }}
            axisLine={false}
            tickLine={false}
          />
          <YAxis
            tick={{ fontSize: 10.5, fill: 'var(--ink-4)', fontFamily: 'Cairo' }}
            axisLine={false}
            tickLine={false}
            tickFormatter={(v) => formatIQDCompact(v)}
            width={65}
          />
          <Tooltip
            formatter={(value, key) => [formatIQDCompact(Number(value)), key === 'currentIQD' ? 'الفترة الحالية' : 'الفترة السابقة']}
            labelStyle={{ fontFamily: 'Cairo', color: 'var(--ink)' }}
            contentStyle={{
              background: 'var(--surface)',
              border: '1px solid var(--line)',
              borderRadius: 8,
              fontFamily: 'Cairo',
              direction: 'rtl',
              fontSize: 12,
            }}
          />

          <Bar dataKey="currentIQD" fill="var(--sales)" radius={[1, 1, 0, 0]} maxBarSize={10} />
          <Bar dataKey="previousIQD" fill="var(--comparison)" radius={[1, 1, 0, 0]} maxBarSize={10} />
        </BarChart>
      </ResponsiveContainer>
    </div>
  )
}
