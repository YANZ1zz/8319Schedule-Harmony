import {
  CxChapter, CxCourseDetail, CxExamItem, CxJobUnit, CxKnowledge, CxMaterialItem, CxWorkItem
} from './CxModel';

/**
 * 学习通 HTML 解析 —— 对齐原版 4 个 Jsoup 解析器
 *
 * 原版用 Jsoup 选择器，但代码里大量地方本来就是正则（作者注释：
 * 「Jsoup 选择器在嵌套结构里不稳」）。鸿蒙没有 Jsoup，
 * 这里统一用「按起始标签切块 + 块内正则」的方式，逻辑与原版一一对应。
 */

// ---------------- 基础工具 ----------------

/** HTML 实体解码 */
export function decodeEntities(s: string): string {
  return s
    .replace(/&amp;/g, '&')
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'")
    .replace(/&apos;/g, "'")
    .replace(/&nbsp;/g, ' ');
}

/** 去标签取纯文本（等价 Jsoup 的 .text()） */
export function strip(s: string): string {
  const noTag: string = s.replace(/<[^>]*>/g, ' ');
  return decodeEntities(noTag).replace(/\s+/g, ' ').trim();
}

/** 取标签属性值，支持双引号与单引号 */
export function attr(attrs: string, name: string): string {
  const re1 = new RegExp(name + '\\s*=\\s*"([^"]*)"', 'i');
  const m1 = re1.exec(attrs);
  if (m1) {
    return decodeEntities(m1[1]).trim();
  }
  const re2 = new RegExp(name + "\\s*=\\s*'([^']*)'", 'i');
  const m2 = re2.exec(attrs);
  return m2 ? decodeEntities(m2[1]).trim() : '';
}

export interface TagBlock {
  /** 开始标签的属性串 */
  attrs: string;
  /** 开始标签之后到下一个同类标签之前的内容 */
  body: string;
}

/**
 * 按起始标签切块。
 * 例：切 <div class="chapter_item" ...> 时，每块的 body 就是该节点的内部 HTML。
 */
export function splitTags(html: string, marker: RegExp): TagBlock[] {
  const starts: number[] = [];
  const ends: number[] = [];
  marker.lastIndex = 0;
  let m: RegExpExecArray | null = marker.exec(html);
  while (m !== null) {
    starts.push(m.index);
    ends.push(m.index + m[0].length);
    if (m[0].length === 0) {
      marker.lastIndex = marker.lastIndex + 1;
    }
    m = marker.exec(html);
  }
  const out: TagBlock[] = [];
  for (let i = 0; i < starts.length; i++) {
    const end: number = i + 1 < starts.length ? starts[i + 1] : html.length;
    out.push({ attrs: '', body: html.substring(ends[i], end) } as TagBlock);
  }
  // 属性串单独回填，保持上面的二分查找逻辑简单
  marker.lastIndex = 0;
  let k: number = 0;
  m = marker.exec(html);
  while (m !== null && k < out.length) {
    out[k].attrs = m[1] ? m[1] : '';
    k = k + 1;
    if (m[0].length === 0) {
      marker.lastIndex = marker.lastIndex + 1;
    }
    m = marker.exec(html);
  }
  return out;
}

/** 取两段文字之间的内容 */
function between(s: string, startRe: RegExp, endRe: RegExp): string {
  const a: RegExpExecArray | null = startRe.exec(s);
  if (!a) {
    return '';
  }
  const rest: string = s.substring(a.index);
  const b: RegExpExecArray | null = endRe.exec(rest);
  return b ? rest.substring(0, b.index) : rest.substring(0, Math.min(rest.length, 2000));
}

// ---------------- 课程详情页（ChaoxingCourseParser.kt） ----------------

