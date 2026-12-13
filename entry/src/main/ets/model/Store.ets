import dataPreferences from '@ohos.data.preferences';
import { CourseItem, SemesterSettings, defaultSettings } from './Course';
import { Exam, Score, TrainingPlan } from './OtherInfo';

/**
 * 本地持久化 —— 对应 Kotlin Room + DataStore
 * Room(课程列表) 与 DataStore(设置) 统一落到 Preferences，
 * 单机课程表数据量小（<2000 条），JSON 序列化足够，避免引入关系型数据库依赖。
 */
const STORE_NAME: string = 'schedule8319';
const KEY_COURSES: string = 'courses_json';
const KEY_SETTINGS: string = 'settings_json';
const KEY_NEXT_ID: string = 'next_id';
const KEY_EXAMS: string = 'exams_json';
const KEY_SCORES: string = 'scores_json';
const KEY_PLANS: string = 'plans_json';

export class CourseStore {
  private prefs: dataPreferences.Preferences | null = null;
  private initialized: boolean = false;

  courses: CourseItem[] = [];
  settings: SemesterSettings = defaultSettings();
  nextId: number = 1;

  exams: Exam[] = [];
  scores: Score[] = [];
  plans: TrainingPlan[] = [];

  async init(context: Context): Promise<void> {
    if (this.initialized) {
      return;
    }
    this.prefs = await dataPreferences.getPreferences(context, STORE_NAME);
    await this.load();
    this.initialized = true;
  }

  async load(): Promise<void> {
    if (!this.prefs) {
      return;
    }
    try {
      const coursesJson: string = await this.prefs.get(KEY_COURSES, '[]') as string;
      const parsed: CourseItem[] = JSON.parse(coursesJson) as CourseItem[];
      this.courses = Array.isArray(parsed) ? parsed : [];

      const settingsJson: string = await this.prefs.get(KEY_SETTINGS, '') as string;
      if (settingsJson.length > 0) {
        const s: SemesterSettings = JSON.parse(settingsJson) as SemesterSettings;
        this.settings = s ? s : defaultSettings();
      } else {
        this.settings = defaultSettings();
      }

      this.nextId = Number(await this.prefs.get(KEY_NEXT_ID, 1));
      if (!Number.isFinite(this.nextId) || this.nextId < 1) {
        this.nextId = this.courses.length + 1;
      }

      const examsJson: string = await this.prefs.get(KEY_EXAMS, '[]') as string;
      const parsedExams: Exam[] = JSON.parse(examsJson) as Exam[];
      this.exams = Array.isArray(parsedExams) ? parsedExams : [];

      const scoresJson: string = await this.prefs.get(KEY_SCORES, '[]') as string;
      const parsedScores: Score[] = JSON.parse(scoresJson) as Score[];
      this.scores = Array.isArray(parsedScores) ? parsedScores : [];

      const plansJson: string = await this.prefs.get(KEY_PLANS, '[]') as string;
      const parsedPlans: TrainingPlan[] = JSON.parse(plansJson) as TrainingPlan[];
      this.plans = Array.isArray(parsedPlans) ? parsedPlans : [];
    } catch (e) {
      this.courses = [];
      this.settings = defaultSettings();
      this.nextId = 1;
      this.exams = [];
      this.scores = [];
      this.plans = [];
    }
  }

  private async flush(): Promise<void> {
    if (!this.prefs) {
      return;
    }
    await this.prefs.put(KEY_COURSES, JSON.stringify(this.courses));
    await this.prefs.put(KEY_SETTINGS, JSON.stringify(this.settings));
    await this.prefs.put(KEY_NEXT_ID, this.nextId);
    await this.prefs.put(KEY_EXAMS, JSON.stringify(this.exams));
    await this.prefs.put(KEY_SCORES, JSON.stringify(this.scores));
    await this.prefs.put(KEY_PLANS, JSON.stringify(this.plans));
    await this.prefs.flush();
  }

  async add(course: CourseItem): Promise<void> {
    course.id = this.nextId++;
    this.courses.push(course);
    await this.flush();
  }

  async update(course: CourseItem): Promise<void> {
    for (let i: number = 0; i < this.courses.length; i++) {
      if (this.courses[i].id === course.id) {
        this.courses[i] = course;
        break;
      }
    }
    await this.flush();
  }

  async remove(id: number): Promise<void> {
    this.courses = this.courses.filter((c: CourseItem) => c.id !== id);
    await this.flush();
  }

  /** 删除同一 groupId 的所有周次实例 */
  async removeGroup(groupId: string): Promise<void> {
    this.courses = this.courses.filter((c: CourseItem) => c.groupId !== groupId);
    await this.flush();
  }

  async saveSettings(settings: SemesterSettings): Promise<void> {
    this.settings = settings;
    await this.flush();
  }

  /** 批量替换全部课程（导入用），为无 id 的解析结果分配连续 id */
  async replaceAll(courses: CourseItem[]): Promise<void> {
    this.courses = courses.slice();
    let next: number = 1;
    for (const c of this.courses) {
      c.id = next++;
    }
    this.nextId = next;
    await this.flush();
  }

  async clearAll(): Promise<void> {
    this.courses = [];
    this.nextId = 1;
    await this.flush();
  }

  coursesForWeek(week: number): CourseItem[] {
    return this.courses.filter((c: CourseItem) => c.weekNumber === week);
  }

  async importExams(exams: Exam[]): Promise<void> {
    this.exams = exams.slice();
    await this.flush();
  }

  async importScores(scores: Score[]): Promise<void> {
    this.scores = scores.slice();
    await this.flush();
  }

  async importPlans(plans: TrainingPlan[]): Promise<void> {
    this.plans = plans.slice();
    await this.flush();
  }
}

export const courseStore: CourseStore = new CourseStore();
