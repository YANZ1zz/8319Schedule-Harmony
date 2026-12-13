import { CxAuth } from './CxAuth';
import { cxCookieOf, cxGet, CX_UA, CX_UA_DESKTOP, CxResp } from './CxHttp';
import { CxCourseDetail, CxCourseItem, CxExamItem, CxMaterialItem, CxWorkItem, cxStudyUrl } from './CxModel';
import { parseCourseDetail, parseExams, parseMaterials, parseWorkPage, sortExamsForDisplay, CxWorkPage } from './CxParser';

/**
 * 学习通业务层 —— 对齐原版 data/ChaoxingService.kt
 *
 * 与原版一致：cookie 的唯一来源是 Web 的 CookieManager，
 * 登录一次 Web 与 HTTP 共用，这里不另存一套 cookie。
 */

const COURSE_LIST_URL: string = 'https://mooc1.chaoxing.com/mycourse/backclazzdata?view=json&rss=1';
const WORK_REFERER: string = 'https://mooc1-api.chaoxing.com/mooc-ans/work/stu-work';
const COURSE_REFERER: string = 'https://mooc1.chaoxing.com/mycourse/studentcourse';

// ---------------- 会话内缓存（对齐 CxCache.kt，4 分钟 TTL） ----------------

const TTL_MS: number = 4 * 60 * 1000;

class CxCacheEntry {
  at: number = 0;
  text: string = '';
}

const cacheMap: Map<string, CxCacheEntry> = new Map<string, CxCacheEntry>();

function cacheGet(key: string): string {
  const e: CxCacheEntry | undefined = cacheMap.get(key);
  if (!e) {
    return '';
  }
  if (Date.now() - e.at >= TTL_MS) {
    cacheMap.delete(key);
    return '';
  }
  return e.text;
}

function cachePut(key: string, text: string): void {
  if (text.length === 0) {
    return; // 空结果当失败，不写缓存，避免一次失败堵住后续 4 分钟
  }
  const e = new CxCacheEntry();
  e.at = Date.now();
  e.text = text;
  cacheMap.set(key, e);
}

export function cxClearCache(): void {
  cacheMap.clear();
}

// ---------------- JSON 工具 ----------------

function asStr(v: Object | undefined): string {
  if (v === undefined || v === null) {
    return '';
  }
  if (typeof v === 'string') {
    return v as string;
  }
  if (typeof v === 'number') {
    return (v as number).toString();
  }
  return '';
}

function objOf(v: Object | undefined): Record<string, Object> | null {
  if (v === undefined || v === null || typeof v !== 'object') {
    return null;
  }
  if (Array.isArray(v)) {
    return null;
  }
  return v as Record<string, Object>;
}

function firstStr(o: Record<string, Object>, keys: string[]): string {
  for (const k of keys) {
    const s: string = asStr(o[k]);
    if (s.length > 0) {
      return s;
    }
  }
  return '';
}

// ---------------- 课程 ----------------

export interface CxCoursesResult {
  ok: boolean;
  msg: string;
  items: CxCourseItem[];
}

/** 精确路径：channelList[].content.course.data[] */
function parseChannelList(root: Record<string, Object>, out: CxCourseItem[]): void {
  const arr: Object | undefined = root['channelList'];
  if (arr === undefined || !Array.isArray(arr)) {
    return;
  }
  const channels: Object[] = arr as Object[];
  for (const ch of channels) {
    const c: Record<string, Object> | null = objOf(ch);
    if (!c) {
      continue;
    }
    const cpi: string = asStr(c['cpi']);
    let clazzId: string = asStr(c['key']);
    if (clazzId.length === 0) {
      clazzId = asStr(c['clazzId']);
    }
    const content: Record<string, Object> | null = objOf(c['content']);
    if (!content) {
      continue;
    }
    const courseNode: Record<string, Object> | null = objOf(content['course']);
    if (!courseNode) {
      continue;
    }
    const dataArr: Object | undefined = courseNode['data'];
    if (dataArr === undefined || !Array.isArray(dataArr)) {
      continue;
    }
    const list: Object[] = dataArr as Object[];
    for (const item of list) {
      const o: Record<string, Object> | null = objOf(item);
      if (!o) {
        continue;
      }
      const name: string = asStr(o['name']);
      if (name.length === 0) {
        continue;
      }
      out.push({
        name: name,
        teacher: asStr(o['teacherfactor']),
        courseId: asStr(o['id']),
        clazzId: clazzId,
        cpi: cpi,
        appInfo: asStr(o['appInfo'])
      } as CxCourseItem);
    }
  }
}

