import { formBindingData, FormExtensionAbility, formInfo, formProvider } from '@kit.FormKit';
import { Want } from '@kit.AbilityKit';
import dataPreferences from '@ohos.data.preferences';

/**
 * 桌面卡片提供者 —— 展示今日第一节课。
 * 卡片进程读取应用沙箱内同一个 Preferences 文件（与主 App 共享）。
 */
interface FormCardData {
  title: string;
  course: string;
  time: string;
  room: string;
}

export default class EntryFormAbility extends FormExtensionAbility {
  private emptyData(): FormCardData {
    const d: FormCardData = {
      title: '今日课表',
      course: '打开 App 导入课表',
      time: '',
      room: ''
    };
    return d;
  }

  /** 读取今日课程数据（异步） */
  private async loadData(): Promise<FormCardData> {
    const data: FormCardData = this.emptyData();
    try {
      const prefs: dataPreferences.Preferences = await dataPreferences.getPreferences(this.context, 'schedule8319');
      const coursesJson: string = await prefs.get('courses_json', '[]') as string;
      const courses: CourseLite[] = JSON.parse(coursesJson) as CourseLite[];
      const settingsJson: string = await prefs.get('settings_json', '') as string;

      const week: number = this.currentWeek(settingsJson);
      const day: number = this.currentDayOfWeek();
      const dayChars: string[] = ['一', '二', '三', '四', '五', '六', '日'];
      const dayName: string = `周${dayChars[day - 1]}`;
      data.title = `${dayName} · 第${week}周`;

      let first: CourseLite | null = null;
      let minPeriod: number = 999;
      for (const c of courses) {
        if (c.weekNumber === week && c.dayOfWeek === day && c.startPeriod < minPeriod) {
          minPeriod = c.startPeriod;
          first = c;
        }
      }

      if (first !== null) {
        data.course = first.name;
        data.time = `第${first.startPeriod}-${first.endPeriod}节`;
        data.room = first.classroom;
      } else {
        data.course = '今天没有课';
        data.time = '好好休息～';
        data.room = '';
      }
    } catch (e) {
      // 读不到数据就保持空态，不影响主 App
    }
    return data;
  }

  /** 异步刷新指定卡片实例 */
  private async pushToForm(formId: string): Promise<void> {
    const data: FormCardData = await this.loadData();
    try {
      await formProvider.updateForm(formId, formBindingData.createFormBindingData(data as Object));
    } catch (e) {
      // 卡片可能已被移除，忽略
    }
  }

  onAddForm(want: Want): formBindingData.FormBindingData {
    const formId: string = String(want.parameters?.['ohos.extra.param.key.form_identity'] ?? '');
    if (formId.length > 0) {
      this.pushToForm(formId);
    }
    return formBindingData.createFormBindingData(this.emptyData());
  }

  private currentDayOfWeek(): number {
    const d: number = new Date().getDay();
    return d === 0 ? 7 : d;
  }

  private currentWeek(settingsJson: string): number {
    if (settingsJson.length === 0) {
      return 1;
    }
    try {
      const s: SettingsLite = JSON.parse(settingsJson) as SettingsLite;
      if (s.startDate <= 0) {
        return 1;
      }
      const now: number = new Date().getTime();
      const diff: number = Math.floor((now - s.startDate) / (7 * 24 * 3600 * 1000)) + 1;
      if (diff < 1) {
        return 1;
      }
      if (diff > s.maxWeeks) {
        return s.maxWeeks;
      }
      return diff;
    } catch (e) {
      return 1;
    }
  }

  onUpdateForm(formId: string): void {
    this.pushToForm(formId);
  }

  onCastToNormalForm(formId: string): void {
  }

  onChangeFormVisibility(newStatus: Record<string, number>): void {
  }

  onFormEvent(formId: string, message: string): void {
  }

  onRemoveForm(formId: string): void {
  }

  onAcquireFormState(want: Want): formInfo.FormState {
    return formInfo.FormState.READY;
  }
}

interface CourseLite {
  name: string;
  classroom: string;
  dayOfWeek: number;
  weekNumber: number;
  startPeriod: number;
  endPeriod: number;
}

interface SettingsLite {
  startDate: number;
  maxWeeks: number;
}