/** 章名：div.catalog_title.chapter_Thats_bnt div.catalog_name span[title] */
function chapterTitle(block: string): string {
  const head: string = between(block, /chapter_Thats_bnt/, /catalog_level/);
  const scope: string = head.length > 0 ? head : block.substring(0, Math.min(block.length, 1500));
  const m1 = /class="catalog_name"[^>]*>[\s\S]{0,300}?<span[^>]*title="([^"]+)"/.exec(scope);
  if (m1) {
    return decodeEntities(m1[1]).trim();
  }
  const m2 = /class="catalog_name"[^>]*>([\s\S]{0,200}?)<\/(?:div|span|a)>/.exec(scope);
  if (m2) {
    const t: string = strip(m2[1]);
    if (t.length > 0) {
      return t;
    }
  }
  const m3 = /title="([^"]+)"/.exec(scope);
  return m3 ? decodeEntities(m3[1]).trim() : '';
}

/** 章号：div.catalog_num em */
function chapterNum(block: string): string {
  const head: string = between(block, /catalog_num/, /catalog_level/);
  const scope: string = head.length > 0 ? head : block.substring(0, Math.min(block.length, 800));
  const m = /<em[^>]*>([\s\S]{0,30}?)<\/em>/.exec(scope);
  return m ? strip(m[1]) : '';
}

/**
 * 课程页解析。
 *
 * 结构（原版注释）：
 *   div.chapter_unit
 *     div.catalog_title.chapter_Thats_bnt  → 章名 / 章号
 *     div.catalog_level
 *       .chapter_item[onclick="toOld('courseId','objectId','clazzId',0)"] → 知识点
 *           .catalog_sbar        → 编号 1.1
 *           .knowledgeJobCount   → 剩余未完成任务数（不是总数）
 */