/** 结构兜底：递归找同时带课程名与教师字段的对象 */
function walkJson(node: Object | undefined, out: CxCourseItem[]): void {
  if (node === undefined || node === null) {
    return;
  }
  if (Array.isArray(node)) {
    const arr: Object[] = node as Object[];
    for (const it of arr) {
      walkJson(it, out);
    }
    return;
  }
  if (typeof node !== 'object') {
    return;
  }
  const o: Record<string, Object> = node as Record<string, Object>;
  const name: string = firstStr(o, ['name', 'courseName']);
  const teacher: string = firstStr(o, ['teacherfactor', 'teacher', 'teacherName']);
  if (name.length > 0 && teacher.length > 0) {
    out.push({
      name: name,
      teacher: teacher,
      courseId: firstStr(o, ['id', 'courseId']),
      clazzId: firstStr(o, ['clazzId', 'clazzid']),
      cpi: firstStr(o, ['cpi', 'personId']),
      appInfo: firstStr(o, ['appInfo'])
    } as CxCourseItem);
  }
  const keys: string[] = Object.keys(o);
  for (const k of keys) {
    walkJson(o[k], out);
  }
}

/** 拉取课程列表。数据源是课程中心的 backclazzdata 接口 */
export async function fetchCourses(): Promise<CxCoursesResult> {
  if (!CxAuth.isLoggedIn()) {
    return { ok: false, msg: '未登录', items: [] } as CxCoursesResult;
  }
  const cached: string = cacheGet('courses');
  let body: string = cached;
  if (body.length === 0) {
    const r: CxResp = await cxGet(COURSE_LIST_URL, {
      referer: COURSE_REFERER,
      userAgent: CX_UA
    });
    if (!r.ok) {
      return { ok: false, msg: 'HTTP ' + r.code, items: [] } as CxCoursesResult;
    }
    body = r.body;
  }
  const trimmed: string = body.trim();
  if (trimmed.length === 0) {
    return { ok: false, msg: '返回为空，登录态可能已失效', items: [] } as CxCoursesResult;
  }
  if (trimmed.startsWith('<')) {
    return { ok: false, msg: '返回 HTML，登录态可能已失效', items: [] } as CxCoursesResult;
  }

  let root: Record<string, Object> | null = null;
  try {
    root = JSON.parse(trimmed) as Record<string, Object>;
  } catch (e) {
    return { ok: false, msg: '返回不是合法 JSON', items: [] } as CxCoursesResult;
  }
  if (!root) {
    return { ok: false, msg: 'JSON 为空', items: [] } as CxCoursesResult;
  }

  const out: CxCourseItem[] = [];
  parseChannelList(root, out);
  if (out.length === 0) {
    walkJson(root, out);
  }

  // 去重 + 过滤异常名 + 上限 80（对齐原版）
  const seen: Map<string, boolean> = new Map<string, boolean>();
  const courses: CxCourseItem[] = [];
  for (const c of out) {
    const key: string = c.courseId.length > 0 ? c.courseId : c.name;
    if (seen.has(key)) {
      continue;
    }
    if (c.name.length < 2 || c.name.length > 60) {
      continue;
    }
    seen.set(key, true);
    courses.push(c);
    if (courses.length >= 80) {
      break;
    }
  }
  cachePut('courses', body);
  return { ok: true, msg: '共 ' + courses.length + ' 门', items: courses } as CxCoursesResult;
}

// ---------------- 作业 ----------------

