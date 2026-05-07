import { BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, Legend } from 'recharts'
import type { SalesByDay } from '../../types'
import { formatIQDCompact } from '../../utils/money'

interface SalesChartProps {
  data: SalesByDay[]
}

export function SalesChart({ data }: SalesChartProps) {
  const formatted = data.map((d) => ({
    ...d,
    label: d.date.slice(8, 10),
  }))

  return (
    <div style={{ height: 240 }}>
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
            width={70}
          />
          <Tooltip
            formatter={(value) => [formatIQDCompact(Number(value)), '']}
            labelStyle={{ fontFamily: 'Cairo', color: 'var(--ink)' }}
            contentStyle={{
              background: 'var(--surface)',
              border: '1px solid var(--line)',
              borderRadius: 8,
              fontFamily: 'Cairo',
              fontSize: 12,
            }}
          />
          <Legend
            formatter={(value) => value === 'currentIQD' ? 'هذا الشهر' : 'الشهر السابق'}
            wrapperStyle={{ fontFamily: 'Cairo', fontSize: 12, paddingTop: 8 }}
          />
          <Bar dataKey="currentIQD" fill="var(--ink)" radius={[3, 3, 0, 0]} maxBarSize={10} />
          <Bar dataKey="previousIQD" fill="var(--brand)" radius={[3, 3, 0, 0]} maxBarSize={10} />
        </BarChart>
      </ResponsiveContainer>
    </div>
  )
}
