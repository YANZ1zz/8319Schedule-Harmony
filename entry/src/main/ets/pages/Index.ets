import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import curves from '@ohos.curves';
import window from '@ohos.window';
import { courseStore } from '../model/Store';
import { CourseItem, SemesterSettings, defaultSettings, DEFAULT_PERIOD_TIMES, PeriodTime } from '../model/Course';
import { calculateCurrentWeek, weekDates, WEEK_LABELS, chineseNumber } from '../model/WeekCalculator';
import { dailyQuote } from '../model/DailyQuote';
import { CourseCardView } from '../components/CourseCard';
import { CxAuth } from '../chaoxing/CxAuth';
import {
  C_BG, C_CARD, C_INK, C_INK_SOFT, C_MUTED, C_LINE, C_LINE_STRONG,
  C_ACCENT, C_ACCENT_SOFT, FONT_REGULAR, FONT_MEDIUM
} from '../ui/Theme';

/**
 * 主界面 —— 视觉与交互精确对齐 Android 版 ScheduleScreen + MainActivity 底部导航
 * 顶部：M月d日 · 周X + 描边胶囊「第N周 ▾」 / 「+ 添加」
 * 每日诗句横幅（左侧 accent 竖条）
 * 5×7 方角课表网格，今日列高亮
 * 底部：液态玻璃悬浮导航（课表 / 学习通 / 我的）
 */
@Entry
@Component
struct Index {
  @State week: number = 1;
  @State realWeek: number = 1;
  @State initialized: boolean = false;
  @State courses: CourseItem[] = [];
  @State settings: SemesterSettings = defaultSettings();
  @State dates: string[] = [];
  @State activeTab: number = 0;
  @State showAllWeeks: boolean = false;
  // 周次弹层（对齐原版 StudioDialog）：弹簧缩放进入 + 淡出
  @State wpScale: number = 0.92;
  @State wpAlpha: number = 0;
  @State showQuote: boolean = true;
  @State navWidth: number = 0;
  @State cxLoggedIn: boolean = false;
  @State cxName: string = '';
  @State cxUid: string = '';
  @State cxCourseCount: number = -1;

  private tabLabels: string[] = ['课表', '学习通', '我的'];
  private cxQuickLabels: string[] = ['签到', '作业', '考试', '资料'];
  private quote: string = dailyQuote();

  /** 原版 Icons.Filled.* 的 Google Material Baseline SVG 资源（rawfile，fillColor 动态染色） */
  private tabIcon(idx: number): Resource {
    if (idx === 0) {
      return $rawfile('ic_calendar.svg');   // CalendarMonth
    } else if (idx === 1) {
      return $rawfile('ic_book.svg');       // MenuBook
    }
    return $rawfile('ic_person.svg');       // Person
  }

  aboutToAppear(): void {
    this.refresh();
  }

  onPageShow(): void {
    this.refresh();
  }

