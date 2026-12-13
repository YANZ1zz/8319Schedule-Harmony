import pako from 'pako';
import { util } from '@kit.ArkTS';
import { CourseItem, COURSE_PALETTE } from './Course';

/**
 * 课表分享码编解码器 —— 对应 Kotlin data/ScheduleShareCodec.kt
 * 格式：SCD:<版本>:<CRC32>:<魔改Base85(GZIP(JSON))>
 * v3 使用魔改字符表，与 Android 端字节级互通。
 */

const PREFIX: string = 'SCD:';
const CURRENT_VERSION: number = 3;

// v3 魔改 Base85 字符表（与 Kotlin 完全一致，含 $ 字面量）
const BASE85_V3: string = 'k9F!3Hx5Qz&eD0mR~p^{2}A8|V*gS1bU_f(Nc)Z`j#7wIoP$X%Tq;r<B6GsYLM=4C>+lK?JiE@taWv-Odhnuy';

const decodeMap: Map<string, number> = new Map();
for (let i = 0; i < BASE85_V3.length; i++) {
  decodeMap.set(BASE85_V3.charAt(i), i);
}

interface ShareCourse {
  n: string;
  t: string;
  r: string;
  w: number;
  wk: string;
  s: number;
  e: number;
  ci: number;
}

interface ShareSchedule {
  n: string;
  d: string;
  sd: number;
  tr: number;
  c: ShareCourse[];
}

export interface DecodedShare {
  name: string;
  description: string;
  startDate: number;
  courses: CourseItem[];
  totalRecords: number;
}

export class ShareCodecResult {
  ok: boolean = false;
  message: string = '';
  data: DecodedShare | null = null;
}

/** JSON 字符串转义（JS JSON.stringify 与 kotlinx.serialization 默认行为一致：中文不转义） */
function q(s: string): string {
  return JSON.stringify(s);
}

function weeksToRange(weeks: number[]): string {
  if (weeks.length === 0) {
    return '';
  }
  const sorted: number[] = weeks.slice().sort((a: number, b: number) => a - b);
  const parts: string[] = [];
  let start: number = sorted[0];
  let end: number = sorted[0];
  for (let i = 1; i < sorted.length; i++) {
    if (sorted[i] === end + 1) {
      end = sorted[i];
    } else {
      parts.push(start === end ? `${start}` : `${start}-${end}`);
      start = sorted[i];
      end = sorted[i];
    }
  }
  parts.push(start === end ? `${start}` : `${start}-${end}`);
  return parts.join(',');
}

function rangeToWeeks(range: string): number[] {
  if (range.length === 0) {
    return [];
  }
  const weeks: number[] = [];
  const parts: string[] = range.split(',');
  for (const part of parts) {
    const trimmed: string = part.trim();
    if (trimmed.length === 0) {
      continue;
    }
    if (trimmed.includes('-')) {
      const seg: string[] = trimmed.split('-', 2);
      const s: number = Number.parseInt(seg[0].trim());
      const e: number = Number.parseInt(seg[1].trim());
      if (Number.isNaN(s) || Number.isNaN(e)) {
        continue;
      }
      for (let w = s; w <= e; w++) {
        weeks.push(w);
      }
    } else {
      const w: number = Number.parseInt(trimmed);
      if (!Number.isNaN(w)) {
        weeks.push(w);
      }
    }
  }
  return weeks.sort((a: number, b: number) => a - b);
}

function colorToPaletteIndex(color: number): number {
  // 颜色以 ARGB 存储，取低 24 位 RGB 与调色板比较
  const rgb: number = color & 0xFFFFFF;
  for (let i = 0; i < COURSE_PALETTE.length; i++) {
    if ((COURSE_PALETTE[i] & 0xFFFFFF) === rgb) {
      return i;
    }
  }
  const tr: number = (rgb >> 16) & 0xFF;
  const tg: number = (rgb >> 8) & 0xFF;
  const tb: number = rgb & 0xFF;
  let best: number = 0;
  let bestDist: number = Number.MAX_SAFE_INTEGER;
  for (let i = 0; i < COURSE_PALETTE.length; i++) {
    const c: number = COURSE_PALETTE[i] & 0xFFFFFF;
    const r: number = (c >> 16) & 0xFF;
    const g: number = (c >> 8) & 0xFF;
    const b: number = c & 0xFF;
    const d: number = (r - tr) * (r - tr) + (g - tg) * (g - tg) + (b - tb) * (b - tb);
    if (d < bestDist) {
      bestDist = d;
      best = i;
    }
  }
  return best;
}

