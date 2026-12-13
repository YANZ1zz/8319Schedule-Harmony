import { CourseItem } from './Course';

/** 冲突信息 —— 对应 Kotlin CourseConflictDetector.ConflictInfo */
export interface ConflictInfo {
  course: CourseItem;
  overlapStart: number;
  overlapEnd: number;
}

/** 检测同一天、同一周次、时间段重叠的课程 */
export function detectConflicts(
  incoming: CourseItem[],
  existing: CourseItem[]
): ConflictInfo[] {
  const result: ConflictInfo[] = [];
  for (const candidate of incoming) {
    for (const cur of existing) {
      if (cur.dayOfWeek !== candidate.dayOfWeek ||
          cur.weekNumber !== candidate.weekNumber ||
          cur.scheduleId !== candidate.scheduleId) {
        continue;
      }
      if (cur.startPeriod <= candidate.endPeriod && candidate.startPeriod <= cur.endPeriod) {
        const overlapStart: number = Math.max(cur.startPeriod, candidate.startPeriod);
        const overlapEnd: number = Math.min(cur.endPeriod, candidate.endPeriod);
        if (overlapStart <= overlapEnd) {
          result.push({ course: cur, overlapStart: overlapStart, overlapEnd: overlapEnd });
        }
      }
    }
  }
  return result;
}

/** 按周分组的冲突（用于导入预览） */
export function conflictsByWeek(conflicts: ConflictInfo[]): Map<number, ConflictInfo[]> {
  const map: Map<number, ConflictInfo[]> = new Map<number, ConflictInfo[]>();
  for (const c of conflicts) {
    const week: number = c.course.weekNumber;
    const list: ConflictInfo[] | undefined = map.get(week);
    if (list) {
      list.push(c);
    } else {
      map.set(week, [c]);
    }
  }
  return map;
}

export function formatConflictsBrief(conflicts: ConflictInfo[]): string {
  if (conflicts.length === 0) {
    return '';
  }
  const parts: string[] = [];
  const limit: number = Math.min(conflicts.length, 5);
  for (let i: number = 0; i < limit; i++) {
    const c: ConflictInfo = conflicts[i];
    parts.push('第' + c.course.weekNumber + '周「' + c.course.name + '」');
  }
  const suffix: string = conflicts.length > limit ? ' 等 ' + conflicts.length + ' 处' : '';
  return '发现 ' + conflicts.length + ' 处时间冲突：' + parts.join('、') + suffix;
}
