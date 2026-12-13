import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { CxAuth } from '../chaoxing/CxAuth';
import {
  CxCourseItem, CxExamItem, CxWorkItem, courseTint
} from '../chaoxing/CxModel';
import {
  fetchCourses, fetchExams, fetchRealName, syncAllWorks, CxCoursesResult, CxExamsResult, CxWorksResult, cxClearCache
} from '../chaoxing/CxService';
import { parseRemainSeconds } from '../chaoxing/CxParser';
import {
  C_BG, C_CARD, C_INK, C_INK_SOFT, C_MUTED, C_ACCENT, C_ACCENT_SOFT, C_LINE,
  C_BLUE, FONT_REGULAR, FONT_MEDIUM
} from '../ui/Theme';

/**
 * 学习通主页 —— 对齐原版 ui/screens/ChaoxingScreen.kt 的信息结构
 * 账号卡 / 汇总 / 我的课程 / 待办作业 / 考试
 */
@Entry
@Component
struct ChaoxingHome {
  @State loggedIn: boolean = false;
  @State uid: string = '';
  @State realName: string = '';
  @State courses: CxCourseItem[] = [];
  @State works: CxWorkItem[] = [];
  @State exams: CxExamItem[] = [];
  @State loading: boolean = false;
  @State loadingText: string = '';
  @State msg: string = '';

  async aboutToAppear(): Promise<void> {
    await this.bootstrap();
  }

  onPageShow(): void {
    // 从登录页返回时刷新登录态
    this.bootstrap();
  }

  private async bootstrap(): Promise<void> {
    await CxAuth.init(getContext(this));
    this.loggedIn = CxAuth.isLoggedIn();
    this.uid = CxAuth.uid();
    this.realName = CxAuth.realName();
    if (!this.loggedIn) {
      this.courses = [];
      this.works = [];
      this.exams = [];
      return;
    }
    if (this.courses.length === 0 && !this.loading) {
      await this.refresh();
    }
  }

  private async refresh(): Promise<void> {
    if (!this.loggedIn || this.loading) {
      return;
    }
    this.loading = true;
    this.msg = '';
    try {
      this.loadingText = '正在拉取课程…';
      const cr: CxCoursesResult = await fetchCourses();
      if (!cr.ok) {
        this.msg = cr.msg;
        this.loading = false;
        return;
      }
      this.courses = cr.items;
      // 首页「我的课程」卡片要显示课程数，落盘一份
      await CxAuth.setCourseCount(cr.items.length);

      if (this.realName.length === 0) {
        this.loadingText = '正在取账号信息…';
        const n: string = await fetchRealName();
        if (n.length > 0) {
          this.realName = n;
          await CxAuth.saveRealName(n);
        }
      }

      this.loadingText = '正在同步考试…';
      const er: CxExamsResult = await fetchExams();
      this.exams = er.ok ? er.items : [];

      this.loadingText = '正在同步作业（逐课请求，需要一会儿）…';
      const wr: CxWorksResult = await syncAllWorks(this.courses);
      this.works = wr.items;
      if (wr.items.length === 0 && wr.failed > 0) {
        this.msg = '作业接口没有返回数据（' + wr.failed + ' 门课失败），可能是登录态过期';
      }
    } catch (e) {
      this.msg = '同步失败';
    } finally {
      this.loading = false;
      this.loadingText = '';
    }
  }

  /** 未完成作业：未交的在前，剩余时间最短的排最上（对齐原版排序） */
  private pendingWorks(): CxWorkItem[] {
    const list: CxWorkItem[] = [];
    for (const w of this.works) {
      if (w.status.indexOf('已完成') < 0 && w.status.indexOf('已交') < 0) {
        list.push(w);
      }
    }
    list.sort((a: CxWorkItem, b: CxWorkItem): number => {
      const sa: number = parseRemainSeconds(a.remaining);
      const sb: number = parseRemainSeconds(b.remaining);
      if (sa < sb) {
        return -1;
      }
      if (sa > sb) {
        return 1;
      }
      return 0;
    });
    return list;
  }

  private async doLogout(): Promise<void> {
    await CxAuth.logout();
    cxClearCache();
    this.loggedIn = false;
    this.uid = '';
    this.realName = '';
    this.courses = [];
    this.works = [];
    this.exams = [];
    promptAction.showToast({ message: '已退出学习通' });
  }

  @Builder
  header() {
    Row() {
      Text('‹')
        .fontFamily(FONT_REGULAR)
        .fontSize(28)
        .fontColor(C_INK)
        .width(36)
        .textAlign(TextAlign.Center)
        .onClick(() => {
          router.back();
        })
      Text('学习通')
        .fontFamily(FONT_MEDIUM)
        .fontSize(22)
        .fontWeight(FontWeight.Medium)
        .fontColor(C_INK)
        .layoutWeight(1)
      if (this.loggedIn) {
        Text(this.loading ? '同步中' : '刷新')
          .fontFamily(FONT_REGULAR)
          .fontSize(13)
          .fontColor(this.loading ? C_MUTED : C_INK_SOFT)
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .onClick(() => {
            if (!this.loading) {
              cxClearCache();
              this.courses = [];
              this.refresh();
            }
          })
      }
    }
    .width('100%')
    .height(56)
    .padding({ left: 4, right: 10 })
  }