function paletteIndexToColor(index: number): number {
  return index >= 0 && index < COURSE_PALETTE.length ? COURSE_PALETTE[index] : COURSE_PALETTE[0];
}

/** CRC32（标准 CRC-32/ISO-HDLC，与 Java java.util.zip.CRC32 一致） */
function crc32(data: Uint8Array): number {
  let crc: number = 0xFFFFFFFF;
  for (let i = 0; i < data.length; i++) {
    crc ^= data[i];
    for (let k = 0; k < 8; k++) {
      crc = (crc & 1) ? (0xEDB88320 ^ (crc >>> 1)) : (crc >>> 1);
    }
  }
  return (crc ^ 0xFFFFFFFF) >>> 0;
}

function toHex8(value: number): string {
  let s: string = (value >>> 0).toString(16).toUpperCase();
  while (s.length < 8) {
    s = '0' + s;
  }
  return s;
}

/** 魔改 Base85 编码：每 4 字节 → 5 字符 */
function base85Encode(data: Uint8Array): string {
  let sb: string = '';
  let i: number = 0;
  while (i < data.length) {
    let value: number = 0;
    let nBytes: number = 0;
    for (let j = 0; j < 4; j++) {
      if (i + j < data.length) {
        // 用乘 256 避免 32 位左移溢出
        value = value * 256 + (data[i + j] & 0xFF);
        nBytes++;
      } else {
        value = value * 256;
      }
    }
    i += 4;
    const encoded: string[] = new Array<string>(5);
    for (let j = 4; j >= 0; j--) {
      encoded[j] = BASE85_V3.charAt(value % 85);
      value = Math.floor(value / 85);
    }
    const charCount: number = nBytes + 1;
    for (let j = 0; j < charCount; j++) {
      sb += encoded[j];
    }
  }
  return sb;
}

function base85Decode(str: string): Uint8Array {
  const out: number[] = [];
  let i: number = 0;
  while (i < str.length) {
    const remaining: number = str.length - i;
    const charCount: number = Math.min(5, remaining);
    const nBytes: number = charCount - 1;
    let value: number = 0;
    for (let j = 0; j < 5; j++) {
      value *= 85;
      if (j < charCount) {
        const c: string = str.charAt(i + j);
        const digit: number | undefined = decodeMap.get(c);
        if (digit === undefined) {
          throw new Error(`Invalid Base85 character: ${c}`);
        }
        value += digit;
      } else {
        value += 84;
      }
    }
    const bytes: number[] = [0, 0, 0, 0];
    for (let j = 3; j >= 0; j--) {
      bytes[j] = value & 0xFF;
      value = Math.floor(value / 256);
    }
    for (let j = 0; j < nBytes; j++) {
      out.push(bytes[j]);
    }
    i += charCount;
  }
  return new Uint8Array(out);
}

/** 手动序列化 ShareableSchedule，精确控制字段顺序与默认值省略（encodeDefaults=false） */
function serializeShareable(s: ShareSchedule): string {
  const cParts: string[] = [];
  for (const c of s.c) {
    const parts: string[] = [];
    parts.push(`"n":${q(c.n)}`);
    if (c.t.length > 0) {
      parts.push(`"t":${q(c.t)}`);
    }
    if (c.r.length > 0) {
      parts.push(`"r":${q(c.r)}`);
    }
    parts.push(`"w":${c.w}`);
    parts.push(`"wk":${q(c.wk)}`);
    parts.push(`"s":${c.s}`);
    parts.push(`"e":${c.e}`);
    if (c.ci !== 0) {
      parts.push(`"ci":${c.ci}`);
    }
    cParts.push('{' + parts.join(',') + '}');
  }
  const parts: string[] = [];
  parts.push(`"n":${q(s.n)}`);
  if (s.d.length > 0) {
    parts.push(`"d":${q(s.d)}`);
  }
  if (s.sd !== 0) {
    parts.push(`"sd":${s.sd}`);
  }
  if (s.tr !== 0) {
    parts.push(`"tr":${s.tr}`);
  }
  parts.push(`"c":[${cParts.join(',')}]`);
  return '{' + parts.join(',') + '}';
}

const encoder: util.TextEncoder = new util.TextEncoder();
const decoder: util.TextDecoder = new util.TextDecoder('utf-8');

