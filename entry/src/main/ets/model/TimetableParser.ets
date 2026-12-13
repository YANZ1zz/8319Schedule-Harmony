import { CourseItem, COURSE_PALETTE } from './Course';

/**
 * 教务课表解析器 —— 从 Kotlin data/TimetableParser.kt 移植，纯 ArkTS 实现。
 * 无 Jsoup 依赖：用受限正则完成 kbtable / tr / td / div.kbcontent / font[title] 提取。
 * 支持 HTML（学期理论课表导出的 .html）与纯文本（AI 降级文案）两种输入。
 */

export interface ScheduleParseResult {
  courses: CourseItem[];
  success: boolean;
  message: string;
  semesterInfo: string;
}

const RE_WEEK_TOKEN = /([0-9]{1,2}(?:\s*[,，、]\s*[0-9]{1,2})*(?:\s*[-~－—]\s*[0-9]{1,2})?)\s*[（(]?\s*周/;
const RE_PURE_WEEK = /^[0-9]{1,2}(?:\s*[,，、]\s*[0-9]{1,2})*(?:\s*[-~－—]\s*[0-9]{1,2})?$/;
const RE_SECTION = /\[\s*(\d+)\s*-\s*(\d+)\s*节\s*]/;
const RE_BLOCK_SEP = /-{5,}/;
const RE_COURSE_CODE = /.*[A-Z]\d{3,}.*/;
const RE_CN_NAME_2_4 = /^[\u4e00-\u9fa5]{2,4}$/;
const RE_CN_NAME_2_10 = /^[\u4e00-\u9fa5]{2,10}$/;
const RE_ROOM_NUMBER = /.*[A-Za-z]?\d{2,}.*/;
const RE_WEEK_RANGE = /(\d+)\s*[-~]\s*(\d+)\s*周/;
const RE_WEEK_RANGE_PREFIX = /第\s*(\d+)\s*[-~]\s*(\d+)\s*周/;
const RE_SINGLE_WEEK = /(?:第)?(\d+)\s*周/;
const RE_DIV = /<div\b([^>]*)>([\s\S]*?)<\/div>/gi;
const RE_FONT = /<font\b([^>]*)>([\s\S]*?)<\/font>/gi;
const RE_TR = /<tr\b[^>]*>([\s\S]*?)<\/tr>/gi;
const RE_CELL = /<t[dh]\b[^>]*>([\s\S]*?)<\/t[dh]>/gi;

function decodeEntities(s: string): string {
  return s.replace(/&nbsp;/g, ' ').replace(/&amp;/g, '&')
    .replace(/&lt;/g, '<').replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"').replace(/&#39;/g, "'");
}

function stripTags(html: string): string {
  const noBr: string = html.replace(/<br\s*\/?>/gi, '\n');
  return decodeEntities(noBr.replace(/<[^>]*>/g, '')).trim();
}

function attr(attrs: string, name: string): string {
  const re: RegExp = new RegExp(name + '\\s*=\\s*["\']([^"\']*)["\']', 'i');
  const m: RegExpExecArray | null = re.exec(attrs);
  return m ? m[1] : '';
}

function ownText(divHtml: string): string {
  const noFont: string = divHtml.replace(/<font\b[^>]*>[\s\S]*?<\/font>/gi, '');
  const noA: string = noFont.replace(/<a\b[^>]*>[\s\S]*?<\/a>/gi, '');
  return stripTags(noA).replace(/\u00A0/g, ' ').trim();
}

/** 解析周次表达式，保留单双周，去重升序 */
export function parseWeekExpression(raw: string): number[] {
  if (raw.trim().length === 0) {
    return [];
  }
  const token: RegExpExecArray | null = RE_WEEK_TOKEN.exec(raw);
  let body: string = '';
  if (token) {
    body = token[1];
  } else if (RE_PURE_WEEK.test(raw.trim())) {
    body = raw.trim();
  } else {
    return [];
  }

  const weeks: Set<number> = new Set<number>();
  const parts: string[] = body.split(/[,，、]/);
  for (const part of parts) {
    const p: string = part.trim();
    if (p.length === 0) {
      continue;
    }
    const seg: string[] = p.split(/[-~－—]/, 2);
    const start: number = parseInt(seg[0].trim());
    if (isNaN(start)) {
      continue;
    }
    const end: number = seg.length === 2 && !isNaN(parseInt(seg[1].trim())) ? parseInt(seg[1].trim()) : start;
    if (start < 1 || start > 30 || end < 1 || end > 30) {
      continue;
    }
    if (start <= end) {
      for (let w: number = start; w <= end; w++) {
        weeks.add(w);
      }
    } else {
      weeks.add(start);
    }
  }
  const result: number[] = Array.from(weeks);
  result.sort((a: number, b: number) => a - b);
  return result;
}

function extractWeeks(text: string): number[] {
  const parsed: number[] = parseWeekExpression(text);
  if (parsed.length > 0) {
    return parsed;
  }
  let m: RegExpExecArray | null = RE_WEEK_RANGE.exec(text);
  if (!m) {
    m = RE_WEEK_RANGE_PREFIX.exec(text);
  }
  if (m) {
    const start: number = parseInt(m[1]);
    const end: number = parseInt(m[2]);
    if (!isNaN(start) && !isNaN(end) && start <= end) {
      const result: number[] = [];
      for (let w: number = start; w <= end; w++) {
        result.push(w);
      }
      return result;
    }
  }
  const single: RegExpExecArray | null = RE_SINGLE_WEEK.exec(text);
  if (single && !isNaN(parseInt(single[1]))) {
    return [parseInt(single[1])];
  }
  const fallback: number[] = [];
  for (let w: number = 1; w <= 16; w++) {
    fallback.push(w);
  }
  return fallback;
}

function findFontByTitle(html: string, titles: string[]): string {
  RE_FONT.lastIndex = 0;
  let m: RegExpExecArray | null = RE_FONT.exec(html);
  while (m) {
    const title: string = attr(m[1], 'title');
    if (titles.indexOf(title) >= 0) {
      const value: string = stripTags(m[2]).replace(/\u00A0/g, ' ').trim();
      if (value.length > 0) {
        return value;
      }
    }
    m = RE_FONT.exec(html);
  }
  return '';
}

function extractTeacher(html: string): string {
  const byTitle: string = findFontByTitle(html, ['教师', '老师']);
  if (byTitle.length > 0) {
    return byTitle;
  }
  RE_FONT.lastIndex = 0;
  let m: RegExpExecArray | null = RE_FONT.exec(html);
  while (m) {
    const title: string = attr(m[1], 'title');
    if (title === '教室' || title === '地点') {
      m = RE_FONT.exec(html);
      continue;
    }
    const text: string = stripTags(m[2]).trim();
    if (text.startsWith('(') && text.endsWith(')')) {
      m = RE_FONT.exec(html);
      continue;
    }
    if (RE_CN_NAME_2_4.test(text)) {
      return text;
    }
    m = RE_FONT.exec(html);
  }
  return '';
}

function extractClassroom(html: string): string {
  const byTitle: string = findFontByTitle(html, ['教室', '地点']);
  if (byTitle.length > 0) {
    return byTitle;
  }
  RE_FONT.lastIndex = 0;
  let m: RegExpExecArray | null = RE_FONT.exec(html);
  while (m) {
    const title: string = attr(m[1], 'title');
    if (title === '教师' || title === '老师') {
      m = RE_FONT.exec(html);
      continue;
    }
    const text: string = stripTags(m[2]).trim();
    if ((text.startsWith('(') && text.endsWith(')')) ||
        text.indexOf('(周)') >= 0 || text.indexOf('节]') >= 0) {
      m = RE_FONT.exec(html);
      continue;
    }
    const looksRoom: boolean = RE_ROOM_NUMBER.test(text) ||
      text.indexOf('楼') >= 0 || text.indexOf('教室') >= 0 || text.indexOf('实验室') >= 0;
    if (looksRoom && !RE_CN_NAME_2_10.test(text)) {
      return text;
    }
    m = RE_FONT.exec(html);
  }
  return '';
}

function extractCourseName(html: string): string {
  const text: string = ownText(html);
  if (text.length > 0 && !text.startsWith('周') && text.replace(/-/g, '').trim().length > 0) {
    return text;
  }
  RE_FONT.lastIndex = 0;
  let m: RegExpExecArray | null = RE_FONT.exec(html);
  while (m) {
    const title: string = attr(m[1], 'title');
    if (title === '老师' || title === '教师' || title === '教室' || title === '地点') {
      m = RE_FONT.exec(html);
      continue;
    }
    const text: string = stripTags(m[2]).replace(/\u00A0/g, ' ').trim();
    if (text.length === 0 || text.startsWith('周') || text.indexOf('(周)') >= 0 || text.indexOf('节]') >= 0) {
      m = RE_FONT.exec(html);
      continue;
    }
    if (text.startsWith('(') && text.endsWith(')')) {
      m = RE_FONT.exec(html);
      continue;
    }
    if (RE_COURSE_CODE.test(text)) {
      m = RE_FONT.exec(html);
      continue;
    }
    return text;
  }
  return '';
}

function pickContentDiv(cellHtml: string): string {
  RE_DIV.lastIndex = 0;
  let m: RegExpExecArray | null = RE_DIV.exec(cellHtml);
  let fallback: string = '';
  while (m) {
    const cls: string = attr(m[1], 'class');
    if (cls.indexOf('kbcontent') >= 0) {
      if (cls.indexOf('kbcontent1') < 0) {
        return m[2];
      }
      if (fallback.length === 0) {
        fallback = m[2];
      }
    }
    m = RE_DIV.exec(cellHtml);
  }
  return fallback;
}

function extractSemesterInfo(html: string): string {
  const titleMatch: RegExpExecArray | null = /<title[^>]*>([\s\S]*?)<\/title>/i.exec(html);
  if (titleMatch && (titleMatch[1].indexOf('学年') >= 0 || titleMatch[1].indexOf('学期') >= 0)) {
    return stripTags(titleMatch[1]);
  }
  const xnm: RegExpExecArray | null = /name=["']xnm["'][^>]*value=["']([^"']*)["']/i.exec(html);
  const xqm: RegExpExecArray | null = /name=["']xqm["'][^>]*value=["']([^"']*)["']/i.exec(html);
  if (xnm && xqm) {
    let sem: string = '未知学期';
    if (xqm[1] === '1') {
      sem = '第一学期';
    } else if (xqm[1] === '2') {
      sem = '第二学期';
    } else if (xqm[1] === '3') {
      sem = '第三学期';
    }
    return xnm[1] + ' 学年 ' + sem;
  }
  return '';
}

function buildCoursesFromBlock(blockHtml: string, dayOfWeek: number,
  periodIndex: number, blockIndex: number, color: number): CourseItem[] {
  const name: string = extractCourseName(blockHtml);
  if (name.length === 0) {
    return [];
  }
  const teacher: string = extractTeacher(blockHtml);
  const classroom: string = extractClassroom(blockHtml);
  const text: string = stripTags(blockHtml);
  const weeks: number[] = extractWeeks(text);

  const section: RegExpExecArray | null = RE_SECTION.exec(text);
  let startPeriod: number;
  let endPeriod: number;
  if (section) {
    startPeriod = parseInt(section[1]);
    endPeriod = parseInt(section[2]);
  } else {
    startPeriod = (periodIndex - 1) * 2 + 1;
    endPeriod = periodIndex * 2;
  }
  if (isNaN(startPeriod) || startPeriod < 1) {
    startPeriod = 1;
  }
  if (isNaN(endPeriod) || endPeriod > 10) {
    endPeriod = startPeriod + 1;
  }

  const groupId: string = name + '_' + teacher + '_' + classroom + '_' + periodIndex + '_' + blockIndex;
  const result: CourseItem[] = [];
  for (const week of weeks) {
    const item: CourseItem = {
      id: 0,
      name: name,
      teacher: teacher,
      classroom: classroom,
      dayOfWeek: dayOfWeek,
      weekNumber: week,
      startPeriod: startPeriod,
      endPeriod: endPeriod,
      color: color,
      groupId: groupId,
      scheduleId: 1
    };
    result.push(item);
  }
  return result;
}

/** 解析教务导出的课表 HTML */
export function parseHtml(html: string): ScheduleParseResult {
  try {
    const tableMatch: RegExpExecArray | null = /<table\b[^>]*\bid=["']kbtable["'][^>]*>([\s\S]*?)<\/table>/i.exec(html);
    if (!tableMatch) {
      return { courses: [], success: false, message: '未找到课表表格，请确认导出的是「学期理论课表」页面', semesterInfo: '' };
    }
    const table: string = tableMatch[1];
    if (table.indexOf('kbcontent') < 0) {
      return {
        courses: [], success: false,
        message: '未识别为课表页面（所选文件可能是教学周历），请选择「学期理论课表」导出的 HTML',
        semesterInfo: ''
      };
    }

    const courses: CourseItem[] = [];
    const colorMap: Map<string, number> = new Map<string, number>();
    let colorIndex: number = 0;

    RE_TR.lastIndex = 0;
    let rowMatch: RegExpExecArray | null = RE_TR.exec(table);
    let rowIndex: number = 1;
    while (rowMatch) {
      if (rowIndex >= 1) {
        RE_CELL.lastIndex = 0;
        let cellMatch: RegExpExecArray | null = RE_CELL.exec(rowMatch[1]);
        let cellIndex: number = 1;
        while (cellMatch) {
          const dayOfWeek: number = cellIndex;
          if (dayOfWeek > 7) {
            break;
          }
          const divHtml: string = pickContentDiv(cellMatch[1]);
          if (divHtml.length > 0) {
            const blocks: string[] = divHtml.split(RE_BLOCK_SEP);
            for (let b: number = 0; b < blocks.length; b++) {
              if (stripTags(blocks[b]).length === 0) {
                continue;
              }
              const name: string = extractCourseName(blocks[b]);
              if (name.length === 0) {
                continue;
              }
              let color: number | undefined = colorMap.get(name);
              if (color === undefined) {
                color = COURSE_PALETTE[colorIndex % COURSE_PALETTE.length];
                colorIndex++;
                colorMap.set(name, color);
              }
              const built: CourseItem[] = buildCoursesFromBlock(blocks[b], dayOfWeek, rowIndex, b, color as number);
              for (const c of built) {
                courses.push(c);
              }
            }
          }
          cellMatch = RE_CELL.exec(rowMatch[1]);
          cellIndex++;
        }
      }
      rowMatch = RE_TR.exec(table);
      rowIndex++;
    }

    if (courses.length === 0) {
      return { courses: [], success: false, message: '未能解析出课程信息，请检查页面格式', semesterInfo: '' };
    }
    return {
      courses: courses, success: true,
      message: '成功解析 ' + courses.length + ' 条课程记录',
      semesterInfo: extractSemesterInfo(html)
    };
  } catch (e) {
    const err: Error = e as Error;
    return { courses: [], success: false, message: '解析失败: ' + err.message, semesterInfo: '' };
  }
}

/** 解析纯文本课表（块间以 --- 分隔，行内 key: value） */
export function parsePlainText(text: string): ScheduleParseResult {
  try {
    if (text.startsWith('错误:')) {
      return { courses: [], success: false, message: text.substring(5), semesterInfo: '' };
    }
    const courses: CourseItem[] = [];
    const colorMap: Map<string, number> = new Map<string, number>();
    let colorIndex: number = 0;
    const blocks: string[] = text.split('---');
    for (const block of blocks) {
      if (block.trim().length === 0) {
        continue;
      }
      const data: Map<string, string> = new Map<string, string>();
      const lines: string[] = block.trim().split('\n');
      for (const line of lines) {
        const idx: number = line.indexOf(':');
        if (idx > 0) {
          data.set(line.substring(0, idx).trim(), line.substring(idx + 1).trim());
        }
      }
      const name: string = data.get('课程') ? data.get('课程') as string : '';
      if (name.length === 0) {
        continue;
      }
      const teacher: string = data.get('教师') ? data.get('教师') as string : '';
      const classroom: string = data.get('地点') ? data.get('地点') as string : '';
      const dayName: string = data.get('星期') ? data.get('星期') as string : '';
      const period: number = parseInt(data.get('节次') ? data.get('节次') as string : '0');
      const startWeek: number = parseInt(data.get('开始周') ? data.get('开始周') as string : '1');
      const endWeek: number = parseInt(data.get('结束周') ? data.get('结束周') as string : '16');
      const startPeriod: number = isNaN(period) ? 1 : period;
      const endPeriod: number = startPeriod;
      const weekExpr: string = data.get('周次') ? data.get('周次') as string : '';
      let weekList: number[] = weekExpr.length > 0 ? parseWeekExpression(weekExpr) : [];
      if (weekList.length === 0) {
        weekList = [];
        for (let w: number = (isNaN(startWeek) ? 1 : startWeek); w <= (isNaN(endWeek) ? 16 : endWeek); w++) {
          weekList.push(w);
        }
      }
      let dayOfWeek: number = 1;
      if (dayName === '星期二') { dayOfWeek = 2; }
      else if (dayName === '星期三') { dayOfWeek = 3; }
      else if (dayName === '星期四') { dayOfWeek = 4; }
      else if (dayName === '星期五') { dayOfWeek = 5; }
      else if (dayName === '星期六') { dayOfWeek = 6; }
      else if (dayName === '星期日' || dayName === '星期天') { dayOfWeek = 7; }

      let color: number | undefined = colorMap.get(name);
      if (color === undefined) {
        color = COURSE_PALETTE[colorIndex % COURSE_PALETTE.length];
        colorIndex++;
        colorMap.set(name, color);
      }
      const groupId: string = name + '_' + teacher + '_' + classroom + '_' + dayOfWeek + '_' + startPeriod;
      for (const week of weekList) {
        const item: CourseItem = {
          id: 0, name: name, teacher: teacher, classroom: classroom,
          dayOfWeek: dayOfWeek, weekNumber: week,
          startPeriod: startPeriod, endPeriod: endPeriod,
          color: color as number, groupId: groupId, scheduleId: 1
        };
        courses.push(item);
      }
    }
    if (courses.length === 0) {
      return { courses: [], success: false, message: '未能解析出课程信息', semesterInfo: '' };
    }
    return { courses: courses, success: true, message: '成功解析 ' + courses.length + ' 条课程记录', semesterInfo: '' };
  } catch (e) {
    const err: Error = e as Error;
    return { courses: [], success: false, message: '解析失败: ' + err.message, semesterInfo: '' };
  }
}
