/**
 * Waybill Analytics Utility
 *
 * Pre-processes waybill data to provide structured analytics and summaries
 * This reduces token usage and makes it easier for Claude to present insights
 *
 * 🎓 TEACHING: Why pre-process data for LLMs?
 * - Saves tokens: LLM doesn't need to calculate totals
 * - Faster responses: No thinking time for math
 * - More accurate: Calculations done in code, not by AI
 * - Better UX: Claude can focus on insights, not data processing
 */

import type { Waybill } from '../types/waybill.types.js';

/**
 * Summary statistics for a period
 */
export interface WaybillPeriodSummary {
  // Date range
  startDate: string;
  endDate: string;
  totalDays: number;

  // Overall totals
  totalWaybills: number;
  totalAmount: number;
  averageAmount: number;

  // VAT Calculation
  vat: {
    totalSales: number;           // Total sales (type 2)
    totalPurchases: number;        // Total purchases (type 1 - imports)
    netAmount: number;             // Sales - Purchases
    baseAmount: number;            // Net / 1.18 (amount without VAT)
    vatAmount: number;             // Base * 0.18 (18% VAT to pay)
    effectiveRate: number;         // Actual VAT rate as percentage
  };

  // By status
  statusBreakdown: {
    status: number;
    statusName: string;
    count: number;
    totalAmount: number;
  }[];

  // By type
  typeBreakdown: {
    type: number;
    typeName: string;
    count: number;
    totalAmount: number;
  }[];

  // By buyer
  topBuyers: {
    tin: string;
    name: string;
    waybillCount: number;
    totalAmount: number;
  }[];

  // By driver
  driverStats: {
    tin: string;
    name: string;
    deliveryCount: number;
    totalAmount: number;
  }[];

  // By car
  vehicleStats: {
    carNumber: string;
    deliveryCount: number;
    totalAmount: number;
  }[];

  // Daily breakdown
  dailyStats: {
    date: string;
    count: number;
    totalAmount: number;
  }[];
}

/**
 * Status code to name mapping
 */
const STATUS_NAMES: Record<number, string> = {
  0: 'Draft',
  1: 'Sent',
  2: 'Closed',
  3: 'Confirmed',
  4: 'Rejected',
  8: 'Transporter',
};

/**
 * Waybill type to name mapping
 */
const TYPE_NAMES: Record<number, string> = {
  1: 'Import',
  2: 'Sale',
  3: 'Return',
  4: 'Transfer',
  5: 'Production',
  6: 'Sub-waybill',
  7: 'Activation',
  8: 'Transporter',
  9: 'Loss',
  10: 'Other',
};

/**
 * Analyze waybills and generate comprehensive analytics
 */