/** 编码：课程列表 → 分享码文本 */
export function encodeShare(courses: CourseItem[], startDate: number, name: string, description: string): string {
  // 按 groupId + 天 + 节次 分组合并周次
  const groupMap: Map<string, CourseItem[]> = new Map();
  for (const c of courses) {
    const key: string = `${c.groupId.length > 0 ? c.groupId : `${c.name}_${c.teacher}_${c.classroom}`}_${c.dayOfWeek}_${c.startPeriod}_${c.endPeriod}`;
    const arr: CourseItem[] | undefined = groupMap.get(key);
    if (arr) {
      arr.push(c);
    } else {
      groupMap.set(key, [c]);
    }
  }
  const shareCourses: ShareCourse[] = [];
  groupMap.forEach((group: CourseItem[]) => {
    const first: CourseItem = group[0];
    const weeks: number[] = group.map((c: CourseItem) => c.weekNumber).sort((a: number, b: number) => a - b);
    shareCourses.push({
      n: first.name,
      t: first.teacher,
      r: first.classroom,
      w: first.dayOfWeek,
      wk: weeksToRange(weeks),
      s: first.startPeriod,
      e: first.endPeriod,
      ci: colorToPaletteIndex(first.color)
    });
  });

  const shareable: ShareSchedule = {
    n: name,
    d: description,
    sd: startDate,
    tr: courses.length,
    c: shareCourses
  };

  const json: string = serializeShareable(shareable);
  const jsonBytes: Uint8Array = encoder.encodeInto(json);
  const compressed: Uint8Array = pako.gzip(jsonBytes);
  const encoded: string = base85Encode(compressed);
  const checksum: string = toHex8(crc32(compressed));

  return `有同学在江理课程表App向你分享了课表，复制到App内即可导入：\n${PREFIX}${CURRENT_VERSION}:${checksum}:${encoded}`;
}

/** 解码：分享码文本 → 课程列表 */
export function decodeShare(shareCode: string): ShareCodecResult {
  const result: ShareCodecResult = new ShareCodecResult();
  const cleaned: string = shareCode.trim().replace(/\n/g, '').replace(/\r/g, '').replace(/ /g, '');
  const idx: number = cleaned.indexOf(PREFIX);
  if (idx === -1) {
    result.message = '不是有效的分享码（缺少 SCD: 前缀）';
    return result;
  }
  const body: string = cleaned.substring(idx + PREFIX.length);
  const parts: string[] = body.split(':', 3);
  if (parts.length !== 3) {
    result.message = '分享码格式错误';
    return result;
  }
  const version: number = Number.parseInt(parts[0]);
  if (Number.isNaN(version)) {
    result.message = '版本号无效';
    return result;
  }
  if (version > CURRENT_VERSION) {
    result.message = `分享码版本(v${version})高于当前app支持版本(v${CURRENT_VERSION})，请更新app后重试`;
    return result;
  }
  const expectedChecksum: string = parts[1];
  const encodedData: string = parts[2];

  let compressed: Uint8Array;
  try {
    compressed = base85Decode(encodedData);
  } catch (e) {
    result.message = '分享码数据损坏，无法解码';
    return result;
  }

  const actualChecksum: string = toHex8(crc32(compressed));
  if (actualChecksum !== expectedChecksum) {
    result.message = '分享码校验失败，数据可能已被截断或篡改，请重新获取';
    return result;
  }

  let json: string;
  try {
    const raw: Uint8Array = pako.ungzip(compressed);
    json = decoder.decode(raw);
  } catch (e) {
    result.message = '分享码解压失败';
    return result;
  }

  let shareable: ShareSchedule;
  try {
    shareable = JSON.parse(json) as ShareSchedule;
  } catch (e) {
    result.message = '分享码数据解析失败';
    return result;
  }

  const courses: CourseItem[] = [];
  for (const sc of shareable.c) {
    const weeks: number[] = rangeToWeeks(sc.wk);
    const groupId: string = `${sc.n}_${sc.t}_${sc.r}_${sc.s}`;
    for (const week of weeks) {
      courses.push({
        id: 0,
        name: sc.n,
        teacher: sc.t,
        classroom: sc.r,
        dayOfWeek: sc.w,
        weekNumber: week,
        startPeriod: sc.s,
        endPeriod: sc.e,
        color: paletteIndexToColor(sc.ci),
        groupId: groupId,
        scheduleId: 0
      });
    }
  }

  if (shareable.tr > 0 && courses.length !== shareable.tr) {
    result.message = `课程数量校验失败：预期 ${shareable.tr} 条，实际解析 ${courses.length} 条`;
    return result;
  }

  result.ok = true;
  result.message = `成功解析 ${courses.length} 条课程`;
  result.data = {
    name: shareable.n,
    description: shareable.d ?? '',
    startDate: shareable.sd ?? 0,
    courses: courses,
    totalRecords: shareable.tr ?? 0
  };
  return result;
}
