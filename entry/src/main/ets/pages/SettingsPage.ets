import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { courseStore } from '../model/Store';
import { SemesterSettings, PeriodTime, defaultSettings } from '../model/Course';
import { C_BG, C_SURFACE, C_INK, C_INK_SOFT, C_LINE, C_ACCENT } from '../ui/Theme';

@Entry
@Component
struct SettingsPage {
  @State draft: SemesterSettings = defaultSettings();
  @State showTimes: boolean = false;

  private copyPeriod(p: PeriodTime): PeriodTime {
    return { period: p.period, startTime: p.startTime, endTime: p.endTime } as PeriodTime;
  }

  aboutToAppear(): void {
    const s: SemesterSettings = courseStore.settings;
    const times: PeriodTime[] = [];
    for (const p of s.periodTimes) {
      times.push(this.copyPeriod(p));
    }
    this.draft = {
      startDate: s.startDate,
      endDate: s.endDate,
      maxWeeks: s.maxWeeks,
      periodTimes: times,
      showWeekend: s.showWeekend
    } as SemesterSettings;
  }

  private dateLabel(ts: number): string {
    if (ts <= 0) {
      return '未设置（按默认规则）';
    }
    const d: Date = new Date(ts);
    return `${d.getFullYear()}年${d.getMonth() + 1}月${d.getDate()}日`;
  }

  private async save(): Promise<void> {
    await courseStore.saveSettings(this.draft);
    promptAction.showToast({ message: '设置已保存' });
    router.back();
  }

  private pickStartDate(): void {
    const current: Date = this.draft.startDate > 0 ? new Date(this.draft.startDate) : new Date();
    DatePickerDialog.show({
      start: new Date(2020, 0, 1),
      end: new Date(2035, 11, 31),
      selected: current,
      onAccept: (value: DatePickerResult) => {
        const d: Date = new Date(value.year, value.month, value.day, 0, 0, 0, 0);
        this.draft.startDate = d.getTime();
      }
    });
  }

  private confirmClear(): void {
    AlertDialog.show({
      title: '清空所有课程',
      message: '此操作不可恢复，确定继续吗？',
      primaryButton: {
        value: '取消',
        action: () => {}
      },
      secondaryButton: {
        value: '清空',
        action: () => {
          courseStore.clearAll().then(() => {
            promptAction.showToast({ message: '已清空' });
          });
        }
      }
    });
  }

  build() {
    Column() {
      Row() {
        Text('‹')
          .fontSize(28)
          .fontColor(C_INK)
          .width(44)
          .onClick(() => router.back())
        Text('设置')
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor(C_INK)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        Text('')
          .width(44)
      }
      .width('100%')
      .height(52)
      .backgroundColor(C_SURFACE)
      .alignItems(VerticalAlign.Center)

      Scroll() {
        Column() {
          Text('学期设置')
            .fontSize(13)
            .fontColor(C_INK_SOFT)
            .width('100%')
            .padding({ left: 16, top: 18, bottom: 8 })

          Column() {
            Row() {
              Column() {
                Text('开学日期')
                  .fontSize(14)
                  .fontColor(C_INK)
                Text('用于计算当前周次')
                  .fontSize(11)
                  .fontColor(C_INK_SOFT)
                  .margin({ top: 2 })
              }
              .alignItems(HorizontalAlign.Start)
              Blank()
              Text(this.dateLabel(this.draft.startDate))
                .fontSize(12)
                .fontColor(C_INK_SOFT)
            }
            .width('100%')
            .padding(14)
            .onClick(() => this.pickStartDate())

            Row() {
              Text('最大周数')
                .fontSize(14)
                .fontColor(C_INK)
                .width(90)
              Slider({
                value: this.draft.maxWeeks,
                min: 5,
                max: 30,
                step: 1,
                style: SliderStyle.OutSet
              })
                .layoutWeight(1)
                .onChange((v: number, mode: SliderChangeMode) => {
                  this.draft.maxWeeks = Math.round(v);
                })
              Text(`${this.draft.maxWeeks}周`)
                .fontSize(13)
                .fontColor(C_INK_SOFT)
                .width(42)
            }
            .width('100%')
            .padding({ left: 14, right: 14, top: 10, bottom: 14 })
          }
          .width('100%')
          .backgroundColor(C_SURFACE)
          .borderRadius(12)
          .margin({ left: 12, right: 12 })

          Text('节次时间')
            .fontSize(13)
            .fontColor(C_INK_SOFT)
            .width('100%')
            .padding({ left: 16, top: 18, bottom: 8 })

          Column() {
            ForEach(this.draft.periodTimes, (p: PeriodTime, idx: number) => {
              Row() {
                Text(`第${idx + 1}节`)
                  .fontSize(13)
                  .fontColor(C_INK)
                  .width(60)
                TextInput({ text: p.startTime })
                  .fontSize(13)
                  .width(80)
                  .backgroundColor(C_BG)
                  .onChange((v: string) => { this.draft.periodTimes[idx].startTime = v; })
                Text('–')
                  .fontSize(13)
                  .fontColor(C_INK_SOFT)
                  .margin({ left: 8, right: 8 })
                TextInput({ text: p.endTime })
                  .fontSize(13)
                  .width(80)
                  .backgroundColor(C_BG)
                  .onChange((v: string) => { this.draft.periodTimes[idx].endTime = v; })
              }
              .width('100%')
              .padding({ left: 14, right: 14, top: 8, bottom: 8 })
            }, (p: PeriodTime) => p.period.toString())
          }
          .width('100%')
          .backgroundColor(C_SURFACE)
          .borderRadius(12)
          .margin({ left: 12, right: 12 })

          Text('数据')
            .fontSize(13)
            .fontColor(C_INK_SOFT)
            .width('100%')
            .padding({ left: 16, top: 18, bottom: 8 })
          Row() {
            Text('清空所有课程')
              .fontSize(14)
              .fontColor('#FFC0392B')
            Blank()
            Text('›')
              .fontSize(18)
              .fontColor(C_INK_SOFT)
          }
          .width('100%')
          .padding(14)
          .backgroundColor(C_SURFACE)
          .borderRadius(12)
          .margin({ left: 12, right: 12 })
          .onClick(() => this.confirmClear())

          Column() {
            Text('江理课程表 · 鸿蒙版')
              .fontSize(13)
              .fontColor(C_INK)
            Text('基于 8319Schedule 复刻 · GPL-3.0 许可')
              .fontSize(11)
              .fontColor(C_INK_SOFT)
              .margin({ top: 4 })
            Text('原始数据仓库：github.com/feng114514-int/8319Schedule')
              .fontSize(10)
              .fontColor(C_INK_SOFT)
              .margin({ top: 4 })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Center)
          .padding({ top: 24, bottom: 20 })
        }
        .width('100%')
      }
      .width('100%')
      .layoutWeight(1)
      .scrollable(ScrollDirection.Vertical)

      Button('保存设置')
        .width('calc(100% - 32px)')
        .height(46)
        .backgroundColor(C_ACCENT)
        .fontColor(C_SURFACE)
        .fontSize(16)
        .borderRadius(10)
        .margin({ bottom: 20 })
        .onClick(() => this.save())
    }
    .width('100%')
    .height('100%')
    .backgroundColor(C_BG)
  }
}
