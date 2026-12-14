import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { courseStore } from '../model/Store';
import { SemesterSettings, PeriodTime, defaultSettings } from '../model/Course';
import { C_PAPER, C_ACCENT, FONT_REGULAR, FONT_MEDIUM } from '../ui/Theme';

/**
 * 课表设置 —— 逐像素对齐原版 ScheduleSettingsScreen.kt + miuix HyperOSCard
 *
 * 原版实机测量（900×1600 @2.4625px/dp，状态栏 24dp，Scaffold padding 16）：
 *  · 标题「学期日期」titleLarge 22sp/SemiBold，行盒 29.6，墨迹 y 43.86..64.16
 *  · 卡片：x 15.84..349.6（宽 333.8 = 365.7-2*16），圆角 16，底 #F9F5F0，1dp 描边 #FCFAF8
 *  · 学期日期卡高 72（内 Row padding 16 + IconButton 40），中心 121.25
 *  · 「学期开始日期:」16sp #000；日期 16sp #E54728；刷新图标 24dp、IconButton 40dp
 *  · 卡片间 24；「课程时间」同标题样式，下行 8；「提示: 点击时间可以编辑」12sp #594D46
 *  · 节次卡高 56.1、连续排列（无间隙）；「第 N 节」16sp SemiBold，时间 16sp #E54728，
 *    三段 SpaceEvenly（余量均分，实测起点 157.6 / 229.9 / 260.2）
 *  · 底部「保存设置」高 56、圆角 12、底 #F0F0F0、字 16sp SemiBold #303030，上下 16
 */
const C_CARD_BG: string = '#FFF9F5F0';
const C_CARD_EDGE: string = '#FFFCFAF8';
const C_INK_PURE: string = '#FF000000';
const C_HINT: string = '#FF594D46';
const C_BTN_BG: string = '#FFF0F0F0';
const C_BTN_INK: string = '#FF303030';

@Entry
@Component
struct ScheduleSettingsPage {
  @State startDate: number = 0;
  @State periodTimes: PeriodTime[] = defaultSettings().periodTimes;

  @State showDateDlg: boolean = false;
  @State dlgYear: string = '';
  @State dlgMonth: string = '';
  @State dlgDay: string = '';
  @State dlgError: boolean = false;

  @State showTimeDlg: boolean = false;
  private editIndex: number = 0;
  @State editStart: boolean = true;
  @State dlgHour: string = '';
  @State dlgMinute: string = '';

  aboutToAppear(): void {
    const s: SemesterSettings = courseStore.settings;
    // 原版 initialStartDate：未设置时用今天
    this.startDate = s.startDate > 0 ? s.startDate : new Date().getTime();
    const list: PeriodTime[] = [];
    for (const p of s.periodTimes) {
      list.push({ period: p.period, startTime: p.startTime, endTime: p.endTime } as PeriodTime);
    }
    this.periodTimes = list;
  }

  private pad2(v: number): string {
    return v < 10 ? `0${v}` : `${v}`;
  }

  private dateLabel(): string {
    const d: Date = this.startDate > 0 ? new Date(this.startDate) : new Date();
    return `${d.getFullYear()}-${this.pad2(d.getMonth() + 1)}-${this.pad2(d.getDate())}`;
  }

  private openDateDlg(): void {
    const d: Date = this.startDate > 0 ? new Date(this.startDate) : new Date();
    this.dlgYear = `${d.getFullYear()}`;
    this.dlgMonth = `${d.getMonth() + 1}`;
    this.dlgDay = `${d.getDate()}`;
    this.dlgError = false;
    this.showDateDlg = true;
  }

  private confirmDateDlg(): void {
    const y: number = parseInt(this.dlgYear, 10);
    const m: number = parseInt(this.dlgMonth, 10);
    const dd: number = parseInt(this.dlgDay, 10);
    if (isNaN(y) || isNaN(m) || isNaN(dd) || y <= 0 || m < 1 || m > 12 || dd < 1) {
      this.dlgError = true;
      return;
    }
    const maxDay: number = new Date(y, m, 0).getDate();
    if (dd > maxDay) {
      this.dlgError = true;
      return;
    }
    const picked: Date = new Date(y, m - 1, dd, 0, 0, 0, 0);
    this.startDate = picked.getTime();
    this.showDateDlg = false;
  }