export interface CxWorksResult {
  ok: boolean;
  msg: string;
  items: CxWorkItem[];
  /** 有几门课的作业拉取失败，便于判断"空"是真没有还是失败 */
  failed: number;
}

/** 单门课逐页拉作业 */
async function fetchWorksOfCourse(c: CxCourseItem): Promise<CxWorkItem[]> {
  const out: CxWorkItem[] = [];
  let page: number = 1;
  let totalPage: number = 1;
  while (page <= totalPage && page <= 10) {
    const url: string = 'https://mooc1-api.chaoxing.com/work/task-list'
      + '?courseId=' + c.courseId
      + '&classId=' + c.clazzId
      + '&cpi=' + c.cpi
      + '&pageNum=' + page;
    // 原版调用方传的 appCookie 是空串，这里同样只靠 Web cookie + App UA 头
    const r: CxResp = await cxGet(url, {
      referer: WORK_REFERER,
      appHeader: true,
      userAgent: CX_UA
    });
    if (!r.ok || r.body.length === 0) {
      break;
    }
    const pageResult: CxWorkPage = parseWorkPage(r.body);
    totalPage = pageResult.totalPage;
    for (const it of pageResult.items) {
      it.courseName = c.name;
      out.push(it);
    }
    page = page + 1;
  }
  return out;
}

/**
 * 遍历所有课程聚合作业。原版并发 10，这里每批 6 个、批间 250ms，
 * 因为鸿蒙 http 模块的连接池策略与 OkHttp 不同，保守一点更稳。
 */
export async function syncAllWorks(courses: CxCourseItem[]): Promise<CxWorksResult> {
  if (!CxAuth.isLoggedIn()) {
    return { ok: false, msg: '未登录', items: [], failed: 0 } as CxWorksResult;
  }
  if (courses.length === 0) {
    return { ok: true, msg: '没有课程', items: [], failed: 0 } as CxWorksResult;
  }
  const cached: string = cacheGet('allWorks|' + courses.length);
  if (cached.length > 0) {
    try {
      const list: CxWorkItem[] = JSON.parse(cached) as CxWorkItem[];
      return { ok: true, msg: '共 ' + list.length + ' 条', items: list, failed: 0 } as CxWorksResult;
    } catch (e) {
      // 缓存坏了就重拉
    }
  }

  const all: CxWorkItem[] = [];
  let failed: number = 0;
  const CHUNK: number = 6;
  for (let i = 0; i < courses.length; i += CHUNK) {
    const batch: CxCourseItem[] = courses.slice(i, i + CHUNK);
    const tasks: Promise<CxWorkItem[]>[] = [];
    for (const c of batch) {
      tasks.push(fetchWorksOfCourse(c));
    }
    const results: CxWorkItem[][] = await Promise.all(tasks) as CxWorkItem[][];
    for (let k = 0; k < results.length; k++) {
      const got: CxWorkItem[] = results[k];
      if (got.length === 0) {
        failed = failed + 1;
      }
      for (const it of got) {
        all.push(it);
      }
    }
    if (i + CHUNK < courses.length) {
      await sleep(250);
    }
  }

  // 按「作业名 + 地址」去重
  const seen: Map<string, boolean> = new Map<string, boolean>();
  const items: CxWorkItem[] = [];
  for (const it of all) {
    const key: string = it.name + '|' + it.url;
    if (seen.has(key)) {
      continue;
    }
    seen.set(key, true);
    items.push(it);
  }
  cachePut('allWorks|' + courses.length, JSON.stringify(items));
  return {
    ok: true, msg: '共 ' + items.length + ' 条', items: items, failed: failed
  } as CxWorksResult;
}

function sleep(ms: number): Promise<void> {
  return new Promise<void>((resolve) => {
    setTimeout(() => {
      resolve();
    }, ms);
  });
}

// ---------------- 考试 ----------------

export interface CxExamsResult {
  ok: boolean;
  msg: string;
  items: CxExamItem[];
}

