import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import picker from '@ohos.file.picker';
import fileIo from '@ohos.file.fs';
import buffer from '@ohos.buffer';
import { courseStore } from '../model/Store';
import { CourseItem } from '../model/Course';
import { parseHtml, parsePlainText, ScheduleParseResult } from '../model/TimetableParser';
import { detectConflicts, ConflictInfo } from '../model/ConflictDetector';
import { C_INK, C_INK_SOFT, C_ACCENT, C_PAPER, FONT_REGULAR, FONT_MEDIUM } from '../ui/Theme';

/**
 * 导入课表 —— 逐像素对齐原版 ImportScreen.kt（Miuix/M3，900×1600 @394dpi 实机截图）
 *
 * 结构（单位 dp，均取自原版实机测量）：
 *  · 头部：statusBarsPadding + padding(水平 8 / 垂直 12)，左对齐标题 22sp（titleLarge），**无返回钮**
 *  · 滚动区：内容 padding 16，卡片填满宽度，圆角 18，底色 #F9F5F0，1dp 描边 #FCFAF7
 *  · 导入说明卡：内边距 16，Info 图标 24（20dp 圆）+ 8 + 标题 16sp/24，间隔 8，正文 14sp/20.3
 *  · 选择导入方式：16sp/24，与卡片间距 24 / 16
 *  · 方式卡：高 80，内边距 16，48dp 渐变方（圆角 12）+ 16 + 标题 16sp + 副标题 13sp + 右箭头 24dp
 *  · 使用步骤卡：标题 16sp/24，12，步骤行 = max(24, 文本) 高、行距 8，序号圆 24dp，字 12sp，文 14sp/19.9
 */
const C_CARD_BG: string = '#FFF9F5F0';
const C_CARD_EDGE: string = '#FFFCFAF7';
const C_BLACK: string = '#FF000000';
const C_DESC: string = '#FF594D46';
const C_CAPTION: string = '#FF898079';
const C_HINT: string = '#FF99908A';
const C_GRAD_END: string = '#FF83525D';
const C_WHITE: string = '#FFFFFFFF';
const C_DIALOG_BG: string = '#FFFFFBF8';

const STEP_1: string = '点击"在线导入"打开内置浏览器';
const STEP_2: string = '登录进入学校门户';
const STEP_3: string = '登录教务系统并进入"学期理论课表"页面';
const STEP_4: string = '点击右上角导入按钮(✓)直接导入课表';
const STEP_A: string = '在电脑上登录教务系统';
const STEP_B: string = '进入课表查询页面';
const STEP_C: string = '保存网页为HTML文件（选择"网页，全部"选项）';
const STEP_D: string = '点击"从文件导入"选择文件';

@Entry
@Component
struct ImportPage {
  @State busy: boolean = false;
  @State result: ScheduleParseResult | null = null;
  @State showResult: boolean = false;
  @State previewNames: string[] = [];

  // ---------- 解析 ----------
  private parseText(text: string): void {
    const body: string = text.trim();
    if (body.length === 0) {
      promptAction.showToast({ message: '文件内容为空' });
      this.result = null;
      return;
    }
    const looksHtml: boolean = body.indexOf('<') >= 0 && body.toLowerCase().indexOf('table') >= 0;
    const parsed: ScheduleParseResult = looksHtml ? parseHtml(body) : parsePlainText(body);
    this.result = parsed;
    const names: string[] = [];
    const limit: number = Math.min(parsed.courses.length, 5);
    for (let i: number = 0; i < limit; i++) {
      const c: CourseItem = parsed.courses[i];
      names.push('• ' + c.name + ' (' + c.teacher + ')');
    }
    this.previewNames = names;
  }

  private async pickFile(): Promise<void> {
    try {
      const options: picker.DocumentSelectOptions = new picker.DocumentSelectOptions();
      options.maxSelectNumber = 1;
      const docPicker: picker.DocumentViewPicker = new picker.DocumentViewPicker();
      const uris: string[] = await docPicker.select(options);
      if (uris.length === 0) {
        return;
      }
      this.busy = true;
      const file = fileIo.openSync(uris[0], fileIo.OpenMode.READ_ONLY);
      let text: string = '';
      try {
        const stat = fileIo.statSync(file.fd);
        const buf: ArrayBuffer = new ArrayBuffer(stat.size);
        fileIo.readSync(file.fd, buf);
        text = buffer.from(buf).toString('utf-8');
      } finally {
        fileIo.closeSync(file);
      }
      this.parseText(text);
      this.busy = false;
      this.showResult = true;
    } catch (e) {
      this.busy = false;
      const err: Error = e as Error;
      promptAction.showToast({ message: '读取文件失败: ' + err.message });
    }
  }

  private onlineImport(): void {
    promptAction.showToast({ message: '在线导入需在应用内登录教务系统，鸿蒙版暂未开通，请用「从文件导入」' });
  }