export function analyzeWaybills(
  waybills: Waybill[],
  startDate: string,
  endDate: string
): WaybillPeriodSummary {
  // Calculate date range
  const start = new Date(startDate);
  const end = new Date(endDate);
  const totalDays = Math.ceil((end.getTime() - start.getTime()) / (1000 * 60 * 60 * 24)) + 1;

  // Overall totals
  const totalWaybills = waybills.length;
  const totalAmount = waybills.reduce((sum, wb) => sum + (wb.FULL_AMOUNT || 0), 0);
  const averageAmount = totalWaybills > 0 ? totalAmount / totalWaybills : 0;

  // VAT Calculation
  // Sales (type 2) vs Purchases (type 1 - import)
  const totalSales = waybills
    .filter((wb) => wb.TYPE === 2) // Sale waybills
    .reduce((sum, wb) => sum + (wb.FULL_AMOUNT || 0), 0);

  const totalPurchases = waybills
    .filter((wb) => wb.TYPE === 1) // Import waybills
    .reduce((sum, wb) => sum + (wb.FULL_AMOUNT || 0), 0);

  const netAmount = totalSales - totalPurchases;

  // VAT formula: (Sales - Purchases) / 1.18 * 0.18
  const baseAmount = netAmount / 1.18; // Amount without VAT
  const vatAmount = baseAmount * 0.18;  // 18% VAT
  const effectiveRate = totalAmount > 0 ? (vatAmount / totalAmount) * 100 : 0;

  const vat = {
    totalSales,
    totalPurchases,
    netAmount,
    baseAmount,
    vatAmount,
    effectiveRate,
  };

  // Status breakdown
  const statusMap = new Map<number, { count: number; amount: number }>();
  waybills.forEach((wb) => {
    const status = wb.STATUS;
    const current = statusMap.get(status) || { count: 0, amount: 0 };
    current.count++;
    current.amount += wb.FULL_AMOUNT || 0;
    statusMap.set(status, current);
  });

  const statusBreakdown = Array.from(statusMap.entries())
    .map(([status, data]) => ({
      status,
      statusName: STATUS_NAMES[status] || `Unknown (${status})`,
      count: data.count,
      totalAmount: data.amount,
    }))
    .sort((a, b) => b.count - a.count);

  // Type breakdown
  const typeMap = new Map<number, { count: number; amount: number }>();
  waybills.forEach((wb) => {
    const type = wb.TYPE;
    const current = typeMap.get(type) || { count: 0, amount: 0 };
    current.count++;
    current.amount += wb.FULL_AMOUNT || 0;
    typeMap.set(type, current);
  });

  const typeBreakdown = Array.from(typeMap.entries())
    .map(([type, data]) => ({
      type,
      typeName: TYPE_NAMES[type] || `Type ${type}`,
      count: data.count,
      totalAmount: data.amount,
    }))
    .sort((a, b) => b.count - a.count);

  // Buyer stats
  const buyerMap = new Map<string, { name: string; count: number; amount: number }>();
  waybills.forEach((wb) => {
    const tin = wb.BUYER_TIN;
    const name = wb.BUYER_NAME || 'Unknown';
    const current = buyerMap.get(tin) || { name, count: 0, amount: 0 };
    current.count++;
    current.amount += wb.FULL_AMOUNT || 0;
    buyerMap.set(tin, current);
  });

  const topBuyers = Array.from(buyerMap.entries())
    .map(([tin, data]) => ({
      tin,
      name: data.name,
      waybillCount: data.count,
      totalAmount: data.amount,
    }))
    .sort((a, b) => b.totalAmount - a.totalAmount)
    .slice(0, 10); // Top 10 buyers

  // Driver stats
  const driverMap = new Map<string, { name: string; count: number; amount: number }>();
  waybills.forEach((wb) => {
    if (wb.DRIVER_TIN) {
      const tin = wb.DRIVER_TIN;
      const name = wb.DRIVER_NAME || 'Unknown';
      const current = driverMap.get(tin) || { name, count: 0, amount: 0 };
      current.count++;
      current.amount += wb.FULL_AMOUNT || 0;
      driverMap.set(tin, current);
    }
  });

  const driverStats = Array.from(driverMap.entries())
    .map(([tin, data]) => ({
      tin,
      name: data.name,
      deliveryCount: data.count,
      totalAmount: data.amount,
    }))
    .sort((a, b) => b.deliveryCount - a.deliveryCount);

  // Vehicle stats
  const vehicleMap = new Map<string, { count: number; amount: number }>();
  waybills.forEach((wb) => {
    if (wb.CAR_NUMBER) {
      const car = wb.CAR_NUMBER;
      const current = vehicleMap.get(car) || { count: 0, amount: 0 };
      current.count++;
      current.amount += wb.FULL_AMOUNT || 0;
      vehicleMap.set(car, current);
    }
  });

  const vehicleStats = Array.from(vehicleMap.entries())
    .map(([carNumber, data]) => ({
      carNumber,
      deliveryCount: data.count,
      totalAmount: data.amount,
    }))
    .sort((a, b) => b.deliveryCount - a.deliveryCount);

  // Daily stats
  const dailyMap = new Map<string, { count: number; amount: number }>();
  waybills.forEach((wb) => {
    const dateStr = wb.CREATE_DATE || wb.BEGIN_DATE;
    if (dateStr) {
      const date = dateStr.substring(0, 10); // Extract YYYY-MM-DD
      const current = dailyMap.get(date) || { count: 0, amount: 0 };
      current.count++;
      current.amount += wb.FULL_AMOUNT || 0;
      dailyMap.set(date, current);
    }
  });

  const dailyStats = Array.from(dailyMap.entries())
    .map(([date, data]) => ({
      date,
      count: data.count,
      totalAmount: data.amount,
    }))
    .sort((a, b) => a.date.localeCompare(b.date));

  return {
    startDate,
    endDate,
    totalDays,
    totalWaybills,
    totalAmount,
    averageAmount,
    vat,
    statusBreakdown,
    typeBreakdown,
    topBuyers,
    driverStats,
    vehicleStats,
    dailyStats,
  };
}

