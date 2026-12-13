/**
 * 学习通数据模型 —— 逐字段对齐原版 data/Chaoxing*.kt 的 data class
 * 原版位置：_reference/8319Schedule-main/app/src/main/java/com/example/a8319schedule/data/
 */

/** 课程（对齐 ChaoxingService.kt CxCourseItem） */
export interface CxCourseItem {
  name: string;
  teacher: string;
  courseId: string;
  clazzId: string;
  cpi: string;
  /** 课程平台标记：4=通识课(tsjy)，5=普通课程(mooc1)。空则按普通课处理 */
  appInfo: string;
}

/** 课程学习页（含章节、任务点、作业、考试、资料入口） */
export function cxStudyUrl(c: CxCourseItem): string {
  return 'https://mooc1.chaoxing.com/mooc-ans/visit/stucoursemiddle'
    + '?courseid=' + c.courseId
    + '&clazzid=' + c.clazzId
    + '&vc=1&cpi=' + c.cpi
    + '&ismooc2=1&v=2&t=' + Date.now();
}

/** 作业（对齐 ChaoxingAppWorkParser.kt CxWorkItem） */
export interface CxWorkItem {
  name: string;
  /** 未交 / 已完成 */
  status: string;
  /** 剩余8小时25分钟 */
  remaining: string;
  url: string;
  /** 聚合时带上课程名，原版用 Pair<String, CxWorkItem> */
  courseName: string;
}

/** 考试（对齐 ChaoxingExamParser.kt CxExamItem） */
export interface CxExamItem {
  name: string;
  /** 形如 2026-06-16 15:46 To 2026-06-25 16:46 */
  timeText: string;
  startTime: string;
  endTime: string;
  /** 作答状态：未交/已交/已批阅/已过期 */
  statusText: string;
  score: string;
  url: string;
}

/** 资料条目（对齐 ChaoxingMaterialParser.kt CxMaterialItem） */
export interface CxMaterialItem {
  name: string;
  /** 原始 type：zt=文件 / tch-courseware=教师课件 / afolder=文件夹 */
  type: string;
  dataId: string;
  objectId: string;
  downloadable: boolean;
  thumbUrl: string;
}

/** 知识点（任务点）。学习通只给「剩余未完成数」，不给总数 */
export interface CxKnowledge {
  objectId: string;
  title: string;
  num: string;
  unfinished: number;
}

/** 章 */
export interface CxChapter {
  title: string;
  num: string;
  points: CxKnowledge[];
}

/** 课程详情 */
export interface CxCourseDetail {
  title: string;
  unfinished: number;
  enc: string;
  workEnc: string;
  chapters: CxChapter[];
}

/** 一节里的任务点 tab */
export interface CxJobUnit {
  title: string;
  cardId: string;
  index: number;
}

/** 课程图标：原版按课程名首字取色，这里给一组固定的低饱和色 */
const COURSE_TINTS: string[] = [
  '#FFE54728', '#FF286CAB', '#FF3E8E6E', '#FFB4691E',
  '#FF8A4E9E', '#FF4A6FA5', '#FFA8462E', '#FF5E7A2E'
];

export function courseTint(name: string): string {
  let h: number = 0;
  for (let i = 0; i < name.length; i++) {
    h = (h * 31 + name.charCodeAt(i)) & 0x7FFFFFFF;
  }
  return COURSE_TINTS[h % COURSE_TINTS.length];
}