  private openTimeDlg(idx: number, isStart: boolean): void {
    const t: string = isStart ? this.periodTimes[idx].startTime : this.periodTimes[idx].endTime;
    const parts: string[] = t.split(':');
    this.dlgHour = parts.length > 0 ? parts[0] : '00';
    this.dlgMinute = parts.length > 1 ? parts[1] : '00';
    this.editStart = isStart;
    this.editIndex = idx;
    this.showTimeDlg = true;
  }

  private confirmTimeDlg(): void {
    let h: number = parseInt(this.dlgHour, 10);
    let m: number = parseInt(this.dlgMinute, 10);
    if (isNaN(h)) {
      h = 0;
    }
    if (isNaN(m)) {
      m = 0;
    }
    h = Math.min(23, Math.max(0, h));
    m = Math.min(59, Math.max(0, m));
    const value: string = `${this.pad2(h)}:${this.pad2(m)}`;
    const list: PeriodTime[] = [];
    for (let i = 0; i < this.periodTimes.length; i++) {
      const p: PeriodTime = this.periodTimes[i];
      if (i === this.editIndex) {
        list.push({
          period: p.period,
          startTime: this.editStart ? value : p.startTime,
          endTime: this.editStart ? p.endTime : value
        } as PeriodTime);
      } else {
        list.push({ period: p.period, startTime: p.startTime, endTime: p.endTime } as PeriodTime);
      }
    }
    this.periodTimes = list;
    this.showTimeDlg = false;
  }

  private refreshStartDate(): void {
    const s: SemesterSettings = courseStore.settings;
    if (s.startDate > 0) {
      this.startDate = s.startDate;
      promptAction.showToast({ message: `已刷新开学日期为: ${this.dateLabel()}` });
    } else {
      promptAction.showToast({ message: '当前课表未设置开学日期' });
    }
  }

  private async save(): Promise<void> {
    const next: SemesterSettings = courseStore.settings;
    next.startDate = this.startDate;
    next.periodTimes = this.periodTimes;
    await courseStore.saveSettings(next);
    promptAction.showToast({ message: '设置已保存' });
    setTimeout(() => {
      router.back();
    }, 700);
  }

  // ---------------- 弹窗（HyperOSAlertDialog） ----------------
  @Builder
  dateDialog() {
    Column() {
      Text('选择日期')
        .fontFamily(FONT_MEDIUM)
        .fontSize(22)
        .lineHeight(29.6)
        .fontColor(C_INK_PURE)
        .width('100%')
        .textAlign(TextAlign.Start)
        .margin({ bottom: 8 })

      if (this.dlgError) {
        Text('请完整填写日期信息')
          .fontFamily(FONT_REGULAR)
          .fontSize(12)
          .fontColor('#FFD93025')
          .width('100%')
          .margin({ bottom: 8 })
      }

      Row() {
        Text('年: ')
          .fontFamily(FONT_REGULAR)
          .fontSize(16)
          .fontColor(C_INK_PURE)
          .width(60)
        TextInput({ text: this.dlgYear })
          .fontFamily(FONT_REGULAR)
          .fontSize(16)
          .fontColor(C_INK_PURE)
          .type(InputType.Number)
          .width(100)
          .height(51.6)
          .padding({ left: 14, right: 14 })
          .borderRadius(14)
          .backgroundColor('#FFF0F0F0')
          .onChange((v: string) => { this.dlgYear = v; })
      }
      .width('100%')
      .height(51.6)

      Row().height(8.1)

      Row() {
        Text('月: ')
          .fontFamily(FONT_REGULAR)
          .fontSize(16)
          .fontColor(C_INK_PURE)
          .width(60)
        TextInput({ text: this.dlgMonth })
          .fontFamily(FONT_REGULAR)
          .fontSize(16)
          .fontColor(C_INK_PURE)
          .type(InputType.Number)
          .width(100)
          .height(51.6)
          .padding({ left: 14, right: 14 })
          .borderRadius(14)
          .backgroundColor('#FFF0F0F0')
          .onChange((v: string) => { this.dlgMonth = v; })
      }
      .width('100%')
      .height(51.6)

      Row().height(8.1)

      Row() {
        Text('日: ')
          .fontFamily(FONT_REGULAR)
          .fontSize(16)
          .fontColor(C_INK_PURE)
          .width(60)
        TextInput({ text: this.dlgDay })
          .fontFamily(FONT_REGULAR)
          .fontSize(16)
          .fontColor(C_INK_PURE)
          .type(InputType.Number)
          .width(100)
          .height(51.6)
          .padding({ left: 14, right: 14 })
          .borderRadius(14)
          .backgroundColor('#FFF0F0F0')
          .onChange((v: string) => { this.dlgDay = v; })
      }
      .width('100%')
      .height(51.6)

      Row() {
        Text('取消')
          .fontFamily(FONT_REGULAR)
          .fontSize(16)
          .fontColor(C_INK_PURE)
          .layoutWeight(1)
          .height(45.5)
          .textAlign(TextAlign.Center)
          .borderRadius(22.75)
          .backgroundColor('#22000000')
          .onClick(() => { this.showDateDlg = false; })
        Row().width(14.6)
        Text('确定')
          .fontFamily(FONT_MEDIUM)
          .fontSize(16)
          .fontColor('#FFFFFFFF')
          .layoutWeight(1)
          .height(45.5)
          .textAlign(TextAlign.Center)
          .borderRadius(22.75)
          .backgroundColor(C_ACCENT)
          .onClick(() => this.confirmDateDlg())
      }
      .width('100%')
      .margin({ top: 20 })
    }
    .width(312)
    .padding({ left: 20, right: 20, top: 20, bottom: 20 })
    .borderRadius(24)
    .backgroundColor('#2EFFFFFF')
    .backdropBlur(24)
    .border({ width: 1, color: '#2EFFFFFF' })
    // 原版 Dialog 居中于「状态栏下→屏底」的整个窗口，鸿蒙页面区少了手势条
    .offset({ y: 14.14 })
  }

