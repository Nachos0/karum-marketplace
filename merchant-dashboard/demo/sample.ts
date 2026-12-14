import type { OverviewData, OrderStatus } from '../src/types'
import type { Period } from '../src/pages/MerchantDesk'

const dayMs = 86400000
const end = Date.UTC(2026, 10, 30)
const daily = (offset: number) =>
  (120 + ((offset * 47 + 13) % 137) + ((offset * offset * 13) % 173) + (offset % 7 === 2 ? 119 : 0)) *
  1000
const states: OrderStatus[] = ['Pending', 'Preparing', 'Delivered', 'Delivered', 'Accepted']

export function sample(period: Period): OverviewData {
  const days = { '7d': 7, '30d': 30, '90d': 90, '1y': 365 }[period]
  const salesByDay = Array.from({ length: days }, (_, i) => {
    const offset = days - 1 - i
    return {
      date: new Date(end - dayMs * offset).toISOString().slice(0, 10),
      currentIQD: daily(offset),
      previousIQD: daily(offset + days),
    }
  })
  const total = salesByDay.reduce((sum, d) => sum + d.currentIQD, 0)
  const previous = salesByDay.reduce((sum, d) => sum + d.previousIQD, 0)
  const orders = days * 3 + 5
  const units = [32, 26, 19, 13, 10]
  return {
    merchantName: 'متجر النخيل',
    storeName: 'متجر النخيل',
    avatarInitials: 'ن',
    isVerified: false,
    kpis: {
      totalSalesIQD: total,
      totalSalesTrend: (100 * (total - previous)) / previous,
      totalOrders: orders,
      ordersTrend: 8,
      avgOrderValueIQD: Math.round((total + 341000) / orders),
      avgOrderTrend: -3,
      activeCustomers: Math.round(orders / 3),
      customersTrend: 5,
    },
    salesByDay,
    todoItems: {
      pendingOrdersCount: 3,
      oldestPendingMinutes: 14,
      lowStockCount: 2,
      lowStockNames: ['طحين', 'زيت دوار الشمس'],
      newReviewsCount: 0,
      avgRating: 0,
      scheduledPaymentIQD: 0,
      scheduledPaymentDate: null,
    },
    recentOrders: ['أسواق الندى', 'بقالة الخير', 'أسواق الربيع', 'متجر دجلة', 'أسواق الزهور'].map(
      (retailerName, i) => ({
        orderNumber: String(518 - i),
        retailerName,
        retailerInitials: retailerName[0],
        neighborhood: ['العشار', 'القرنة', 'الزبير', 'المعقل', 'القبلة'][i],
        productCount: 4 + i,
        status: states[i],
        totalIQD: [98000, 112000, 146000, 127000, 59000][i],
      }),
    ),
    topProducts: ['رز بسمتي', 'زيت دوار الشمس', 'شاي أسود', 'طحين', 'سكر'].map((nameAr, i) => ({
      nameAr,
      unitsSold: Math.round((units[i] * days) / 10),
      salesPercentage: units[i],
      totalSalesIQD: Math.round((total * units[i]) / 100),
    })),
  }
}