/**
 * Format analytics as human-readable text for Claude
 */
export function formatAnalytics(summary: WaybillPeriodSummary): string {
  const lines: string[] = [];

  // Header
  lines.push(`📊 WAYBILL ANALYTICS: ${summary.startDate} to ${summary.endDate}`);
  lines.push(`Period: ${summary.totalDays} day(s)`);
  lines.push('');

  // Overall Summary
  lines.push('═══════════════════════════════════════════════════════');
  lines.push('📈 OVERALL SUMMARY');
  lines.push('═══════════════════════════════════════════════════════');
  lines.push(`Total Waybills: ${summary.totalWaybills}`);
  lines.push(`Total Amount: ₾${summary.totalAmount.toFixed(2)}`);
  lines.push(`Average Amount: ₾${summary.averageAmount.toFixed(2)}`);
  lines.push('');

  // VAT Summary
  lines.push('───────────────────────────────────────────────────────');
  lines.push('💰 VAT CALCULATION (18%)');
  lines.push('───────────────────────────────────────────────────────');
  lines.push(`Total Sales:      ₾${summary.vat.totalSales.toFixed(2)}`);
  lines.push(`Total Purchases:  ₾${summary.vat.totalPurchases.toFixed(2)}`);
  lines.push(`Net Amount:       ₾${summary.vat.netAmount.toFixed(2)} (Sales - Purchases)`);
  lines.push('');
  lines.push(`Formula: (Net Amount / 1.18) × 0.18`);
  lines.push(`Base Amount:      ₾${summary.vat.baseAmount.toFixed(2)} (without VAT)`);
  lines.push(`VAT to Pay:       ₾${summary.vat.vatAmount.toFixed(2)} ⬅ 18% VAT`);
  lines.push(`Effective Rate:   ${summary.vat.effectiveRate.toFixed(2)}% of total`);
  lines.push('');

  // Status Breakdown
  if (summary.statusBreakdown.length > 0) {
    lines.push('───────────────────────────────────────────────────────');
    lines.push('📋 BY STATUS');
    lines.push('───────────────────────────────────────────────────────');
    summary.statusBreakdown.forEach((s) => {
      lines.push(
        `${s.statusName.padEnd(15)} ${String(s.count).padStart(4)} waybills  ₾${s.totalAmount.toFixed(2)}`
      );
    });
    lines.push('');
  }

  // Type Breakdown
  if (summary.typeBreakdown.length > 0) {
    lines.push('───────────────────────────────────────────────────────');
    lines.push('📦 BY TYPE');
    lines.push('───────────────────────────────────────────────────────');
    summary.typeBreakdown.forEach((t) => {
      lines.push(
        `${t.typeName.padEnd(15)} ${String(t.count).padStart(4)} waybills  ₾${t.totalAmount.toFixed(2)}`
      );
    });
    lines.push('');
  }

  // Top Buyers
  if (summary.topBuyers.length > 0) {
    lines.push('───────────────────────────────────────────────────────');
    lines.push('🏢 TOP BUYERS (by amount)');
    lines.push('───────────────────────────────────────────────────────');
    summary.topBuyers.slice(0, 5).forEach((buyer, idx) => {
      lines.push(
        `${idx + 1}. ${buyer.name} (${buyer.tin})`
      );
      lines.push(
        `   ${buyer.waybillCount} waybills → ₾${buyer.totalAmount.toFixed(2)}`
      );
    });
    lines.push('');
  }

  // Driver Stats
  if (summary.driverStats.length > 0) {
    lines.push('───────────────────────────────────────────────────────');
    lines.push('🚗 DRIVER STATISTICS');
    lines.push('───────────────────────────────────────────────────────');
    summary.driverStats.forEach((driver) => {
      lines.push(
        `${driver.name} (${driver.tin}): ${driver.deliveryCount} deliveries → ₾${driver.totalAmount.toFixed(2)}`
      );
    });
    lines.push('');
  }

  // Vehicle Stats
  if (summary.vehicleStats.length > 0) {
    lines.push('───────────────────────────────────────────────────────');
    lines.push('🚚 VEHICLE STATISTICS');
    lines.push('───────────────────────────────────────────────────────');
    summary.vehicleStats.forEach((vehicle) => {
      lines.push(
        `${vehicle.carNumber}: ${vehicle.deliveryCount} deliveries → ₾${vehicle.totalAmount.toFixed(2)}`
      );
    });
    lines.push('');
  }

  // Daily Breakdown
  if (summary.dailyStats.length > 0) {
    lines.push('───────────────────────────────────────────────────────');
    lines.push('📅 DAILY BREAKDOWN');
    lines.push('───────────────────────────────────────────────────────');
    summary.dailyStats.forEach((day) => {
      lines.push(
        `${day.date}: ${String(day.count).padStart(3)} waybills → ₾${day.totalAmount.toFixed(2)}`
      );
    });
    lines.push('');
  }

  lines.push('═══════════════════════════════════════════════════════');

  return lines.join('\n');
}

