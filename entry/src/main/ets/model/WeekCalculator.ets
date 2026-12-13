/**
 * 周次计算 —— 对应 Kotlin data/WeekCalculator.kt
 */
const WEEK_MS: number = 7 * 24 * 60 * 60 * 1000;

function toMonday(ts: number): number {
  const d: Date = new Date(ts);
  const day: number = d.getDay();            // 0=周日
  const back: number = day === 0 ? 6 : day - 1;
  d.setHours(0, 0, 0, 0);
  d.setDate(d.getDate() - back);
  return d.getTime();
}

function midnight(ts: number): number {
  const d: Date = new Date(ts);
  d.setHours(0, 0, 0, 0);
  return d.getTime();
}

/** 默认开学日期：今年或去年的 9 月 1 日所在周一 */
export function defaultStartDate(): number {
  const now: Date = new Date();
  const year: number = now.getMonth() < 8 ? now.getFullYear() - 1 : now.getFullYear();
  const d: Date = new Date(year, 8, 1, 0, 0, 0, 0);
  return toMonday(d.getTime());
}

export function calculateCurrentWeek(startDateMs: number, maxWeeks: number = 20): number {
  const start: number = toMonday(startDateMs > 0 ? startDateMs : defaultStartDate());
  const today: number = midnight(Date.now());
  if (today < start) {
    return 1;
  }
  const week: number = Math.floor((today - start) / WEEK_MS) + 1;
  return Math.min(Math.max(week, 1), maxWeeks);
}

export function weekDates(startDateMs: number, week: number): string[] {
  const start: number = toMonday(startDateMs > 0 ? startDateMs : defaultStartDate());
  const base: Date = new Date(start + (week - 1) * WEEK_MS);
  const result: string[] = [];
  for (let i: number = 0; i < 7; i++) {
    const d: Date = new Date(base.getTime());
    d.setDate(d.getDate() + i);
    // 原版 v2.2.1 表头日期格式为 M-d（如 12-7），非早期源码的 M/d
    result.push(`${d.getMonth() + 1}-${d.getDate()}`);
  }
  return result;
}

const CN_NUM: string[] = ['一', '二', '三', '四', '五', '六', '七', '八', '九', '十',
  '十一', '十二', '十三', '十四', '十五', '十六', '十七', '十八', '十九', '二十'];

export function chineseNumber(n: number): string {
  return n >= 1 && n <= CN_NUM.length ? CN_NUM[n - 1] : `${n}`;
}

export const WEEK_LABELS: string[] = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