  private async confirmImport(): Promise<void> {
    const r: ScheduleParseResult | null = this.result;
    if (!r || !r.success) {
      return;
    }
    await courseStore.replaceAll(r.courses);
    promptAction.showToast({ message: '成功导入 ' + r.courses.length + ' 条课程' });
    router.back();
  }

  // ---------- 组件 ----------
  @Builder
  stepItem(num: string, text: string, h: number) {
    Row() {
      Stack() {
        Text(num)
          .fontSize(12)
          .fontFamily(FONT_MEDIUM)
          .fontColor(C_WHITE)
      }
      .width(24)
      .height(24)
      .borderRadius(12)
      .backgroundColor(C_ACCENT)

      Row().width(12)

      Text(text)
        .fontSize(14)
        .fontFamily(FONT_REGULAR)
        .fontColor(C_DESC)
        .lineHeight(19.9)
        .layoutWeight(1)
    }
    .width('100%')
    .height(h)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  importCard(iconRes: Resource, title: string, desc: string, isFile: boolean) {
    Row() {
      Stack() {
        Image(iconRes)
          .width(24)
          .height(24)
          .fillColor(C_WHITE)
      }
      .width(48)
      .height(48)
      .borderRadius(12)
      .linearGradient({
        direction: GradientDirection.RightBottom,
        colors: [[C_ACCENT, 0.0], [C_GRAD_END, 1.0]]
      })

      Row().width(16)

      Column() {
        Text(title)
          .fontSize(16)
          .fontFamily(FONT_MEDIUM)
          .fontColor(C_BLACK)
          .lineHeight(19.1)
        Text(desc)
          .fontSize(13)
          .fontFamily(FONT_REGULAR)
          .fontColor(C_DESC)
          .lineHeight(15.4)
      }
      .alignItems(HorizontalAlign.Start)

      Blank()

      Image($rawfile('ic_arrow_forward.svg'))
        .width(24)
        .height(24)
        .fillColor(C_DESC)
    }
    .width('100%')
    .height(80)
    .padding(15)
    .borderRadius(18)
    .backgroundColor(C_CARD_BG)
    .border({ width: 1, color: C_CARD_EDGE })
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      if (isFile) {
        this.pickFile();
      } else {
        this.onlineImport();
      }
    })
  }

  @Builder
  resultDialog() {
    Column() {
      if (this.result !== null && this.result.success) {
        Image($rawfile('ic_check_circle.svg'))
          .width(48)
          .height(48)
          .fillColor('#FF4CAF50')
      } else {
        Stack() {
          Text('!')
            .fontSize(26)
            .fontFamily(FONT_MEDIUM)
            .fontColor(C_ACCENT)
        }
        .width(48)
        .height(48)
        .borderRadius(24)
        .border({ width: 2, color: C_ACCENT })
      }

      Row().height(14)

      Text(this.result !== null && this.result.success ? '解析成功' : '解析失败')
        .fontSize(21)
        .fontFamily(FONT_MEDIUM)
        .fontColor(C_INK)

      Row().height(14)

      Column() {
        Text(this.result !== null ? this.result.message : '')
          .fontSize(14)
          .fontFamily(FONT_REGULAR)
          .fontColor(C_INK_SOFT)
          .width('100%')
          .textAlign(TextAlign.Start)

        if (this.result !== null && this.result.success) {
          if (this.result.semesterInfo.length > 0) {
            Row().height(10)
            Text('学期：' + this.result.semesterInfo)
              .fontSize(13)
              .fontFamily(FONT_REGULAR)
              .fontColor(C_INK_SOFT)
              .width('100%')
              .textAlign(TextAlign.Start)
          }
          Row().height(12)
          Text('课程列表：')
            .fontSize(14)
            .fontFamily(FONT_MEDIUM)
            .fontColor(C_INK)
            .width('100%')
            .textAlign(TextAlign.Start)
          Row().height(8)
          ForEach(this.previewNames, (line: string) => {
            Text(line)
              .fontSize(13)
              .fontFamily(FONT_REGULAR)
              .fontColor(C_INK)
              .width('100%')
              .textAlign(TextAlign.Start)
              .padding({ top: 2, bottom: 2 })
          }, (line: string) => line)
          if (this.result.courses.length > 5) {
            Text('...还有 ' + (this.result.courses.length - 5) + ' 门课程')
              .fontSize(13)
              .fontFamily(FONT_REGULAR)
              .fontColor(C_INK_SOFT)
              .width('100%')
              .textAlign(TextAlign.Start)
              .margin({ top: 4 })
          }
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Row().height(20)

      Row() {
        Text('取消')
          .fontSize(14)
          .fontFamily(FONT_MEDIUM)
          .fontColor(C_ACCENT)
          .padding({ left: 14, right: 14, top: 10, bottom: 10 })
          .onClick(() => {
            this.showResult = false;
          })

        Row().width(8)

        Text(this.result !== null && this.result.success ? '确认导入' : '关闭')
          .fontSize(14)
          .fontFamily(FONT_MEDIUM)
          .fontColor(C_WHITE)
          .padding({ left: 18, right: 18, top: 10, bottom: 10 })
          .borderRadius(20)
          .backgroundColor(this.result !== null && this.result.success ? C_ACCENT : '#FFBEB8B3')
          .onClick(() => {
            this.showResult = false;
            if (this.result !== null && this.result.success) {
              this.confirmImport();
            }
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
    }
    .width(320)
    .padding({ left: 24, right: 24, top: 24, bottom: 24 })
    .borderRadius(28)
    .backgroundColor(C_DIALOG_BG)
    .alignItems(HorizontalAlign.Center)
    .onClick(() => {
    })
  }

  build() {
    Stack() {
      Column() {
        // ---- 头部：左对齐大标题，原版无返回钮 ----
        Row() {
          Text('导入课表')
            .fontSize(22)
            .fontFamily(FONT_MEDIUM)
            .fontColor(C_BLACK)
            .lineHeight(29.7)
          Blank()
        }
        .width('100%')
        .padding({ left: 8, right: 8, top: 12, bottom: 12 })
        .alignItems(VerticalAlign.Center)

        // ---- 滚动区 ----
        Scroll() {
          Column() {
            // 导入说明
            Column() {
              Row() {
                Image($rawfile('ic_info.svg'))
                  .width(24)
                  .height(24)
                  .fillColor(C_ACCENT)
                Row().width(8)
                Text('导入说明')
                  .fontSize(17)
                  .fontFamily(FONT_MEDIUM)
                  .fontColor(C_INK)
                  .lineHeight(24)
              }
              .width('100%')
              .height(24)
              .alignItems(VerticalAlign.Center)

              Row().height(8)

              Text('支持从教务系统导出的课表HTML文件导入，或直接登录教务系统在线导入。')
                .fontSize(13.6)
                .fontFamily(FONT_REGULAR)
                .fontColor(C_DESC)
                .lineHeight(20.3)
                .width('100%')
                .textAlign(TextAlign.Start)
            }
            .width('100%')
            .padding(15)
            .borderRadius(18)
            .backgroundColor(C_CARD_BG)
            .border({ width: 1, color: C_CARD_EDGE })
            .alignItems(HorizontalAlign.Start)

            Row().height(24)

            Text('选择导入方式')
              .fontSize(16)
              .fontFamily(FONT_MEDIUM)
              .fontColor(C_BLACK)
              .lineHeight(24)
              .width('100%')
              .textAlign(TextAlign.Start)

            Row().height(16)

            this.importCard($rawfile('ic_folder.svg'), '从文件导入', '选择已保存的课表HTML文件', true)

            Row().height(12)

            this.importCard($rawfile('ic_cloud.svg'), '在线导入（推荐）', '登录教务系统直接导入', false)

            Row().height(24)

            // 使用步骤
            Column() {
              Text('使用步骤')
                .fontSize(17)
                .fontFamily(FONT_MEDIUM)
                .fontColor(C_INK)
                .lineHeight(19.9)

              Row().height(17.3)

              this.stepItem('1', STEP_1, 24)
              Row().height(8)
              this.stepItem('2', STEP_2, 24)
              Row().height(8)
              this.stepItem('3', STEP_3, 24)
              Row().height(8)
              this.stepItem('4', STEP_4, 24)
              Row().height(10.3)

              Text('或使用传统方式：')
                .fontSize(12)
                .fontFamily(FONT_REGULAR)
                .fontColor(C_CAPTION)
                .lineHeight(16)
                .width('100%')
                .textAlign(TextAlign.Start)

              Row().height(2.1)

              this.stepItem('A', STEP_A, 24)
              Row().height(8)
              this.stepItem('B', STEP_B, 24)
              Row().height(8)
              this.stepItem('C', STEP_C, 39.9)
              Row().height(8)
              this.stepItem('D', STEP_D, 24)
            }
            .width('100%')
            .padding(15)
            .borderRadius(18)
            .backgroundColor(C_CARD_BG)
            .border({ width: 1, color: C_CARD_EDGE })
            .alignItems(HorizontalAlign.Start)

            Row().height(16)

            Text('支持的教务系统：江西理工大学')
              .fontSize(12)
              .fontFamily(FONT_REGULAR)
              .fontColor(C_HINT)
              .lineHeight(16)
              .width('100%')
              .textAlign(TextAlign.Center)

            Row().height(80)
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 16, bottom: 0 })
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .align(Alignment.Top)
      }
      .width('100%')
      .height('100%')
      .alignItems(HorizontalAlign.Start)

      // ---- 解析结果弹窗 ----
      if (this.showResult) {
        Column() {
          this.resultDialog()
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor('#52000000')
        .onClick(() => {
          this.showResult = false;
        })
      }

      // ---- 解析中 ----
      if (this.busy) {
        Column() {
          LoadingProgress()
            .width(48)
            .height(48)
            .color(C_ACCENT)
          Row().height(16)
          Text('正在解析课表...')
            .fontSize(14)
            .fontFamily(FONT_REGULAR)
            .fontColor(C_DESC)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor(C_PAPER)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(C_PAPER)
  }
}