/**
 * Format detailed waybill list (optional, for when user wants details)
 */
export function formatWaybillDetails(waybills: Waybill[], limit: number = 10): string {
  const lines: string[] = [];

  lines.push('');
  lines.push('📄 DETAILED WAYBILL LIST');
  lines.push('═══════════════════════════════════════════════════════');

  const showCount = Math.min(waybills.length, limit);

  waybills.slice(0, showCount).forEach((wb, index) => {
    lines.push('');
    lines.push(`[${index + 1}] Waybill #${wb.ID}`);
    lines.push(`    Type: ${TYPE_NAMES[wb.TYPE] || wb.TYPE}`);
    lines.push(`    Status: ${STATUS_NAMES[wb.STATUS] || wb.STATUS}`);
    lines.push(`    Buyer: ${wb.BUYER_NAME} (${wb.BUYER_TIN})`);
    lines.push(`    Amount: ₾${wb.FULL_AMOUNT.toFixed(2)}`);
    lines.push(`    Date: ${wb.CREATE_DATE || wb.BEGIN_DATE}`);

    if (wb.DRIVER_NAME) {
      lines.push(`    Driver: ${wb.DRIVER_NAME} (${wb.DRIVER_TIN})`);
    }

    if (wb.CAR_NUMBER) {
      lines.push(`    Vehicle: ${wb.CAR_NUMBER}`);
    }

    if (wb.END_ADDRESS) {
      lines.push(`    Delivery: ${wb.END_ADDRESS}`);
    }
  });

  if (waybills.length > limit) {
    lines.push('');
    lines.push(`... and ${waybills.length - limit} more waybills`);
  }

  lines.push('');
  lines.push('═══════════════════════════════════════════════════════');

  return lines.join('\n');
}
