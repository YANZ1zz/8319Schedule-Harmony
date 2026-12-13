/**
 * 课程实体 —— 对应 Kotlin data/Course.kt
 * 每个实例代表一个独立课时（单周）
 */
export interface CourseItem {
  id: number;
  name: string;
  teacher: string;
  classroom: string;
  dayOfWeek: number;      // 1=周一 ... 7=周日
  weekNumber: number;     // 周次 1-20
  startPeriod: number;    // 开始节次 1-10
  endPeriod: number;      // 结束节次 1-10
  color: number;          // ARGB int
  groupId: string;        // 同一门课不同周次的分组
  scheduleId: number;     // 所属课表
}

export interface PeriodTime {
  period: number;
  startTime: string;
  endTime: string;
}

export interface SemesterSettings {
  startDate: number;      // 毫秒时间戳
  endDate: number;
  maxWeeks: number;
  periodTimes: PeriodTime[];
  showWeekend: boolean;
  // ---- 外观（对应原版 AppThemeManager / DataStore）----
  accent?: string;            // 主题色 #AARRGGBB，默认 #FFE54728
  bgMode?: string;            // warm | gray | white
  transparentCards?: boolean; // 课程卡片透明
  cardAlpha?: number;         // 卡片不透明度 0.15~1
  bgImage?: string;           // 背景图沙箱路径
}

export const DEFAULT_PERIOD_TIMES: PeriodTime[] = [
  { period: 1, startTime: '08:30', endTime: '10:05' },
  { period: 2, startTime: '10:25', endTime: '12:00' },
  { period: 3, startTime: '14:00', endTime: '15:35' },
  { period: 4, startTime: '15:55', endTime: '17:30' },
  { period: 5, startTime: '19:00', endTime: '20:35' }
];

export function defaultSettings(): SemesterSettings {
  return {
    startDate: 0,
    endDate: 0,
    maxWeeks: 20,
    periodTimes: DEFAULT_PERIOD_TIMES.slice(),
    showWeekend: true,
    accent: '#FFE54728',
    bgMode: 'warm',
    transparentCards: false,
    cardAlpha: 1,
    bgImage: ''
  };
}

/** 10 节课时间（对应 CourseScheduleTimes.kt） */
export interface PeriodSlot {
  period: number;
  start: string;
  end: string;
}

export const FULL_SCHEDULE: PeriodSlot[] = [
  { period: 1, start: '08:30', end: '09:15' },
  { period: 2, start: '09:20', end: '10:05' },
  { period: 3, start: '10:25', end: '11:10' },
  { period: 4, start: '11:15', end: '12:00' },
  { period: 5, start: '14:00', end: '14:45' },
  { period: 6, start: '14:50', end: '15:35' },
  { period: 7, start: '15:55', end: '16:40' },
  { period: 8, start: '16:45', end: '17:30' },
  { period: 9, start: '19:00', end: '19:45' },
  { period: 10, start: '19:50', end: '20:35' }
];

export function timeRangeText(startPeriod: number, endPeriod: number): string {
  if (startPeriod < 1 || startPeriod > FULL_SCHEDULE.length ||
      endPeriod < 1 || endPeriod > FULL_SCHEDULE.length) {
    return `第${startPeriod}-${endPeriod}节`;
  }
  return `${FULL_SCHEDULE[startPeriod - 1].start}-${FULL_SCHEDULE[endPeriod - 1].end}`;
}

/** 16 色调色板（对应 CourseColors.kt） */
export const COURSE_PALETTE: number[] = [
  0xFF4CAF50, 0xFF2196F3, 0xFFFF9800, 0xFF9C27B0,
  0xFFF44336, 0xFF00BCD4, 0xFFE91E63, 0xFF3F51B5,
  0xFF795548, 0xFF607D8B, 0xFF8BC34A, 0xFF03A9F4,
  0xFFFFC107, 0xFF9E9E9E, 0xFFFF5722, 0xFF009688
];