  @Builder
  accountCard() {
    Row() {
      // 头像位：原版用 photo.chaoxing.com（需登录态带 cookie，图片组件拿不到），这里用首字母圆牌
      Stack() {
        Circle()
          .width(52)
          .height(52)
          .fill(C_ACCENT_SOFT)
        Text(this.loggedIn ? (this.realName.length > 0 ? this.realName.substring(0, 1) : '学') : '通')
          .fontFamily(FONT_MEDIUM)
          .fontSize(22)
          .fontColor(C_ACCENT)
      }
      .width(52)
      .height(52)

      Column() {
        Text(this.loggedIn ? (this.realName.length > 0 ? this.realName : '已登录学习通') : '登录学习通')
          .fontFamily(FONT_MEDIUM)
          .fontSize(16)
          .fontColor(C_INK)
        Text(this.loggedIn ? ('UID ' + this.uid) : '用官方页面登录，账号密码不经过本应用')
          .fontFamily(FONT_REGULAR)
          .fontSize(11)
          .fontColor(C_MUTED)
          .margin({ top: 4 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: 14 })

      if (this.loggedIn) {
        Text('退出')
          .fontFamily(FONT_REGULAR)
          .fontSize(12)
          .fontColor(C_INK_SOFT)
          .padding({ left: 12, right: 4, top: 8, bottom: 8 })
          .onClick(() => {
            this.doLogout();
          })
      } else {
        Text('登录')
          .fontFamily(FONT_REGULAR)
          .fontSize(13)
          .fontColor(C_ACCENT)
          .padding({ left: 14, right: 14, top: 7, bottom: 7 })
          .border({ width: 1, color: C_ACCENT, radius: 100 })
          .onClick(() => {
            router.pushUrl({ url: 'pages/ChaoxingLogin' });
          })
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor(C_CARD)
    .borderRadius(12)
  }

  @Builder
  summaryRow() {
    Row() {
      this.summaryCell(String(this.courses.length), '课程')
      Divider().vertical(true).height(28).color(C_LINE)
      this.summaryCell(String(this.pendingWorks().length), '待办')
      Divider().vertical(true).height(28).color(C_LINE)
      this.summaryCell(String(this.exams.length), '考试')
    }
    .width('100%')
    .padding({ top: 12, bottom: 12 })
    .backgroundColor(C_CARD)
    .borderRadius(12)
    .margin({ top: 10 })
  }

  @Builder
  summaryCell(value: string, label: string) {
    Column() {
      Text(value)
        .fontFamily(FONT_MEDIUM)
        .fontSize(20)
        .fontColor(C_INK)
      Text(label)
        .fontFamily(FONT_REGULAR)
        .fontSize(10)
        .fontColor(C_MUTED)
        .margin({ top: 2 })
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  sectionTitle(title: string, count: string) {
    Row() {
      Text(title)
        .fontFamily(FONT_MEDIUM)
        .fontSize(14)
        .fontColor(C_INK)
      Blank()
      Text(count)
        .fontFamily(FONT_REGULAR)
        .fontSize(11)
        .fontColor(C_MUTED)
    }
    .width('100%')
    .padding({ left: 4, right: 4, top: 18, bottom: 8 })
  }

  @Builder
  courseRow(c: CxCourseItem) {
    Row() {
      Stack() {
        Circle().width(38).height(38).fill(courseTint(c.name))
        Text(c.name.substring(0, 1))
          .fontFamily(FONT_MEDIUM)
          .fontSize(16)
          .fontColor('#FFFFFFFF')
      }
      .width(38)
      .height(38)

      Column() {
        Text(c.name)
          .fontFamily(FONT_REGULAR)
          .fontSize(14)
          .fontColor(C_INK)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (c.teacher.length > 0) {
          Text(c.teacher)
            .fontFamily(FONT_REGULAR)
            .fontSize(11)
            .fontColor(C_MUTED)
            .margin({ top: 3 })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: 12 })

      Text('›')
        .fontFamily(FONT_REGULAR)
        .fontSize(18)
        .fontColor(C_MUTED)
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 10, bottom: 10 })
    .onClick(() => {
      promptAction.showToast({ message: '课程详情页下一步接' });
    })
  }

  @Builder
  workRow(w: CxWorkItem) {
    Column() {
      Row() {
        Text(w.name)
          .fontFamily(FONT_REGULAR)
          .fontSize(13)
          .fontColor(C_INK)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        Text(w.status)
          .fontFamily(FONT_REGULAR)
          .fontSize(10)
          .fontColor(C_ACCENT)
          .margin({ left: 8 })
      }
      .width('100%')

      Row() {
        Text(w.courseName)
          .fontFamily(FONT_REGULAR)
          .fontSize(10)
          .fontColor(C_MUTED)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        if (w.remaining.length > 0) {
          Text(w.remaining)
            .fontFamily(FONT_REGULAR)
            .fontSize(10)
            .fontColor(C_INK_SOFT)
        }
      }
      .width('100%')
      .margin({ top: 4 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: 14, right: 14, top: 9, bottom: 9 })
  }

  @Builder
  examRow(e: CxExamItem) {
    Column() {
      Row() {
        Text(e.name)
          .fontFamily(FONT_REGULAR)
          .fontSize(13)
          .fontColor(C_INK)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        Text(e.score.length > 0 ? (e.score + ' 分') : e.statusText)
          .fontFamily(FONT_REGULAR)
          .fontSize(10)
          .fontColor(e.score.length > 0 ? C_BLUE : C_MUTED)
          .margin({ left: 8 })
      }
      .width('100%')
      Text(e.startTime.length > 0 ? (e.startTime + ' 开考') : e.timeText)
        .fontFamily(FONT_REGULAR)
        .fontSize(10)
        .fontColor(C_MUTED)
        .margin({ top: 4 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: 14, right: 14, top: 9, bottom: 9 })
  }

  build() {
    Column() {
      this.header()

      if (!this.loggedIn) {
        Column() {
          this.accountCard()
          Text('登录后可同步课程、作业、考试；登录页是学习通官方页面，本应用只取 cookie，不接触密码。')
            .fontFamily(FONT_REGULAR)
            .fontSize(11)
            .fontColor(C_MUTED)
            .lineHeight(17)
            .margin({ top: 12 })
            .padding({ left: 4, right: 4 })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8 })
      } else {
        Scroll() {
          Column() {
            this.accountCard()
            this.summaryRow()

            if (this.loading) {
              Row() {
                LoadingProgress().width(16).height(16).color(C_ACCENT)
                Text(this.loadingText)
                  .fontFamily(FONT_REGULAR)
                  .fontSize(11)
                  .fontColor(C_MUTED)
                  .margin({ left: 8 })
                  .layoutWeight(1)
              }
              .width('100%')
              .padding({ left: 6, right: 6, top: 12, bottom: 4 })
            }

            if (this.msg.length > 0) {
              Text(this.msg)
                .fontFamily(FONT_REGULAR)
                .fontSize(11)
                .fontColor(C_ACCENT)
                .width('100%')
                .padding({ left: 6, right: 6, top: 10, bottom: 2 })
            }

            this.sectionTitle('我的课程', String(this.courses.length) + ' 门')
            Column() {
              if (this.courses.length === 0) {
                Text(this.loading ? '加载中…' : '没有课程')
                  .fontFamily(FONT_REGULAR)
                  .fontSize(12)
                  .fontColor(C_MUTED)
                  .padding(14)
              } else {
                ForEach(this.courses.slice(0, 6), (c: CxCourseItem) => {
                  this.courseRow(c)
                }, (c: CxCourseItem) => c.courseId + c.name)
              }
            }
            .width('100%')
            .backgroundColor(C_CARD)
            .borderRadius(12)

            this.sectionTitle('待办作业', String(this.pendingWorks().length) + ' 条')
            Column() {
              if (this.pendingWorks().length === 0) {
                Text(this.loading ? '加载中…' : '没有待办作业')
                  .fontFamily(FONT_REGULAR)
                  .fontSize(12)
                  .fontColor(C_MUTED)
                  .padding(14)
              } else {
                ForEach(this.pendingWorks().slice(0, 8), (w: CxWorkItem) => {
                  this.workRow(w)
                }, (w: CxWorkItem) => w.name + w.url)
              }
            }
            .width('100%')
            .backgroundColor(C_CARD)
            .borderRadius(12)

            this.sectionTitle('考试', String(this.exams.length) + ' 场')
            Column() {
              if (this.exams.length === 0) {
                Text(this.loading ? '加载中…' : '没有考试记录')
                  .fontFamily(FONT_REGULAR)
                  .fontSize(12)
                  .fontColor(C_MUTED)
                  .padding(14)
              } else {
                ForEach(this.exams.slice(0, 8), (e: CxExamItem) => {
                  this.examRow(e)
                }, (e: CxExamItem) => e.name + e.startTime)
              }
            }
            .width('100%')
            .backgroundColor(C_CARD)
            .borderRadius(12)
          }
          .width('100%')
          .padding({ left: 16, right: 16, bottom: 40 })
        }
        .width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(C_BG)
  }
}