  private async refresh(): Promise<void> {
    await courseStore.load();
    // 学习通登录态：决定 tab 上显示「登录学习通」还是「已连接」
    try {
      await CxAuth.init(getContext(this));
      this.cxLoggedIn = CxAuth.isLoggedIn();
      this.cxName = CxAuth.realName();
      this.cxUid = CxAuth.uid();
      this.cxCourseCount = CxAuth.courseCount();
    } catch (e) {
      this.cxLoggedIn = false;
    }
    this.settings = courseStore.settings;
    this.courses = courseStore.courses.slice();
    this.realWeek = calculateCurrentWeek(this.settings.startDate, this.settings.maxWeeks);
    // 原版：冷启动默认定位到当前真实周（第 15 周），而非第 1 周
    if (!this.initialized) {
      this.week = this.realWeek;
      this.initialized = true;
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

  // 原版 StudioDialog：spring(DampingRatioMediumBouncy, StiffnessMedium) 0.92→1，
  // alpha tween(180)；关闭先缩回 0.92 再执行动作（延迟 160ms）
  /** 弹层打开时把状态栏底色压成与遮罩一致（原版 Dialog 的 dim 覆盖全屏） */
  private dimStatusBar(on: boolean): void {
    try {
      window.getLastWindow(getContext(this)).then((win: window.Window) => {
        win.setWindowSystemBarProperties({
          statusBarColor: on ? '#FF636260' : '#FFF8F4EF',
          statusBarContentColor: on ? '#FF2A2622' : '#FF281E17'
        });
      }).catch(() => {});
    } catch (e) {
    }
  }

  private openWeekPicker(): void {
    this.dimStatusBar(true);
    this.wpScale = 0.92;
    this.wpAlpha = 0;
    this.showAllWeeks = true;
    animateTo({ duration: 200, curve: Curve.EaseOut }, () => {
      this.wpAlpha = 1;
    });
    animateTo({ duration: 460, curve: curves.springMotion(0.42, 0.5) }, () => {
      this.wpScale = 1;
    });
  }

  private closeWeekPicker(after?: () => void): void {
    if (!this.showAllWeeks) {
      return;
    }
    animateTo({ duration: 160, curve: Curve.EaseIn }, () => {
      this.wpScale = 0.92;
      this.wpAlpha = 0;
    });
    setTimeout(() => {
      this.showAllWeeks = false;
      this.dimStatusBar(false);
      if (after) {
        after();
      }
    }, 168);
  }

  private goWeek(week: number): void {
    this.closeWeekPicker(() => {
      // 原版 closeWith { pagerState.scrollToPage(week-1) }：弹层缩回后再翻页
      animateTo({ duration: 240, curve: Curve.Smooth }, () => {
        this.week = week;
        this.dates = weekDates(this.settings.startDate, week);
      });
    });
  }

  private openEditor(course?: CourseItem): void {
    const id: number = course ? course.id : 0;
    router.pushUrl({
      url: 'pages/CourseEditor',
      params: { id: id, week: this.week, day: 1 }
    });
  }

  /** 今天的列索引 0-6（Date.getDay: 0=周日） */
  private todayIndex(): number {
    const d: number = new Date().getDay();
    return d === 0 ? 6 : d - 1;
  }

  private isToday(idx: number): boolean {
    return this.week === this.realWeek && idx === this.todayIndex();
  }

  /** 顶部日期文案：M月d日 · 周X */
  private todayText(): string {
    const now: Date = new Date();
    return `${now.getMonth() + 1}月${now.getDate()}日 · ${WEEK_LABELS[this.todayIndex()]}`;
  }

  private coursesForCell(day: number, period: number, week: number): CourseItem[] {
    const weekCourses: CourseItem[] = this.courses.filter(
      (c: CourseItem) => c.weekNumber === week && c.dayOfWeek === day
    );
    return weekCourses.filter(
      (c: CourseItem) => c.startPeriod <= period && c.endPeriod >= period
    );
  }

  private datesFor(week: number): string[] {
    return weekDates(this.settings.startDate, week);
  }

  private isTodayFor(week: number, idx: number): boolean {
    return week === this.realWeek && idx === this.todayIndex();
  }

  private weekNumbers(): number[] {
    const result: number[] = [];
    for (let i: number = 1; i <= this.settings.maxWeeks; i++) {
      result.push(i);
    }
    return result;
  }

  // ---------------- 顶部标题（对齐 ScheduleHeader） ----------------
  @Builder
  headerView() {
    Row() {
      Column() {
        Text(this.todayText())
          .fontFamily(FONT_MEDIUM)
          .fontSize(22)
          .fontWeight(FontWeight.Medium)
          .fontColor(C_INK)
        Row() {
          Text(`第 ${this.week} 周`)
            .fontFamily(FONT_REGULAR)
          .fontSize(11)
            .fontColor(C_INK_SOFT)
          // 原版用 Icons.Filled.ExpandMore，矢量 chevron 比字符 「▾」 更接近
          Image($rawfile('ic_expand_more.svg'))
            .width(13)
            .height(13)
            .fillColor(C_MUTED)
            .margin({ left: 3 })
        }
        .border({ width: 1, color: C_LINE_STRONG, radius: 100 })
        .padding({ left: 13, right: 9, top: 4, bottom: 4 })
        .margin({ top: 10 })
        .onClick(() => this.openWeekPicker())
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Row() {
        Text('+')
          .fontFamily(FONT_REGULAR)
          .fontSize(16)
          .fontColor(C_INK_SOFT)
          .margin({ right: 4 })
        Text('添加')
          .fontFamily(FONT_REGULAR)
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor(C_INK_SOFT)
      }
      .border({ width: 1, color: C_LINE_STRONG, radius: 100 })
      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
      .onClick(() => this.openEditor())
    }
    .width('100%')
    .padding({ left: 20, right: 16, top: 14, bottom: 10 })
  }

  // ---------------- 每日诗句横幅（对齐 QuoteBanner） ----------------
  @Builder
  quoteBanner() {
    if (this.showQuote) {
      Row() {
        Column()
          .width(3)
          .height(30)
          .backgroundColor(C_ACCENT)
          .borderRadius(2)
        Text(this.quote)
          .fontFamily(FONT_REGULAR)
          .fontSize(12)
          .fontColor(C_INK_SOFT)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .margin({ left: 10, right: 8 })
        Text('×')
          .fontFamily(FONT_REGULAR)
          .fontSize(18)
          .fontColor(C_MUTED)
          .onClick(() => { this.showQuote = false; })
      }
      .width('100%')
      .padding({ left: 32, right: 32, top: 12, bottom: 10 })
    }
  }

  // ---------------- 周次选择弹窗（对齐 WeekPickerDialog + StudioDialog） ----------------
  // 原版实测：居中 320×304.5dp 方角卡片；底色 StudioCard@90% + accent@10%，
  //          1dp accent@55% 描边，padding 20；5×4 方格 48.5×32.9、间隙 9.3、1dp line 描边。
  //          标题 18sp/SemiBold，副标题 11sp，本周按钮 1dp accent 方框，提示 10sp。
  @Builder
  weekPicker() {
    Stack() {
      // StudioCard.copy(alpha = 0.90f) —— 半透暖白，透出下方 60% 黑遮罩
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#E6FEFBF8')
      // overlayColor = StudioAccent.copy(alpha = 0.10f)
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#1AE54728')

      Column() {
        // 标题行（原版 Row 实测高 46.6dp）
        Row() {
          Column() {
            Text('选择周次')
              .fontFamily(FONT_REGULAR)
              .fontSize(18)
              .lineHeight(26.6)
              .fontWeight(FontWeight.Normal)
              .fontColor(C_INK)
            Text(`当前第 ${this.week} 周`)
              .fontFamily(FONT_REGULAR)
              .fontSize(11)
              .lineHeight(16.3)
              .fontColor(C_MUTED)
              .margin({ top: 3 })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Row() {
            Text('本周')
              .fontFamily(FONT_REGULAR)
              .fontSize(11)
              .lineHeight(16.3)
              .fontWeight(FontWeight.Normal)
              .fontColor(C_ACCENT)
          }
          .border({ width: 1, color: C_ACCENT })
          .padding({ left: 12, right: 12, top: 7.7, bottom: 7.7 })
          .onClick(() => this.goWeek(this.realWeek))
        }
        .width('100%')
        .height(46.6)

        // 5×4 方格：宽 48.5、高 32.9、横纵间隙 9.34
        Column({ space: 9.34 }) {
          ForEach([0, 1, 2, 3], (row: number) => {
            Row({ space: 9.34 }) {
              ForEach([0, 1, 2, 3, 4], (col: number) => {
                Text(`${row * 5 + col + 1}`)
                  .fontFamily(FONT_REGULAR)
                  .fontSize(14)
                  .fontWeight(FontWeight.Normal)
                  .fontColor((row * 5 + col + 1) === this.week ? C_CARD : C_INK)
                  .textAlign(TextAlign.Center)
                  .layoutWeight(1)
                  .height(32.9)
                  .backgroundColor((row * 5 + col + 1) === this.week ? C_ACCENT : '#00000000')
                  .border({ width: 1, color: (row * 5 + col + 1) === this.week ? C_ACCENT : C_LINE })
                  .onClick(() => this.goWeek(row * 5 + col + 1))
              }, (col: number) => `wc${col}`)
            }
            .width('100%')
            .height(32.9)
          }, (row: number) => `wr${row}`)
        }
        .width('100%')
        .margin({ top: 22.7 })

        Text('点击周次直接切换，左右滑动课表也可以翻周')
          .fontFamily(FONT_REGULAR)
          .fontSize(10)
          .lineHeight(14.8)
          .fontColor(C_MUTED)
          .textAlign(TextAlign.Center)
          .width('100%')
          .margin({ top: 15.6 })
      }
      .width('100%')
      .height('100%')
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 20, right: 20, top: 20 })
    }
    .width(321.7)
    .height(306.2)
    .border({ width: 1, color: '#8CE54728' })
    // 原版 Dialog 居中于「状态栏以下」的窗口区（视觉中心下移半个状态栏）
    .offset({ y: 14.4 })
    .scale({ x: this.wpScale, y: this.wpScale })
    .opacity(this.wpAlpha)
  }

  // ---------------- 课表页 ----------------
  // 对齐原版 HorizontalPager：header / 诗句固定，周表头 + 5×7 网格随周翻页，
  // 到第一周 / 最后周继续滑动时由 Spring 边效回弹。
  @Builder
  weekPage(w: number) {
    Column() {
      // 周几表头（与课程网格左侧时间列同宽对齐）
      Row() {
        Text('').width(36)
        ForEach(WEEK_LABELS, (label: string, idx: number) => {
          Column() {
            Text(label)
              .fontFamily(FONT_REGULAR)
              .fontSize(10)
              .lineHeight(11)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.isTodayFor(w, idx) ? C_ACCENT : C_MUTED)
            Text(this.datesFor(w).length > idx ? this.datesFor(w)[idx] : '')
              .fontFamily(FONT_REGULAR)
              .fontSize(11)
              .lineHeight(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.isTodayFor(w, idx) ? C_ACCENT : C_INK_SOFT)
              .margin({ top: 3 })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)
          .padding({ top: 4, bottom: 7 })
          // 原版 v2.2.1 真机截图：今日列为浅红底 + 红字 + 细红框（非实底白字）
          .backgroundColor(this.isTodayFor(w, idx) ? C_ACCENT_SOFT : '#00000000')
          .border({ width: this.isTodayFor(w, idx) ? 1 : 0, color: C_ACCENT })
        }, (label: string) => label)
      }
      .width('100%')
      .margin({ top: 10 })
      .border({ width: { bottom: 1 }, color: C_LINE })

      // 5 大节 × 7 天
      ForEach(DEFAULT_PERIOD_TIMES, (p: PeriodTime, row: number) => {
        Row() {
          Column() {
            Text(`${row + 1}`)
              .fontFamily(FONT_REGULAR)
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(C_INK)
            Text(p.startTime)
              .fontFamily(FONT_REGULAR)
              .fontSize(8)
              .fontColor(C_MUTED)
            Text(p.endTime)
              .fontFamily(FONT_REGULAR)
              .fontSize(8)
              .fontColor(C_MUTED)
          }
          .width(36)
          .height('100%')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)

          ForEach(WEEK_LABELS, (label: string, day: number) => {
            Stack() {
              ForEach(this.coursesForCell(day + 1, row + 1, w), (c: CourseItem) => {
                CourseCardView({
                  course: c,
                  onTap: (item: CourseItem) => this.openEditor(item)
                })
              }, (c: CourseItem) => c.id.toString())
            }
            .layoutWeight(1)
            .height('100%')
            .border({ width: { right: 1, bottom: 1 }, color: C_LINE })
            .onClick(() => {
              router.pushUrl({
                url: 'pages/CourseEditor',
                params: { id: 0, week: w, day: day + 1, period: row + 1 }
              });
            })
          }, (label: string) => label)
        }
        .width('100%')
        .layoutWeight(1)
      }, (p: PeriodTime) => p.period.toString())

      Text('左右滑动切换周次')
        .fontFamily(FONT_REGULAR)
        .fontSize(10)
        .fontColor(C_MUTED)
        .textAlign(TextAlign.Center)
        .width('100%')
        .padding({ top: 6, bottom: 6 })
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  scheduleView() {
    Column() {
      this.headerView()
      this.quoteBanner()

      Swiper() {
        ForEach(this.weekNumbers(), (w: number) => {
          this.weekPage(w)
        }, (w: number) => `w${w}_${this.courses.length}_${this.settings.maxWeeks}`)
      }
      .index(this.week - 1)
      .loop(false)
      .indicator(false)
      .duration(260)
      .curve(Curve.Smooth)
      // 滑到首/末周继续拖动：弹簧回弹（原版 overscroll 效果）
      .effectMode(EdgeEffect.Spring)
      .cachedCount(1)
      .layoutWeight(1)
      .onChange((idx: number) => {
        if (idx + 1 !== this.week) {
          this.week = idx + 1;
          this.dates = weekDates(this.settings.startDate, this.week);
        }
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(C_BG)
  }

  // ---------------- 学习通 tab（对齐原版 ui/screens/ChaoxingScreen.kt） ----------------
  // 尺寸单位 fp/vp，与 Compose 的 sp/dp 一一对应；系统字体缩放会同步放大，与原版一致
  private cxSubText(): string {
    if (!this.cxLoggedIn) {
      return '同步课程、作业与任务点进度';
    }
    const uidPart: string = this.cxUid.length > 0 ? `UID ${this.cxUid}` : '账号已连接';
    const at: number = CxAuth.loginAt();
    if (at <= 0) {
      return uidPart;
    }
    const days: number = Math.floor((Date.now() - at) / 86400000);
    return uidPart + ' · ' + (days <= 0 ? '今天登录' : `登录 ${days} 天`);
  }

  private cxCourseText(): string {
    if (!this.cxLoggedIn) {
      return '暂无课程';
    }
    if (this.cxCourseCount > 0) {
      return `${this.cxCourseCount} 门课程`;
    }
    return '点击查看课程';
  }

  private cxQuickIcon(idx: number): Resource {
    if (idx === 0) {
      return $rawfile('ic_qr_code.svg');      // QrCodeScanner
    } else if (idx === 1) {
      return $rawfile('ic_assignment.svg');   // Assignment
    } else if (idx === 2) {
      return $rawfile('ic_event.svg');        // Event
    }
    return $rawfile('ic_description.svg');    // Description
  }

  // 顶部：titleLarge「学习通」+ 右侧 Notifications（未登录 0.35 透明度，48dp 触控区）
  @Builder
  cxHeader() {
    Row() {
      Text('学习通')
        .fontFamily(FONT_MEDIUM)
        .fontSize(22)
        .lineHeight(28)
        .fontWeight(FontWeight.Medium)
        .fontColor(C_INK)
        .layoutWeight(1)

      Stack() {
        Image($rawfile('ic_notifications.svg'))
          .width(24)
          .height(24)
          .fillColor(C_INK_SOFT)
          .opacity(this.cxLoggedIn ? 1 : 0.35)
      }
      .width(48)
      .height(48)
      .alignContent(Alignment.Center)
      .onClick(() => {
        promptAction.showToast({ message: this.cxLoggedIn ? '暂无新消息' : '登录后可查看消息' });
      })
    }
    .width('100%')
    .padding({ left: 8, right: 8, top: 12, bottom: 12 })
    .alignItems(VerticalAlign.Center)
  }

  // 账号卡：52dp 方角图标盒 + 标题/副标题 + 方角实心「登录」按钮
  @Builder
  cxAccountCard() {
    Row() {
      Stack() {
        Image($rawfile('ic_book.svg'))
          .width(28)
          .height(28)
          .fillColor(C_ACCENT)
      }
      .width(52)
      .height(52)
      .alignContent(Alignment.Center)
      .backgroundColor('#1FE54728')   // accent 12%

      Column() {
        Text(this.cxLoggedIn ? (this.cxName.length > 0 ? this.cxName : '已登录学习通') : '登录学习通')
          .fontFamily(FONT_MEDIUM)
          .fontSize(16)
          .lineHeight(24)
          .fontWeight(FontWeight.Medium)
          .fontColor(C_INK)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.cxSubText())
          .fontFamily(FONT_REGULAR)
          .fontSize(12)
          .lineHeight(16)
          .fontColor(C_INK_SOFT)
          .margin({ top: 3 })
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: 14 })

      if (this.cxLoggedIn) {
        Text('退出')
          .fontFamily(FONT_REGULAR)
          .fontSize(12)
          .lineHeight(16)
          .fontColor(C_INK_SOFT)
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .onClick(() => {
            CxAuth.logout().then(() => {
              this.cxLoggedIn = false;
              this.cxName = '';
              this.cxUid = '';
              this.cxCourseCount = -1;
            });
          })
      } else {
        // 原版 Box(background=primary, padding h16 v8) + labelLarge 白字
        Text('登录')
          .fontFamily(FONT_MEDIUM)
          .fontSize(14)
          .lineHeight(20)
          .fontWeight(FontWeight.Medium)
          .fontColor(Color.White)
          .backgroundColor(C_ACCENT)
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
          .onClick(() => {
            router.pushUrl({ url: 'pages/ChaoxingLogin' });
          })
      }
    }
    .width('100%')
    .padding(20)
    .alignItems(VerticalAlign.Center)
    .borderRadius(20)
    .clip(true)
    .linearGradient({ angle: 180, colors: [['#2EFFFFFF', 0.0], ['#0FFFFFFF', 1.0]] })
    .border({ width: 1, color: '#7AFFFFFF', radius: 20 })
    .onClick(() => {
      if (!this.cxLoggedIn) {
        router.pushUrl({ url: 'pages/ChaoxingLogin' });
      }
    })
  }

  @Builder
  cxSection(title: string, mTop: number, mBot: number) {
    Row() {
      Text(title)
        .fontFamily(FONT_MEDIUM)
        .fontSize(14)
        .lineHeight(20)
        .fontWeight(FontWeight.Medium)
        .fontColor(C_INK_SOFT)
    }
    .width('100%')
    .padding({ left: 4, right: 4, top: 4, bottom: 4 })
    .margin({ top: mTop, bottom: mBot })
  }

  // 「我的课程」入口卡
  @Builder
  cxCourseEntry() {
    Row() {
      Stack() {
        Image($rawfile('ic_school.svg'))
          .width(24)
          .height(24)
          .fillColor(C_ACCENT)
      }
      .width(42)
      .height(42)
      .alignContent(Alignment.Center)

      Column() {
        Text('我的课程')
          .fontFamily(FONT_MEDIUM)
          .fontSize(14)
          .lineHeight(20)
          .fontWeight(FontWeight.Medium)
          .fontColor(C_INK)
        Text(this.cxCourseText())
          .fontFamily(FONT_REGULAR)
          .fontSize(12)
          .lineHeight(16)
          .fontColor(C_INK_SOFT)
          .margin({ top: 3 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: 14 })

      Image($rawfile('ic_chevron_right.svg'))
        .width(22)
        .height(22)
        .fillColor(C_INK_SOFT)
        .opacity(0.4)
        .margin({ right: 4 })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 18, bottom: 18 })
    .alignItems(VerticalAlign.Center)
    .borderRadius(20)
    .clip(true)
    .linearGradient({ angle: 180, colors: [['#2EFFFFFF', 0.0], ['#0FFFFFFF', 1.0]] })
    .border({ width: 1, color: '#7AFFFFFF', radius: 20 })
    .onClick(() => {
      if (this.cxLoggedIn) {
        router.pushUrl({ url: 'pages/ChaoxingHome' });
      } else {
        promptAction.showToast({ message: '登录后可查看课程' });
      }
    })
  }

  // 快捷入口：4 张等宽卡（spacedBy 12），未登录时图标 0.35 / 文字 0.45
  @Builder
  cxQuickEntries() {
    Row({ space: 12 }) {
      ForEach(this.cxQuickLabels, (label: string, idx: number) => {
        Column() {
          Stack() {
            Image(this.cxQuickIcon(idx))
              .width(21)
              .height(21)
              .fillColor(C_ACCENT)
              .opacity(this.cxLoggedIn ? 1 : 0.35)
          }
          .width(40)
          .height(40)
          .alignContent(Alignment.Center)

          Text(label)
            .fontFamily(FONT_REGULAR)
            .fontSize(12)
            .lineHeight(16)
            .fontColor(C_INK_SOFT)
            .opacity(this.cxLoggedIn ? 1 : 0.45)
            .margin({ top: 7 })
        }
        .layoutWeight(1)
        .padding({ top: 16, bottom: 16 })
        .alignItems(HorizontalAlign.Center)
        .borderRadius(20)
        .clip(true)
        .linearGradient({ angle: 180, colors: [['#2EFFFFFF', 0.0], ['#0FFFFFFF', 1.0]] })
        .border({ width: 1, color: '#7AFFFFFF', radius: 20 })
        .onClick(() => {
          this.cxOpenQuick(label);
        })
      }, (label: string) => label)
    }
    .width('100%')
  }

  private cxOpenQuick(label: string): void {
    if (!this.cxLoggedIn) {
      promptAction.showToast({ message: '登录后可查看' + label });
      return;
    }
    if (label === '签到') {
      promptAction.showToast({ message: '扫码签到暂未开放' });
      return;
    }
    router.pushUrl({ url: 'pages/ChaoxingHome' });
  }

  @Builder
  studyView() {
    Column() {
      this.cxHeader()
      Scroll() {
        Column({ space: 12 }) {
          this.cxAccountCard()
          this.cxSection('我的课程', 4, 0)
          this.cxCourseEntry()
          this.cxSection('快捷入口', 8, 0)
          this.cxQuickEntries()
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 88 })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
  }

  // ---------------- 我的 tab（对齐原版 ui/screens/MyScreen.kt） ----------------
  @Builder
  myMenuRow(icon: Resource, title: string, desc: string, action: () => void) {
    Row() {
      Image(icon)
        .width(26)
        .height(26)
        .fillColor(C_ACCENT)

      Column() {
        Text(title)
          .fontFamily(FONT_MEDIUM)
          .fontSize(16)
          .lineHeight(24)
          .fontWeight(FontWeight.Medium)
          .fontColor(C_INK)
        Text(desc)
          .fontFamily(FONT_REGULAR)
          .fontSize(12)
          .lineHeight(16)
          .fontColor(C_INK_SOFT)
          .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: 16 })

      Image($rawfile('ic_arrow_forward.svg'))
        .width(20)
        .height(20)
        .fillColor(C_INK_SOFT)
        .opacity(0.5)
    }
    .width('100%')
    .padding(16)
    .alignItems(VerticalAlign.Center)
    .onClick(action)
  }

  // 1dp 白色分隔线（原版 HorizontalDivider white 45%）
  @Builder
  myDivider() {
    Row()
      .width('100%')
      .height(1)
      .backgroundColor('#73FFFFFF')
  }

  @Builder
  mySection(title: string) {
    Row() {
      Text(title)
        .fontFamily(FONT_MEDIUM)
        .fontSize(14)
        .lineHeight(20)
        .fontWeight(FontWeight.Medium)
        .fontColor(C_INK_SOFT)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  myView() {
    Column() {
      // 顶栏：titleLarge「我的」，无右侧动作
      Row() {
        Text('我的')
          .fontFamily(FONT_MEDIUM)
          .fontSize(22)
          .lineHeight(28)
          .fontWeight(FontWeight.Medium)
          .fontColor(C_INK)
          .layoutWeight(1)
      }
      .width('100%')
      .padding({ left: 8, right: 8, top: 12, bottom: 12 })

      Scroll() {
        Column({ space: 12 }) {
          // 校徽 + 名称 + 版本 + 校训（不加底板）
          Column() {
            Image($rawfile('ic_jxust_logo.png'))
              .width(94)
              .height(94)
              .objectFit(ImageFit.Contain)
              .interpolation(ImageInterpolation.High)
            Text('江理课程表')
              .fontFamily(FONT_MEDIUM)
              .fontSize(16)
              .lineHeight(24)
              .fontWeight(FontWeight.Bold)
              .fontColor(C_INK)
              .margin({ top: 16 })
            Text('v2.2.1')
              .fontFamily(FONT_REGULAR)
              .fontSize(14)
              .lineHeight(20)
              .fontColor(C_INK_SOFT)
              .margin({ top: 4 })
            Text('志存高远，责任为先')
              .fontFamily(FONT_REGULAR)
              .fontSize(12)
              .lineHeight(16)
              .fontColor(C_INK_SOFT)
              .opacity(0.8)
              .margin({ top: 8 })
          }
          .width('100%')
          .padding({ top: 24, bottom: 24 })
          .alignItems(HorizontalAlign.Center)

          this.mySection('功能')

          Column() {
            this.myMenuRow($rawfile('ic_calendar_view_week.svg'), '课表管理', '管理多个课表', () => {
              promptAction.showToast({ message: '当前版本固定单课表' });
            })
            this.myDivider()
            this.myMenuRow($rawfile('ic_download.svg'), '导入课表', '从教务系统导入新课表', () => {
              router.pushUrl({ url: 'pages/ImportPage' });
            })
            this.myDivider()
            this.myMenuRow($rawfile('ic_sync.svg'), '更新其它信息', '单独导入考试/成绩/培养方案', () => {
              router.pushUrl({ url: 'pages/OtherInfoPage' });
            })
            this.myDivider()
            this.myMenuRow($rawfile('ic_event.svg'), '考试安排', '查看本学期考试安排', () => {
              router.pushUrl({ url: 'pages/OtherInfoPage' });
            })
            this.myDivider()
            this.myMenuRow($rawfile('ic_grade.svg'), '成绩查询', '查看历史成绩和绩点', () => {
              promptAction.showToast({ message: '请在「更新其它信息」中导入成绩' });
            })
            this.myDivider()
            this.myMenuRow($rawfile('ic_book.svg'), '培养方案', '查看培养方案和执行计划', () => {
              promptAction.showToast({ message: '请在「更新其它信息」中导入培养方案' });
            })
            this.myDivider()
            this.myMenuRow($rawfile('ic_share.svg'), '导出课表', '导出当前课表数据', () => {
              router.pushUrl({ url: 'pages/SharePage' });
            })
            this.myDivider()
            this.myMenuRow($rawfile('ic_qrcode.svg'), '分享课表', '生成分享码或从分享码导入', () => {
              router.pushUrl({ url: 'pages/SharePage' });
            })
            this.myDivider()
            this.myMenuRow($rawfile('ic_settings.svg'), '设置', '课表、小部件、通知与 AI 设置', () => {
              router.pushUrl({ url: 'pages/SettingsPage' });
            })
          }
          .width('100%')
          .borderRadius(20)
          .clip(true)
          .linearGradient({ angle: 180, colors: [['#2EFFFFFF', 0.0], ['#0FFFFFFF', 1.0]] })
          .border({ width: 1, color: '#7AFFFFFF', radius: 20 })

          this.mySection('AI 助手')

          Column() {
            this.myMenuRow($rawfile('ic_chat.svg'), 'AI助手', '用AI帮你管理信息', () => {
              promptAction.showToast({ message: 'AI 助手暂未开放' });
            })
            this.myDivider()
            this.myMenuRow($rawfile('ic_camera.svg'), 'AI导入（敬请期待）', '拍照或上传课表图片识别导入', () => {
              promptAction.showToast({ message: '敬请期待' });
            })
          }
          .width('100%')
          .borderRadius(20)
          .clip(true)
          .linearGradient({ angle: 180, colors: [['#2EFFFFFF', 0.0], ['#0FFFFFFF', 1.0]] })
          .border({ width: 1, color: '#7AFFFFFF', radius: 20 })

          Row().height(8)
          this.mySection('关于')

          Column() {
            Text('关于江理课程表')
              .fontFamily(FONT_MEDIUM)
              .fontSize(16)
              .lineHeight(24)
              .fontWeight(FontWeight.Medium)
              .fontColor(C_INK)
            Text('欢迎使用江理课程表，支持从教务系统一键导入课表、培养方案、考试时间、考试成绩，支持分享课表、多课表切换、将课表导出为日历文件、查看成绩可视化图等。')
              .fontFamily(FONT_REGULAR)
              .fontSize(14)
              .lineHeight(20)
              .fontColor(C_INK_SOFT)
              .margin({ top: 8 })
            Text('鸣谢')
              .fontFamily(FONT_MEDIUM)
              .fontSize(16)
              .lineHeight(24)
              .fontWeight(FontWeight.Medium)
              .fontColor(C_INK)
              .margin({ top: 16 })
            Text('虚拟现实技术 许晨\n电气工程及其自动化 陶学帅\n材料成型与控制工程 宁佳俊\n软件工程 李翰深\n软件工程 林惠康\n虚拟现实技术 张志凯\n软件工程 徐强\n化学工程与工艺 曾庆灵\n化学工程与工艺 李强\n计算机科学与技术 黄川云\n机械电子工程 郭超\n网络空间安全 朱祥云\nZero_One工作室\n(排名不分先后)')
              .fontFamily(FONT_REGULAR)
              .fontSize(12)
              .lineHeight(16)
              .fontColor(C_INK_SOFT)
              .margin({ top: 4 })
            Text('特别鸣谢')
              .fontFamily(FONT_MEDIUM)
              .fontSize(16)
              .lineHeight(24)
              .fontWeight(FontWeight.Medium)
              .fontColor(C_INK)
              .margin({ top: 12 })
            Text('拾光课程表\n本项目初期曾向拾光课程表借鉴教务系统课表导入经验')
              .fontFamily(FONT_REGULAR)
              .fontSize(12)
              .lineHeight(16)
              .fontColor(C_INK_SOFT)
              .margin({ top: 4 })
            Text('交流群')
              .fontFamily(FONT_MEDIUM)
              .fontSize(16)
              .lineHeight(24)
              .fontWeight(FontWeight.Medium)
              .fontColor(C_INK)
              .margin({ top: 12 })
            Text('1137435565')
              .fontFamily(FONT_REGULAR)
              .fontSize(12)
              .lineHeight(16)
              .fontColor(C_INK_SOFT)
              .margin({ top: 4 })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding(16)
          .borderRadius(20)
          .clip(true)
          .linearGradient({ angle: 180, colors: [['#2EFFFFFF', 0.0], ['#0FFFFFFF', 1.0]] })
          .border({ width: 1, color: '#7AFFFFFF', radius: 20 })

          Row().height(80)
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 16, bottom: 16 })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
  }

  // ---------------- 液态玻璃底部导航（对齐 MainActivity.HyperOSNavigationBar） ----------------
  // 原版参数：高64dp、左右padding24dp、白色渐变0.48→0.24、白边0.55、
  //          液滴白色渐变0.62+0.35描边、图标22dp、间隙3dp、文字11sp。
  @Builder
  liquidNav() {
    Stack({ alignContent: Alignment.TopStart }) {
      // 底部极淡的黑（6%）渐变：补回玻璃厚度，避免整块发白发飘
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          angle: 180,
          colors: [['#00000000', 0.30], ['#00000000', 0.55], ['#14000000', 1.0]]
        })
      // 滑动液滴指示器（白色渐变填充 + 半透明白描边）
      if (this.navWidth > 0) {
        Column()
          .width(this.navWidth / 3 - 10)
          .height(54)
          .borderRadius(27)
          .linearGradient({
            angle: 180,
            colors: [['#A6FFFFFF', 0.0], ['#96FFFFFF', 1.0]]  // 原版实心白 0.62
          })
          .border({ width: 1, color: '#59FFFFFF' })            // 白 0.35
          .translate({ x: this.activeTab * (this.navWidth / 3) + 5, y: 5 })
          .animation({ duration: 280, curve: Curve.Smooth })
      }
      // 三个 tab
      Row() {
        ForEach(this.tabLabels, (label: string, idx: number) => {
          Column() {
            // 原版：Material Baseline 矢量图标 + 文字，选中态 accent
            // 用 SVG 资源 + fillColor 染色，矢量缩放正确且与原版图标完全一致
            Image(this.tabIcon(idx))
              .width(22)
              .height(22)
              .fillColor(this.activeTab === idx ? C_ACCENT : '#5F574F')
            Text(label)
              .fontFamily(FONT_REGULAR)
          .fontSize(11)
              .fontWeight(this.activeTab === idx ? FontWeight.Medium : FontWeight.Normal)
              .fontColor(this.activeTab === idx ? C_ACCENT : C_INK_SOFT)
              .margin({ top: 3 })
          }
          .layoutWeight(1)
          .height('100%')
          .justifyContent(FlexAlign.Center)
          .onClick(() => { this.activeTab = idx; })
        }, (label: string) => label)
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height(64)
    .borderRadius(32)
    // 真毛玻璃：对导航背后的画面做模糊折射（原版 WaterLens 效果）
    // 灰度参数把背景去色，呈现原版那种灰蒙蒙的磨砂质感
    // 原版 WaterLens：模糊 + 折射，底色是 White 0.48 → 0.24 的半透明渐变
    .backdropBlur(28)
    // 半透明白渐变（0.56 → 0.20）：顶部留高光，底部接近全透，让底层内容真正透出来
    .linearGradient({
      angle: 180,
      colors: [['#8FFFFFFF', 0.0], ['#6BFFFFFF', 0.5], ['#33FFFFFF', 1.0]]
    })
    .border({ width: 1, color: '#8CFFFFFF' })   // 白 0.55
    .clip(true)
    .shadow({ radius: 16, color: '#12000000', offsetX: 0, offsetY: 4 })
    .margin({ bottom: 10 })
    .onAreaChange((oldValue: Area, newValue: Area) => {
      this.navWidth = Number(newValue.width);
    })
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column() {
        if (this.activeTab === 0) {
          // 不用 Scroll：原版课表按剩余高度均分行高（5 行铺满），滚动会让行高固定
          this.scheduleView()
        } else if (this.activeTab === 1) {
          this.studyView()
        } else {
          this.myView()
        }
      }
      .width('100%')
      .height('100%')
      .padding({ bottom: 84 })

      // 导航外层加 24dp 左右内边距（Stack 内子项 margin 会被忽略，改用 Row 包裹）
      Row() {
        this.liquidNav()
      }
      .width('100%')
      .padding({ left: 24, right: 24 })

      // 遮罩：Compose Dialog 默认 dimAmount 0.6（黑 60%），带淡入淡出
      if (this.showAllWeeks) {
        Stack({ alignContent: Alignment.Center }) {
          Column()
            .width('100%')
            .height('100%')
            .backgroundColor('#99000000')
            .opacity(this.wpAlpha)
            // 遮罩延伸进状态栏，对齐原版 Dialog 全屏 dim
            .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])
            .onClick(() => this.closeWeekPicker())

          this.weekPicker()
        }
        .width('100%')
        .height('100%')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(C_BG)
    // 背景延伸进底部系统栏（手势条）区域，去掉底部白边；子元素位置不变
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
  }
}
