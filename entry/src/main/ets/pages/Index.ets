import router from '@ohos.router';
import { courseStore } from '../model/Store';
import { CourseItem, SemesterSettings, defaultSettings, timeRangeText, DEFAULT_PERIOD_TIMES, PeriodTime } from '../model/Course';
import { calculateCurrentWeek, weekDates, WEEK_LABELS, chineseNumber } from '../model/WeekCalculator';
import { CourseCardView } from '../components/CourseCard';
import { C_BG, C_SURFACE, C_INK, C_INK_SOFT, C_LINE, C_ACCENT, C_ACCENT_SOFT } from '../ui/Theme';

@Entry
@Component
struct Index {
  @State week: number = 1;
  @State courses: CourseItem[] = [];
  @State settings: SemesterSettings = defaultSettings();
  @State dates: string[] = [];
  @State activeTab: number = 0;
  @State showAllWeeks: boolean = false;

  aboutToAppear(): void {
    this.refresh();
  }

  onPageShow(): void {
    this.refresh();
  }

  private async refresh(): Promise<void> {
    await courseStore.load();
    this.settings = courseStore.settings;
    this.courses = courseStore.courses.slice();
    const realWeek: number = calculateCurrentWeek(this.settings.startDate, this.settings.maxWeeks);
    if (this.week < 1 || this.week > this.settings.maxWeeks) {
      this.week = realWeek;
    }
    this.dates = weekDates(this.settings.startDate, this.week);
  }

  private changeWeek(delta: number): void {
    let w: number = this.week + delta;
    if (w < 1) {
      w = 1;
    }
    if (w > this.settings.maxWeeks) {
      w = this.settings.maxWeeks;
    }
    this.week = w;
    this.dates = weekDates(this.settings.startDate, w);
  }

  private goWeek(week: number): void {
    this.week = week;
    this.dates = weekDates(this.settings.startDate, week);
    this.showAllWeeks = false;
  }

  private openEditor(course?: CourseItem): void {
    const id: number = course ? course.id : 0;
    const defaultDay: number = 1;
    router.pushUrl({
      url: 'pages/CourseEditor',
      params: { id: id, week: this.week, day: defaultDay }
    });
  }

  private coursesForCell(day: number, period: number): CourseItem[] {
    const weekCourses: CourseItem[] = this.courses.filter(
      (c: CourseItem) => c.weekNumber === this.week && c.dayOfWeek === day
    );
    return weekCourses.filter(
      (c: CourseItem) => c.startPeriod <= period && c.endPeriod >= period
    );
  }

