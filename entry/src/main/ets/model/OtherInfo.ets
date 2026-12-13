/**
 * 其它信息（考试/成绩/培养方案）—— 对应 Kotlin Exam/Score/TrainingPlan + 三个 Parser
 * 强智教务系统 HTML 表格解析，纯本地正则实现（鸿蒙无 Jsoup）。
 */

export interface Exam {
  id: number;
  courseName: string;
  courseCode: string;
  sessionName: string;
  campus: string;
  teacher: string;
  invigilator: string;
  examTimeRaw: string;
  examStart: number;
  examEnd: number;
  examRoom: string;
  seatNumber: string;
  admissionTicket: string;
  remark: string;
  xnxqid: string;
}

export interface Score {
  id: number;
  seq: number;
  semester: string;
  courseCode: string;
  courseName: string;
  score: string;
  scoreFlag: string;
  credit: string;
  totalHours: string;
  gradePoint: string;
  makeupSemester: string;
  assessmentType: string;
  examNature: string;
  courseAttribute: string;
  courseNature: string;
  courseCategory: string;
}

export interface TrainingPlan {
  id: number;
  seq: number;
  semester: string;
  courseCode: string;
  courseName: string;
  department: string;
  credit: string;
  totalHours: string;
  assessmentType: string;
  courseNature: string;
  courseAttribute: string;
  isExam: string;
}

