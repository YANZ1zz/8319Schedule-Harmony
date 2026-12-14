import promptAction from '@ohos.promptAction';
import { C_ACCENT, C_PAPER, FONT_REGULAR, FONT_MEDIUM } from '../ui/Theme';

/**
 * 桌面小部件 —— 逐像素对齐原版 WidgetSettingsScreen.kt（900×1600 @2.4625px/dp）
 *
 * 原版实机测量（dp，状态栏 24 + Scaffold 内边距 16 = 内容顶 40）：
 *  · 标题「桌面小部件」headlineSmall 24sp / 行盒 32.1 / SemiBold / #000，墨迹 y 39.8..71.9
 *  · 副标题 bodyMedium 14sp / 行盒 20.3 / #594D46，y 87.7..108
 *  · 分隔线 1dp #E0E0E0，y 123.9
 *  · 分节标题「选择小部件类型」titleMedium 16sp / 行盒 24.4 / #000，y 140.5
 *  · 小部件卡：x 15.84..349.6、高 92.6、圆角 16、底 #F9F6F1、1dp 描边 #FCFAF8
 *    - 图标底 56×56 圆角 14，accent@12% 叠卡底 = #F7E1D9；图标 Material widgets 28dp accent
 *    - 标题 16sp/24.4 SemiBold、间隔 4、说明 12sp/16.25 #594D46（换 2 行，宽 230.2）
 *  · 第二个分隔线 y 344.8；「使用说明」y 361.4
 *  · 步骤卡：高 160、内边距 16，四行各 32.08（上下 4 + 圆点 24）
 *    - 圆点直径 23.95 accent，数字 12sp Bold 白
 *    - 文字缩进 12，14sp/20.3 #594D46
 */
const C_CARD_BG: string = '#FFF9F6F1';
const C_CARD_EDGE: string = '#FFFCFAF8';
const C_INK_PURE: string = '#FF000000';
const C_BODY: string = '#FF594D46';
const C_DIVIDER_LINE: string = '#FFE0E0E0';
const C_ICON_BOX: string = '#FFF7E1D9';

interface WidgetStep {
  no: string;
  text: string;
  key: string;
}

@Entry
@Component
struct WidgetsPage {
  private steps: WidgetStep[] = [
    { no: '1', text: '桌面长按选择小部件', key: '1' },
    { no: '2', text: '选择"江理课程表"', key: '2' },
    { no: '3', text: '确认后小部件将添加到您的桌面', key: '3' },
    { no: '4', text: '您可以长按小部件调整大小和位置', key: '4' }
  ];

  @Builder
  dividerLine() {
    Row()
      .width('100%')
      .height(1)
      .backgroundColor(C_DIVIDER_LINE)
  }

  @Builder
  sectionTitle(text: string) {
    Text(text)
      .fontFamily(FONT_MEDIUM)
      .fontSize(16)
      .lineHeight(24.4)
      .fontColor(C_INK_PURE)
      .width('100%')
      .textAlign(TextAlign.Start)
  }

  @Builder
  stepRow(step: WidgetStep) {
    Row() {
      Stack() {
        Text(step.no)
          .fontFamily(FONT_MEDIUM)
          .fontSize(12)
          .fontColor('#FFFFFFFF')
          .textAlign(TextAlign.Center)
      }
      .width(24)
      .height(24)
      .borderRadius(12)
      .backgroundColor(C_ACCENT)

      Row().width(12)

      Text(step.text)
        .fontFamily(FONT_REGULAR)
        .fontSize(14)
        .lineHeight(20.3)
        .fontColor(C_BODY)
        .layoutWeight(1)
        .textAlign(TextAlign.Start)
    }
    .width('100%')
    .height(32)
    .padding({ top: 4, bottom: 4 })
    .alignItems(VerticalAlign.Center)
  }

  build() {
    Column({ space: 16 }) {
      // ---- 标题 ----
      Text('桌面小部件')
        .fontFamily(FONT_MEDIUM)
        .fontSize(24)
        .lineHeight(32.1)
        .fontColor(C_INK_PURE)
        .width('100%')
        .textAlign(TextAlign.Start)

      Text('将课表添加到桌面，方便快速查看今日课程')
        .fontFamily(FONT_REGULAR)
        .fontSize(14)
        .lineHeight(20.3)
        .fontColor(C_BODY)
        .width('100%')
        .textAlign(TextAlign.Start)

      this.dividerLine()

      // ---- 选择小部件类型 ----
      this.sectionTitle('选择小部件类型')

      Row().height(7.3)

      Row() {
        Stack() {
          Image($rawfile('ic_widgets.svg'))
            .width(28)
            .height(28)
            .fillColor(C_ACCENT)
        }
        .width(56)
        .height(56)
        .borderRadius(14)
        .backgroundColor(C_ICON_BOX)

        Row().width(16)

        Column() {
          Text('今日课程小部件')
            .fontFamily(FONT_MEDIUM)
            .fontSize(16)
            .lineHeight(24.4)
            .fontColor(C_INK_PURE)
            .width('100%')
            .textAlign(TextAlign.Start)

          Row().height(4)

          // 原版此处按 230.2dp 宽排两行（末字「点」换行），鸿蒙字体略窄需限宽 226 才同断行
          Text('显示今天的所有课程，包括上课时间和地点')
            .fontFamily(FONT_REGULAR)
            .fontSize(12)
            .lineHeight(16.25)
            .fontColor(C_BODY)
            .width(226)
            .textAlign(TextAlign.Start)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .height(92.6)
      .padding({ left: 15, right: 15 })
      .alignItems(VerticalAlign.Center)
      .borderRadius(16)
      .backgroundColor(C_CARD_BG)
      .border({ width: 1, color: C_CARD_EDGE })
      .onClick(() => {
        promptAction.showToast({
          message: '请在桌面长按空白处，选择"小组件"，找到"江理课程表"添加到桌面',
          duration: 3000
        });
      })

      Row().height(15)

      this.dividerLine()

      // ---- 使用说明 ----
      this.sectionTitle('使用说明')

      Column() {
        ForEach(this.steps, (step: WidgetStep) => {
          this.stepRow(step)
        }, (step: WidgetStep) => step.key)
      }
      .width('100%')
      .height(160)
      .padding(15)
      .alignItems(HorizontalAlign.Start)
      .borderRadius(16)
      .backgroundColor(C_CARD_BG)
      .border({ width: 1, color: C_CARD_EDGE })

      Blank()
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, top: 16, bottom: 16 })
    .alignItems(HorizontalAlign.Start)
    .backgroundColor(C_PAPER)
  }
}