/** 全局考试列表：一次拿全部课程，不需要遍历（status=-1 才返回全部） */
export async function fetchExams(): Promise<CxExamsResult> {
  if (!CxAuth.isLoggedIn()) {
    return { ok: false, msg: '未登录', items: [] } as CxExamsResult;
  }
  const r: CxResp = await cxGet(
    'https://mooc1-api.chaoxing.com/exam-ans/exam/test/examcode/examlist?status=-1',
    { referer: 'https://mooc1.chaoxing.com/', userAgent: CX_UA }
  );
  if (!r.ok) {
    return { ok: false, msg: 'HTTP ' + r.code, items: [] } as CxExamsResult;
  }
  const items: CxExamItem[] = sortExamsForDisplay(parseExams(r.body));
  return { ok: true, msg: '共 ' + items.length + ' 场', items: items } as CxExamsResult;
}

// ---------------- 课程详情 / 资料 ----------------

export interface CxDetailResult {
  ok: boolean;
  msg: string;
  detail: CxCourseDetail | null;
}

/** 课程学习页（章节树 + 任务点） */
export async function fetchCourseDetail(c: CxCourseItem): Promise<CxDetailResult> {
  const r: CxResp = await cxGet(cxStudyUrl(c), {
    referer: COURSE_REFERER,
    userAgent: CX_UA
  });
  if (!r.ok || r.body.length === 0) {
    return { ok: false, msg: 'HTTP ' + r.code, detail: null } as CxDetailResult;
  }
  const detail: CxCourseDetail = parseCourseDetail(r.body, c.name);
  return {
    ok: true, msg: detail.chapters.length + ' 章', detail: detail
  } as CxDetailResult;
}

/**
 * 课程级 stuenc 存在 cookie 里，键名是 "{courseId}enc"
 * 例如 266514085enc=eacadeb8ea637537ba34ca89ccd6b52c
 */
export function courseLevelEnc(courseId: string): string {
  const cookies: string = cxCookieOf('https://mooc1.chaoxing.com');
  const re = new RegExp('(?:^|;\\s*)' + courseId + 'enc=([a-f0-9]{32})');
  const m = re.exec(cookies);
  return m ? m[1] : '';
}

export interface CxMaterialsResult {
  ok: boolean;
  msg: string;
  items: CxMaterialItem[];
}

/** 课程资料列表；传 dataId/dataName 时进入子文件夹 */
export async function fetchMaterials(
  courseId: string, classId: string, cpi: string, stuenc: string,
  dataId: string, dataName: string
): Promise<CxMaterialsResult> {
  let url: string = 'https://mooc2-ans.chaoxing.com/mooc2-ans/coursedata/stu-datalist'
    + '?courseid=' + courseId + '&clazzid=' + classId + '&cpi=' + cpi + '&ut=s'
    + '&t=' + Date.now() + '&stuenc=' + stuenc;
  if (dataId.length > 0) {
    url = url + '&dataName=' + encodeURIComponent(dataName)
      + '&dataId=' + dataId + '&type=1&parent=&enc=' + stuenc;
  }
  const r: CxResp = await cxGet(url, {
    referer: 'https://mooc2-ans.chaoxing.com/mooc2-ans/mycourse/stu',
    userAgent: CX_UA
  });
  if (!r.ok) {
    return { ok: false, msg: 'HTTP ' + r.code, items: [] } as CxMaterialsResult;
  }
  const items: CxMaterialItem[] = parseMaterials(r.body);
  return { ok: true, msg: '共 ' + items.length + ' 项', items: items } as CxMaterialsResult;
}

// ---------------- 账号信息 ----------------

/** 从个人空间页提取真实姓名（必须桌面 UA，移动 UA 返回没有 li.user 的精简版） */
export async function fetchRealName(): Promise<string> {
  const r: CxResp = await cxGet('https://i.chaoxing.com', {
    referer: 'https://i.chaoxing.com',
    userAgent: CX_UA_DESKTOP
  });
  if (!r.ok || r.body.length === 0) {
    return '';
  }
  const m = /<li class="user"[\s\S]{0,400}?<h3[^>]*>([^<]{2,12})<\/h3>/.exec(r.body);
  return m ? m[1].trim() : '';
}