  @Builder
  timeDialog() {
    Column() {
      Text('编辑时间')
        .fontFamily(FONT_MEDIUM)
        .fontSize(22)
        .lineHeight(29.6)
        .fontColor(C_INK_PURE)
        .width('100%')
        .textAlign(TextAlign.Start)
        .margin({ bottom: 8 })

      Row() {
        Stack({ alignContent: Alignment.TopStart }) {
          TextInput({ text: this.dlgHour })
            .fontFamily(FONT_REGULAR)
            .fontSize(16)
            .fontColor(C_INK_PURE)
            .type(InputType.Number)
            .width(78)
            .height(51.6)
            .padding({ left: 12, right: 12, top: 14 })
            .borderRadius(14)
            .backgroundColor('#FFF0F0F0')
            .onChange((v: string) => { this.dlgHour = v; })
          Text('时')
            .fontFamily(FONT_REGULAR)
            .fontSize(10)
            .fontColor('#FF7E766F')
            .margin({ left: 12, top: 6 })
        }
        .width(78)
        .height(51.6)

        Row().width(20.7)

        Stack({ alignContent: Alignment.TopStart }) {
          TextInput({ text: this.dlgMinute })
            .fontFamily(FONT_REGULAR)
            .fontSize(16)
            .fontColor(C_INK_PURE)
            .type(InputType.Number)
            .width(78)
            .height(51.6)
            .padding({ left: 12, right: 12, top: 14 })
            .borderRadius(14)
            .backgroundColor('#FFF0F0F0')
            .onChange((v: string) => { this.dlgMinute = v; })
          Text('分')
            .fontFamily(FONT_REGULAR)
            .fontSize(10)
            .fontColor('#FF7E766F')
            .margin({ left: 12, top: 6 })
        }
        .width(78)
        .height(51.6)
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)

      Row() {
        Text('取消')
          .fontFamily(FONT_REGULAR)
          .fontSize(16)
          .fontColor(C_INK_PURE)
          .layoutWeight(1)
          .height(45.5)
          .textAlign(TextAlign.Center)
          .borderRadius(22.75)
          .backgroundColor('#22000000')
          .onClick(() => { this.showTimeDlg = false; })
        Row().width(14.6)
        Text('确定')
          .fontFamily(FONT_MEDIUM)
          .fontSize(16)
          .fontColor('#FFFFFFFF')
          .layoutWeight(1)
          .height(45.5)
          .textAlign(TextAlign.Center)
          .borderRadius(22.75)
          .backgroundColor(C_ACCENT)
          .onClick(() => this.confirmTimeDlg())
      }
      .width('100%')
      .margin({ top: 20 })
    }
    .width(312)
    .padding({ left: 20, right: 20, top: 20, bottom: 20 })
    .borderRadius(24)
    .backgroundColor('#2EFFFFFF')
    .backdropBlur(24)
    .border({ width: 1, color: '#2EFFFFFF' })
    .offset({ y: 14.14 })
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Column() {
        // ---- 学期日期 ----
        Text('学期日期')
          .fontFamily(FONT_MEDIUM)
          .fontSize(22)
          .lineHeight(29.6)
          .letterSpacing(0)
          .fontColor(C_INK_PURE)
          .width('100%')
          .textAlign(TextAlign.Start)

        Column() {
          Row() {
            Text('学期开始日期:')
              .fontFamily(FONT_REGULAR)
              .fontSize(16)
              .fontColor(C_INK_PURE)
              .layoutWeight(1)
              .textAlign(TextAlign.Start)

            Row() {
              Text(this.dateLabel())
                .fontFamily(FONT_REGULAR)
                .fontSize(16)
                .fontColor(C_ACCENT)
                .onClick(() => this.openDateDlg())

              Stack() {
                Image($rawfile('ic_refresh.svg'))
                  .width(24)
                  .height(24)
                  .fillColor(C_INK_PURE)
              }
              .width(40)
              .height(40)
              .onClick(() => this.refreshStartDate())
            }
            .height(40)
            // 原版内层 Row 默认 Top 对齐：日期比左侧标签高约 9.5dp
            .alignItems(VerticalAlign.Top)
          }
          .width('100%')
          .height(40)
          .padding({ left: 15, right: 15 })
          .alignItems(VerticalAlign.Center)
        }
        .width('100%')
        .height(72)
        .margin({ top: 16 })
        .justifyContent(FlexAlign.Center)
        .borderRadius(16)
        .backgroundColor(C_CARD_BG)
        .border({ width: 1, color: C_CARD_EDGE })

        // ---- 课程时间 ----
        Text('课程时间')
          .fontFamily(FONT_MEDIUM)
          .fontSize(22)
          .lineHeight(29.7)
          .fontColor(C_INK_PURE)
          .width('100%')
          .textAlign(TextAlign.Start)
          .margin({ top: 24 })

        Text('提示: 点击时间可以编辑')
          .fontFamily(FONT_REGULAR)
          .fontSize(12)
          .lineHeight(16.2)
          .fontColor(C_HINT)
          .width('100%')
          .textAlign(TextAlign.Start)
          .margin({ top: 8.1 })

        // ---- 节次列表 ----
        Column() {
          ForEach(this.periodTimes, (p: PeriodTime, idx: number) => {
            Row() {
              Text(`第 ${p.period} 节`)
                .fontFamily(FONT_MEDIUM)
                .fontSize(16)
                .lineHeight(24)
                .fontColor(C_INK_PURE)
                .layoutWeight(1)
                .textAlign(TextAlign.Start)

              Row() {
                Text(p.startTime)
                  .fontFamily(FONT_REGULAR)
                  .fontSize(16)
                  .fontColor(C_ACCENT)
                  .onClick(() => this.openTimeDlg(idx, true))
                Text('-')
                  .fontFamily(FONT_REGULAR)
                  .fontSize(16)
                  .fontColor(C_INK_PURE)
                Text(p.endTime)
                  .fontFamily(FONT_REGULAR)
                  .fontSize(16)
                  .fontColor(C_ACCENT)
                  .onClick(() => this.openTimeDlg(idx, false))
              }
              .layoutWeight(2)
              .height('100%')
              .justifyContent(FlexAlign.SpaceEvenly)
              .alignItems(VerticalAlign.Center)
            }
            .width('100%')
            .height(56.1)
            .padding({ left: 15, right: 15 })
            .alignItems(VerticalAlign.Center)
            .borderRadius(16)
            .backgroundColor(C_CARD_BG)
            .border({ width: 1, color: C_CARD_EDGE })
          }, (p: PeriodTime) => `${p.period}_${p.startTime}_${p.endTime}`)
        }
        .width('100%')
        .layoutWeight(1)
        .margin({ top: 6.7 })
        .alignItems(HorizontalAlign.Start)

        // ---- 保存 ----
        Button('保存设置')
          .width('100%')
          .height(56)
          .borderRadius(12)
          .backgroundColor(C_BTN_BG)
          .fontFamily(FONT_MEDIUM)
          .fontSize(16)
          .fontColor(C_BTN_INK)
          .padding(0)
          .margin({ top: 16 })
          .onClick(() => this.save())
      }
      .width('100%')
      .height('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 16 })
      .alignItems(HorizontalAlign.Start)

      // ---- 弹窗 ----
      if (this.showDateDlg || this.showTimeDlg) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor('#99000000')
          .onClick(() => {
            this.showDateDlg = false;
            this.showTimeDlg = false;
          })

        if (this.showDateDlg) {
          this.dateDialog()
        }
        if (this.showTimeDlg) {
          this.timeDialog()
        }
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(C_PAPER)
    // 内容延伸到物理屏底（原版为沉浸式，按钮距屏底 16dp）
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
  }
}