export function parseCourseDetail(html: string, fallbackTitle: string): CxCourseDetail {
  const chapters: CxChapter[] = [];
  const units: TagBlock[] = splitTags(html, /<div[^>]*class="[^"]*\bchapter_unit\b[^"]*"([^>]*)>/g);

  for (const unit of units) {
    const title: string = chapterTitle(unit.body);
    if (title.length === 0) {
      continue;
    }
    const num: string = chapterNum(unit.body);

    const points: CxKnowledge[] = [];
    const items: TagBlock[] = splitTags(
      unit.body, /<div[^>]*class="[^"]*\bchapter_item\b[^"]*"([^>]*)>/g
    );
    for (const item of items) {
      const onclick: string = attr(item.attrs, 'onclick');
      if (onclick.length === 0) {
        continue;
      }
      // onclick="toOld('courseId','objectId','clazzId',0)"，取第 2 个 ''
      const ids: string[] = [];
      const re = /'(\d+)'/g;
      let im: RegExpExecArray | null = re.exec(onclick);
      while (im !== null) {
        ids.push(im[1]);
        im = re.exec(onclick);
      }
      const objectId: string = ids.length > 1 ? ids[1] : '';
      if (objectId.length === 0) {
        continue;
      }

      const numM = /class="catalog_sbar"[^>]*>([\s\S]{0,40}?)</.exec(item.body);
      const pointNum: string = numM ? strip(numM[1]) : '';

      const nameM = /class="catalog_name"[^>]*>([\s\S]{0,200}?)</.exec(item.body);
      let name: string = nameM ? strip(nameM[1]) : '';
      if (name.startsWith(pointNum) && pointNum.length > 0) {
        name = name.substring(pointNum.length).trim();
      }
      if (name.length === 0) {
        name = attr(item.attrs, 'title');
      }

      // knowledgeJobCount = 剩余未完成任务数；bntHoverTips 形如 "1unfinished"
      let unfinished: number = 0;
      const k1 = /class="knowledgeJobCount"[^>]*?value="(\d+)"/.exec(item.body);
      if (k1) {
        unfinished = Number.parseInt(k1[1], 10);
      } else {
        const k2 = /value="(\d+)"[^>]*?class="knowledgeJobCount"/.exec(item.body);
        if (k2) {
          unfinished = Number.parseInt(k2[1], 10);
        }
      }
      if (!Number.isFinite(unfinished) || unfinished < 0) {
        unfinished = 0;
      }

      points.push({
        objectId: objectId, title: name, num: pointNum, unfinished: unfinished
      } as CxKnowledge);
    }

    let chapterUnfinished: number = 0;
    for (const p of points) {
      chapterUnfinished += p.unfinished;
    }
    chapters.push({ title: title, num: num, points: points } as CxChapter);
  }

  let totalUnfinished: number = 0;
  for (const c of chapters) {
    for (const p of c.points) {
      totalUnfinished += p.unfinished;
    }
  }

  const encM = /var\s+enc\s*=\s*["']([0-9a-fA-F]{16,})["']/.exec(html);
  const enc: string = encM ? encM[1] : '';

  const titleM = /<title[^>]*>([\s\S]{0,200}?)<\/title>/.exec(html);
  let pageTitle: string = titleM ? strip(titleM[1]) : '';
  if (pageTitle.length === 0 || pageTitle === '学习通' || pageTitle.length > 60) {
    pageTitle = fallbackTitle;
  }

  let workEnc: string = '';
  const w1 = /id=["']workEnc["'][^>]*value=["']([0-9a-fA-F]{32})["']/.exec(html);
  if (w1) {
    workEnc = w1[1];
  } else {
    const w2 = /value=["']([0-9a-fA-F]{32})["'][^>]*id=["']workEnc["']/.exec(html);
    if (w2) {
      workEnc = w2[1];
    }
  }

  return {
    title: pageTitle, unfinished: totalUnfinished, enc: enc,
    workEnc: workEnc, chapters: chapters
  } as CxCourseDetail;
}

/**
 * 一节里的任务点 tab。
 * 结构：div#prev_tab > ul.prev_ul > li[title][cardid][onclick=changeDisplayContent(n,...)]
 */
export function parseJobUnits(html: string): CxJobUnit[] {
  const area: string = between(html, /id="prev_tab"/, /<\/ul>/);
  const scope: string = area.length > 0 ? area : html;
  const lis: TagBlock[] = splitTags(scope, /<li([^>]*)>/g);
  const out: CxJobUnit[] = [];
  for (const li of lis) {
    let title: string = attr(li.attrs, 'title');
    if (title.length === 0) {
      const m = /class="spanText"[^>]*>([\s\S]{0,100}?)</.exec(li.body);
      title = m ? strip(m[1]) : '';
    }
    if (title.length === 0) {
      continue;
    }
    const onclick: string = attr(li.attrs, 'onclick');
    const im = /changeDisplayContent\((\d+)/.exec(onclick);
    out.push({
      title: title,
      cardId: attr(li.attrs, 'cardid'),
      index: im ? Number.parseInt(im[1], 10) : 0
    } as CxJobUnit);
  }
  return out;
}

// ---------------- 作业列表（ChaoxingAppWorkParser.kt） ----------------

export interface CxWorkPage {
  items: CxWorkItem[];
  totalPage: number;
}

/**
 * 结构：ul.nav > li[data=详情地址]
 *   p       → 作业名称
 *   span    → 未交 / 已完成
 *   span.fr → 剩余8小时25分钟
 *   input#totalPage
 */
export function parseWorkPage(html: string): CxWorkPage {
  let totalPage: number = 1;
  const tp1 = /id=["']totalPage["'][^>]*value=["'](\d+)["']/.exec(html);
  if (tp1) {
    totalPage = Number.parseInt(tp1[1], 10);
  } else {
    const tp2 = /value=["'](\d+)["'][^>]*id=["']totalPage["']/.exec(html);
    if (tp2) {
      totalPage = Number.parseInt(tp2[1], 10);
    }
  }
  if (!Number.isFinite(totalPage) || totalPage < 1) {
    totalPage = 1;
  }

  const items: CxWorkItem[] = [];
  const lis: TagBlock[] = splitTags(html, /<li([^>]*\sdata="[^"]*"[^>]*)>/g);
  for (const li of lis) {
    const nameM = /<p[^>]*>([\s\S]{0,300}?)<\/p>/.exec(li.body);
    const name: string = nameM ? strip(nameM[1]) : '';
    if (name.length === 0) {
      continue;
    }
    let remaining: string = '';
    const remM = /<span[^>]*class="[^"]*\bfr\b[^"]*"[^>]*>([\s\S]{0,80}?)<\/span>/.exec(li.body);
    if (remM) {
      remaining = strip(remM[1]);
    }
    let status: string = '';
    const stM = /<span((?:(?!class="[^"]*\bfr\b)[^>])*)>([\s\S]{0,80}?)<\/span>/.exec(li.body);
    if (stM) {
      status = strip(stM[2]);
    }
    items.push({
      name: name, status: status, remaining: remaining,
      url: attr(li.attrs, 'data'), courseName: ''
    } as CxWorkItem);
  }
  return { items: items, totalPage: totalPage } as CxWorkPage;
}

/** 「剩余8小时25分钟」→ 秒，用于排序；无剩余时间返回 Number.MAX_SAFE_INTEGER */
export function parseRemainSeconds(text: string): number {
  if (text.length === 0) {
    return Number.MAX_SAFE_INTEGER;
  }
  let sec: number = 0;
  const d = /(\d+)\s*天/.exec(text);
  if (d) {
    sec += Number.parseInt(d[1], 10) * 86400;
  }
  const h = /(\d+)\s*小时/.exec(text);
  if (h) {
    sec += Number.parseInt(h[1], 10) * 3600;
  }
  const mi = /(\d+)\s*分钟/.exec(text);
  if (mi) {
    sec += Number.parseInt(mi[1], 10) * 60;
  }
  return sec === 0 ? Number.MAX_SAFE_INTEGER : sec;
}

// ---------------- 考试列表（ChaoxingExamParser.kt） ----------------

/** 从 aria-label 里取冒号后的值 */
function pickLabel(attrs: string, prefix: string): string {
  const label: string = attr(attrs, 'aria-label');
  if (label.indexOf(prefix) < 0) {
    return '';
  }
  const idx: number = label.indexOf(':') >= 0 ? label.indexOf(':') : label.indexOf('：');
  return idx >= 0 ? label.substring(idx + 1).trim() : '';
}

function splitTime(text: string): string[] {
  let parts: string[] = [];
  if (text.indexOf(';至;') >= 0) {
    parts = text.split(';至;');
  } else if (text.indexOf(' To ') >= 0) {
    parts = text.split(' To ');
  } else if (text.indexOf('至') >= 0) {
    parts = text.split('至');
  }
  if (parts.length < 2) {
    return ['', ''];
  }
  return [parts[0].trim(), parts[1].trim()];
}

function normalizeUrl(path: string): string {
  const p: string = path.trim();
  if (p.length === 0) {
    return '';
  }
  if (p.startsWith('http://') || p.startsWith('https://')) {
    return p;
  }
  if (p.startsWith('//')) {
    return 'https:' + p;
  }
  if (p.startsWith('/')) {
    return 'https://mooc1.chaoxing.com' + p;
  }
  return 'https://mooc1.chaoxing.com/' + p;
}

interface CxCell {
  attrs: string;
  body: string;
}

/**
 * 结构：table.dataTable > tr.dataTr > td[aria-label]
 *   td[1] 名称  td[2] 时间  td[6] 作答状态  td[7] 分数  td[9] 操作(onclick=go('/exam-ans/...'))
 */
export function parseExams(html: string): CxExamItem[] {
  const out: CxExamItem[] = [];
  const rows: TagBlock[] = splitTags(html, /<tr[^>]*class="[^"]*\bdataTr\b[^"]*"([^>]*)>/g);
  for (const row of rows) {
    const cells: CxCell[] = [];
    const re = /<td([^>]*)>([\s\S]*?)<\/td>/g;
    let cm: RegExpExecArray | null = re.exec(row.body);
    while (cm !== null) {
      cells.push({ attrs: cm[1], body: cm[2] } as CxCell);
      cm = re.exec(row.body);
    }
    if (cells.length < 3) {
      continue;
    }
    let name: string = pickLabel(cells[1].attrs, '考试名称');
    if (name.length === 0) {
      name = strip(cells[1].body);
    }
    if (name.length === 0) {
      continue;
    }
    const timeText: string = cells.length > 2 ? strip(cells[2].body) : '';
    const parts: string[] = splitTime(timeText);

    let statusText: string = cells.length > 6 ? pickLabel(cells[6].attrs, '作答状态') : '';
    if (statusText.length === 0 && cells.length > 6) {
      const lbl: string = attr(cells[6].attrs, 'aria-label');
      const idx: number = lbl.indexOf(':');
      statusText = idx >= 0 ? lbl.substring(idx + 1).trim() : strip(cells[6].body);
    }

    // 分数只认纯数字，"---" 表示没出成绩
    const rawScore: string = cells.length > 7 ? strip(cells[7].body) : '';
    const score: string = /^\d+(\.\d+)?$/.test(rawScore) ? rawScore : '';

    // 真实地址在 onclick="go('/exam-ans/...')"
    let url: string = '';
    const go = /go\('([^']+)'/.exec(row.body);
    if (go) {
      url = normalizeUrl(decodeEntities(go[1]));
    }

    out.push({
      name: name, timeText: timeText, startTime: parts[0], endTime: parts[1],
      statusText: statusText, score: score, url: url
    } as CxExamItem);
  }
  return out;
}

/** 排序：纯按开考时间倒序，晚开考的排最前（对齐原版 sortForDisplay） */
export function sortExamsForDisplay(exams: CxExamItem[]): CxExamItem[] {
  const copy: CxExamItem[] = exams.slice();
  copy.sort((a: CxExamItem, b: CxExamItem): number => {
    const ta: string = a.startTime.length > 0 ? a.startTime : '0000-00-00 00:00';
    const tb: string = b.startTime.length > 0 ? b.startTime : '0000-00-00 00:00';
    if (ta < tb) {
      return 1;
    }
    if (ta > tb) {
      return -1;
    }
    return 0;
  });
  return copy;
}

// ---------------- 课程资料（ChaoxingMaterialParser.kt） ----------------

/**
 * 结构：每个条目一个 <ul class="dataBody_td">
 *   dataname / type / id / isdown / objectid / url 都在标签属性里
 */
export function parseMaterials(html: string): CxMaterialItem[] {
  const out: CxMaterialItem[] = [];
  const uls: TagBlock[] = splitTags(
    html, /<ul([^>]*class="[^"]*\bdataBody_td\b[^"]*"[^>]*)>/g
  );
  for (const ul of uls) {
    const name: string = attr(ul.attrs, 'dataname');
    const type: string = attr(ul.attrs, 'type');
    let realName: string = name;
    if (realName.length === 0) {
      const m = /class="rename_title"[^>]*>([\s\S]{0,300}?)</.exec(ul.body);
      realName = m ? strip(m[1]) : '';
    }
    if (realName.length === 0) {
      continue;
    }
    out.push({
      name: realName,
      type: type,
      dataId: attr(ul.attrs, 'id'),
      objectId: attr(ul.attrs, 'objectid'),
      downloadable: attr(ul.attrs, 'isdown') === '1',
      thumbUrl: attr(ul.attrs, 'url').replace(/&amp;/g, '&')
    } as CxMaterialItem);
  }
  return out;
}