  @Builder
  weekPicker() {
    Column() {
      Row() {
        Text('选择周次')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(C_INK)
        Blank()
        Text('关闭')
          .fontSize(14)
          .fontColor(C_ACCENT)
          .onClick(() => { this.showAllWeeks = false; })
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 14, bottom: 10 })

      Grid() {
        ForEach(this.weekNumbers(),
          (w: number) => {
            GridItem() {
              Text(`第${w}周`)
                .fontSize(13)
                .fontColor(w === this.week ? C_SURFACE : C_INK)
                .padding({ left: 8, right: 8, top: 8, bottom: 8 })
                .backgroundColor(w === this.week ? C_ACCENT : C_ACCENT_SOFT)
                .borderRadius(8)
                .onClick(() => this.goWeek(w))
            }
          }, (w: number) => w.toString())
      }
      .columnsTemplate('1fr 1fr 1fr 1fr 1fr')
      .rowsGap(8)
      .columnsGap(8)
      .padding({ left: 18, right: 18, bottom: 20 })
    }
    .width('100%')
    .backgroundColor(C_SURFACE)
    .borderRadius({ topLeft: 16, topRight: 16 })
  }

  @Builder
  scheduleView() {
    Column() {
      // 顶部标题与周次切换
      Row() {
        Column() {
          Text('江理课程表')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(C_INK)
          Text(this.dates.length > 0 ? `${this.dates[0]} - ${this.dates[6]}` : '')
            .fontSize(12)
            .fontColor(C_INK_SOFT)
            .margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start)

        Blank()

        Text('导入')
          .fontSize(13)
          .fontColor(C_ACCENT)
          .padding({ left: 10, right: 10 })
          .onClick(() => router.pushUrl({ url: 'pages/ImportPage' }))

        Row() {
          Text('‹')
            .fontSize(24)
            .fontColor(C_INK)
            .padding({ left: 10, right: 10 })
            .onClick(() => this.changeWeek(-1))
          Text(`第${chineseNumber(this.week)}周`)
            .fontSize(14)
            .fontColor(C_INK)
            .padding({ left: 4, right: 4 })
            .onClick(() => { this.showAllWeeks = true; })
          Text('›')
            .fontSize(24)
            .fontColor(C_INK)
            .padding({ left: 10, right: 10 })
            .onClick(() => this.changeWeek(1))
        }
        .backgroundColor(C_SURFACE)
        .borderRadius(20)
        .height(36)
        .alignItems(VerticalAlign.Center)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 10 })

      // 表头
      Row() {
        Text('')
          .width(38)
        ForEach(WEEK_LABELS, (label: string, idx: number) => {
          Column() {
            Text(label.replace('周', ''))
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(C_INK)
            Text(this.dates.length > idx ? this.dates[idx] : '')
              .fontSize(10)
              .fontColor(C_INK_SOFT)
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)
        }, (label: string) => label)
      }
      .width('100%')
      .padding({ left: 12, right: 12, bottom: 6 })
      .backgroundColor(C_SURFACE)
      .borderRadius({ topLeft: 12, topRight: 12 })

      // 课表主体：5 大节 x 7 天
      ForEach(DEFAULT_PERIOD_TIMES, (p: PeriodTime, row: number) => {
        Row() {
          Column() {
            Text(`${row + 1}`)
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(C_INK)
            Text(p.startTime)
              .fontSize(9)
              .fontColor(C_INK_SOFT)
            Text(p.endTime)
              .fontSize(9)
              .fontColor(C_INK_SOFT)
          }
          .width(38)
          .height(78)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)

          ForEach(WEEK_LABELS, (label: string, day: number) => {
            Stack() {
              ForEach(this.coursesForCell(day + 1, row + 1), (c: CourseItem) => {
                CourseCardView({
                  course: c,
                  onTap: (item: CourseItem) => this.openEditor(item)
                })
              }, (c: CourseItem) => c.id.toString())
            }
            .layoutWeight(1)
            .height(78)
            .border({ width: { right: 1, bottom: 1 }, color: C_LINE })
            .onClick(() => {
              router.pushUrl({
                url: 'pages/CourseEditor',
                params: { id: 0, week: this.week, day: day + 1, period: row + 1 }
              });
            })
          }, (label: string) => label)
        }
        .width('100%')
      }, (p: PeriodTime) => p.period.toString())

      Text(`共 ${this.coursesForWeekCount()} 条课程 · 第${chineseNumber(this.week)}周`)
        .fontSize(11)
        .fontColor(C_INK_SOFT)
        .margin({ top: 12, bottom: 4 })
        .width('100%')
        .textAlign(TextAlign.Center)
    }
    .width('100%')
    .backgroundColor(C_SURFACE)
    .borderRadius(12)
    .margin({ left: 12, right: 12, top: 4, bottom: 16 })
    .padding({ bottom: 12 })
  }

  private weekNumbers(): number[] {
    const result: number[] = [];
    for (let i: number = 1; i <= this.settings.maxWeeks; i++) {
      result.push(i);
    }
    return result;
  }

  private coursesForWeekCount(): number {
    return this.courses.filter((c: CourseItem) => c.weekNumber === this.week).length;
  }

  @Builder
  listView() {
    Column() {
      Row() {
        Text('课程列表')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor(C_INK)
        Blank()
        Text(`${this.courses.length} 条`)
          .fontSize(13)
          .fontColor(C_INK_SOFT)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 14, bottom: 8 })

      if (this.courses.length === 0) {
        Column() {
          Text('还没有课程')
            .fontSize(15)
            .fontColor(C_INK_SOFT)
          Text('点击右下角 + 添加第一门课程')
            .fontSize(12)
            .fontColor(C_INK_SOFT)
            .margin({ top: 6 })
        }
        .width('100%')
        .height(180)
        .justifyContent(FlexAlign.Center)
      } else {
        List() {
          ForEach(this.courses, (c: CourseItem) => {
            ListItem() {
              Row() {
                Column() {
                  Text(c.name)
                    .fontSize(14)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(C_INK)
                  Text(`第${c.weekNumber}周 · 周${WEEK_LABELS[c.dayOfWeek - 1].replace('周', '')} · ${timeRangeText(c.startPeriod, c.endPeriod)}`)
                    .fontSize(11)
                    .fontColor(C_INK_SOFT)
                    .margin({ top: 3 })
                  if (c.classroom.length > 0) {
                    Text(c.classroom + (c.teacher.length > 0 ? ` · ${c.teacher}` : ''))
                      .fontSize(11)
                      .fontColor(C_INK_SOFT)
                      .margin({ top: 2 })
                  }
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                Text('›')
                  .fontSize(20)
                  .fontColor(C_INK_SOFT)
              }
              .width('100%')
              .padding(14)
              .backgroundColor(C_SURFACE)
              .borderRadius(10)
              .onClick(() => router.pushUrl({ url: 'pages/CourseEditor', params: { id: c.id } }))
            }
          }, (c: CourseItem) => c.id.toString())
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 12, right: 12 })
      }
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  moreView() {
    Column() {
      Text('更多')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor(C_INK)
        .width('100%')
        .padding({ left: 16, right: 16, top: 14, bottom: 10 })

      Column() {
        Row() {
          Column() {
            Text('课表分享码')
              .fontSize(15)
              .fontColor(C_INK)
            Text('SCD v3 · 与安卓端互通，生成或导入课表')
              .fontSize(11)
              .fontColor(C_INK_SOFT)
              .margin({ top: 4 })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
          Text('›').fontSize(22).fontColor(C_INK_SOFT)
        }
        .width('100%')
        .padding(14)
        .onClick(() => router.pushUrl({ url: 'pages/SharePage' }))
      }
      .width('100%')
      .backgroundColor(C_SURFACE)
      .borderRadius(12)
      .margin({ bottom: 10 })

      Column() {
        Row() {
          Column() {
            Text('学习信息')
              .fontSize(15)
              .fontColor(C_INK)
            Text('考试安排 · 成绩 · 培养方案，从教务 HTML 导入')
              .fontSize(11)
              .fontColor(C_INK_SOFT)
              .margin({ top: 4 })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
          Text('›').fontSize(22).fontColor(C_INK_SOFT)
        }
        .width('100%')
        .padding(14)
        .onClick(() => router.pushUrl({ url: 'pages/OtherInfoPage' }))
      }
      .width('100%')
      .backgroundColor(C_SURFACE)
      .borderRadius(12)
      .margin({ bottom: 10 })

      Text('全部功能均为本地实现，不上传任何数据。')
        .fontSize(11)
        .fontColor(C_INK_SOFT)
        .width('100%')
        .margin({ top: 8, left: 4 })
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, bottom: 16 })
  }

  @Builder
  settingsView() {
    Column() {
      Text('设置')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor(C_INK)
        .width('100%')
        .padding({ left: 16, right: 16, top: 14, bottom: 10 })

      Column() {
        Row() {
          Column() {
            Text('导入课表')
              .fontSize(14)
              .fontColor(C_INK)
            Text('从教务 HTML 或纯文本导入')
              .fontSize(11)
              .fontColor(C_INK_SOFT)
              .margin({ top: 2 })
          }
          .alignItems(HorizontalAlign.Start)
          Blank()
          Text('›')
            .fontSize(18)
            .fontColor(C_INK_SOFT)
        }
        .width('100%')
        .padding(14)
        .border({ width: { bottom: 1 }, color: C_LINE })
        .onClick(() => router.pushUrl({ url: 'pages/ImportPage' }))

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
          Text(new Date(this.settings.startDate > 0 ? this.settings.startDate : 0).toDateString())
            .fontSize(12)
            .fontColor(C_INK_SOFT)
        }
        .width('100%')
        .padding(14)
        .onClick(() => router.pushUrl({ url: 'pages/SettingsPage' }))

        Row() {
          Column() {
            Text('课程数据管理')
              .fontSize(14)
              .fontColor(C_INK)
            Text('清空后不可恢复')
              .fontSize(11)
              .fontColor(C_INK_SOFT)
              .margin({ top: 2 })
          }
          .alignItems(HorizontalAlign.Start)
          Blank()
          Text('›')
            .fontSize(18)
            .fontColor(C_INK_SOFT)
        }
        .width('100%')
        .padding(14)
        .onClick(() => router.pushUrl({ url: 'pages/SettingsPage' }))
      }
      .width('100%')
      .margin({ left: 12, right: 12 })
      .backgroundColor(C_SURFACE)
      .borderRadius(12)

      Text('江理课程表 · 鸿蒙版 1.0.0')
        .fontSize(11)
        .fontColor(C_INK_SOFT)
        .margin({ top: 20 })
      Text('基于 8319Schedule 复刻 · GPL-3.0')
        .fontSize(11)
        .fontColor(C_INK_SOFT)
        .margin({ top: 4 })
    }
    .width('100%')
    .height('100%')
  }

  build() {
    Stack() {
      Tabs({ index: this.activeTab }) {
        TabContent() {
          Scroll() { this.scheduleView() }
            .width('100%')
            .height('100%')
            .scrollable(ScrollDirection.Vertical)
        }
        .tabBar('课表')

        TabContent() {
          this.listView()
        }
        .tabBar('课程')

        TabContent() {
          this.settingsView()
        }
        .tabBar('设置')

        TabContent() {
          this.moreView()
        }
        .tabBar('更多')
      }
      .width('100%')
      .height('100%')
      .barBackgroundColor(C_SURFACE)
      .barPosition(BarPosition.End)
      .onChange((idx: number) => { this.activeTab = idx; })

      if (this.activeTab < 2) {
        Button('+')
          .fontSize(28)
          .fontWeight(FontWeight.Lighter)
          .width(54)
          .height(54)
          .backgroundColor(C_ACCENT)
          .fontColor(C_SURFACE)
          .borderRadius(27)
          .position({ x: 'calc(100% - 78px)', y: 'calc(100% - 148px)' })
          .onClick(() => this.openEditor())
      }

      if (this.showAllWeeks) {
        Column() {
          Row()
            .width('100%')
            .height('100%')
            .backgroundColor('#66000000')
            .onClick(() => { this.showAllWeeks = false; })
          this.weekPicker()
        }
        .width('100%')
        .height('100%')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(C_BG)
  }
}