/** 提取 id="dataList" 的表格内容 */
function extractTable(html: string): string {
  const re: RegExp = /<table[^>]*id=["']dataList["'][^>]*>([\s\S]*?)<\/table>/gi;
  const m: RegExpExecArray | null = re.exec(html);
  return m ? m[1] : '';
}

/** 提取所有 <tr>...</tr> 内容 */
function extractRows(tableHtml: string): string[] {
  const re: RegExp = /<tr[^>]*>([\s\S]*?)<\/tr>/gi;
  const rows: string[] = [];
  let m: RegExpExecArray | null = re.exec(tableHtml);
  while (m !== null) {
    rows.push(m[1]);
    m = re.exec(tableHtml);
  }
  return rows;
}

/** 提取单元格并清洗 */
function extractCells(rowHtml: string): string[] {
  const re: RegExp = /<td[^>]*>([\s\S]*?)<\/td>/gi;
  const cells: string[] = [];
  let m: RegExpExecArray | null = re.exec(rowHtml);
  while (m !== null) {
    cells.push(cleanCell(m[1]));
    m = re.exec(rowHtml);
  }
  return cells;
}

function cleanCell(raw: string): string {
  return raw
    .replace(/<!--[\s\S]*?-->/gi, '')
    .replace(/&nbsp;/g, ' ')
    .replace(/<br\s*\/?>/gi, ' ')
    .replace(/<[^>]*>/g, '')
    .replace(/\s+/g, ' ')
    .trim();
}

/** 解析考试时间 "2026-06-29 10:25~12:05" → [startMs, endMs] */
export function parseExamTime(raw: string): [number, number] {
  const m: RegExpExecArray | null = /(\d{4})-(\d{2})-(\d{2})\s*(\d{2}):(\d{2})~(\d{2}):(\d{2})/.exec(raw);
  if (!m) {
    return [0, 0];
  }
  const y: number = Number.parseInt(m[1]);
  const mo: number = Number.parseInt(m[2]) - 1;
  const d: number = Number.parseInt(m[3]);
  const sh: number = Number.parseInt(m[4]);
  const sm: number = Number.parseInt(m[5]);
  const eh: number = Number.parseInt(m[6]);
  const em: number = Number.parseInt(m[7]);
  const start: number = new Date(y, mo, d, sh, sm, 0, 0).getTime();
  const end: number = new Date(y, mo, d, eh, em, 0, 0).getTime();
  return [start, end];
}

export class ParseOutput<T> {
  items: T[] = [];
  message: string = '';
}

export function parseExams(html: string, xnxqid: string): ParseOutput<Exam> {
  const out: ParseOutput<Exam> = new ParseOutput();
  const table: string = extractTable(html);
  if (table.length === 0) {
    out.message = '未找到考试数据表格';
    return out;
  }
  const rows: string[] = extractRows(table);
  if (rows.length <= 1) {
    out.message = rows.length === 0 ? '考试表格为空' : '本学期暂无考试安排';
    return out;
  }
  let id: number = 1;
  for (const row of rows.slice(1)) {
    const cells: string[] = extractCells(row);
    if (cells.length < 12) {
      continue;
    }
    if (cells[4].length === 0) {
      continue;
    }
    const times: [number, number] = parseExamTime(cells[7]);
    out.items.push({
      id: id++,
      courseName: cells[4],
      courseCode: cells[3],
      sessionName: cells[2],
      campus: cells[1],
      teacher: cells[5],
      invigilator: cells[6],
      examTimeRaw: cells[7],
      examStart: times[0],
      examEnd: times[1],
      examRoom: cells[8],
      seatNumber: cells[9],
      admissionTicket: cells[10],
      remark: cells.length > 11 ? cells[11] : '',
      xnxqid: xnxqid
    });
  }
  out.message = out.items.length === 0 ? '本学期暂无考试安排' : `成功解析 ${out.items.length} 条考试安排`;
  return out;
}

export function parseScores(html: string): ParseOutput<Score> {
  const out: ParseOutput<Score> = new ParseOutput();
  const table: string = extractTable(html);
  if (table.length === 0) {
    out.message = '未找到成绩表格';
    return out;
  }
  const rows: string[] = extractRows(table);
  if (rows.length <= 1) {
    out.message = rows.length === 0 ? '成绩表格为空' : '暂无成绩数据';
    return out;
  }
  let id: number = 1;
  for (const row of rows.slice(1)) {
    const cells: string[] = extractCells(row);
    if (cells.length < 10) {
      continue;
    }
    if (!cells[3] || cells[3].length === 0) {
      continue;
    }
    const at = (i: number): string => (cells.length > i ? cells[i] : '');
    out.items.push({
      id: id++,
      seq: Number.parseInt(at(0)) || out.items.length + 1,
      semester: at(1),
      courseCode: at(2),
      courseName: at(3),
      score: at(5),
      scoreFlag: at(6),
      credit: at(7),
      totalHours: at(8),
      gradePoint: at(9),
      makeupSemester: at(10),
      assessmentType: at(11),
      examNature: at(12),
      courseAttribute: at(13),
      courseNature: at(14),
      courseCategory: at(15)
    });
  }
  out.message = out.items.length === 0 ? '暂无成绩数据' : `成功解析 ${out.items.length} 条成绩`;
  return out;
}

export function isPublicElective(s: Score): boolean {
  const text: string = `${s.courseAttribute} ${s.courseNature} ${s.courseCategory}`;
  return text.includes('公选');
}

export function parseTrainingPlans(html: string): ParseOutput<TrainingPlan> {
  const out: ParseOutput<TrainingPlan> = new ParseOutput();
  const table: string = extractTable(html);
  if (table.length === 0) {
    out.message = '未找到培养方案表格';
    return out;
  }
  const rows: string[] = extractRows(table);
  if (rows.length <= 1) {
    out.message = rows.length === 0 ? '培养方案表格为空' : '暂无培养方案数据';
    return out;
  }
  let id: number = 1;
  for (const row of rows.slice(1)) {
    const cells: string[] = extractCells(row);
    if (cells.length < 11) {
      continue;
    }
    if (cells[3].length === 0) {
      continue;
    }
    out.items.push({
      id: id++,
      seq: Number.parseInt(cells[0]) || out.items.length + 1,
      semester: cells[1],
      courseCode: cells[2],
      courseName: cells[3],
      department: cells[4],
      credit: cells[5],
      totalHours: cells[6],
      assessmentType: cells[7],
      courseNature: cells[8],
      courseAttribute: cells[9],
      isExam: cells[10]
    });
  }
  out.message = out.items.length === 0 ? '暂无培养方案数据' : `成功解析 ${out.items.length} 条培养方案`;
  return out;
}

/** 考试时间格式化：时间戳 → "MM-DD HH:mm" */
export function formatExamTime(ts: number): string {
  if (ts === 0) {
    return '--';
  }
  const d: Date = new Date(ts);
  const mm: string = `${d.getMonth() + 1}`.padStart(2, '0');
  const dd: string = `${d.getDate()}`.padStart(2, '0');
  const hh: string = `${d.getHours()}`.padStart(2, '0');
  const mi: string = `${d.getMinutes()}`.padStart(2, '0');
  return `${mm}-${dd} ${hh}:${mi}`;
}
