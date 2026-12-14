import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { C_INK, C_MUTED, C_ACCENT, C_BLUE, C_PAPER, C_LINE_STRONG, FONT_REGULAR } from '../ui/Theme';

/**
 * 设置中心 —— 逐像素对齐原版 SettingsHubScreen.kt（900×1600 @394dpi 实机截图）
 *
 * 结构（dp 均取自原版实机测量）：
 *  · 无标题栏、无返回钮（原版靠系统返回），首个分组标签紧贴安全区顶部
 *  · 滚动列 spacedBy 12，水平内边距 16，底部 spacer 24
 *  · 分组标签：12sp / 行高 24 / letterSpacing 0.3 / #7E766F
 *  · 卡片：圆角 20，底色 #F9F5F0，1dp 描边 #FCFAF8，内边距 16（+1 描边 = 17）
 *  · 行：上下内边距 14，图标 24、间隔 16、标题 15sp/23.3、副标题 11sp/23.3（上间距 2.9）、右箭头 18dp
 *  · 行高 77.5，单行卡 109.5，双行卡（含 1dp 分隔线）188
 */
const C_CARD_BG: string = '#FFF9F5F0';
const C_CARD_EDGE: string = '#FFFCFAF8';
const C_DIVIDER: string = '#FFE1DCD7';

@Entry
@Component
struct SettingsPage {
  @Builder
  sectionLabel(title: string) {
    Text(title)
      .fontFamily(FONT_REGULAR)
      .fontSize(12)
      .lineHeight(24.3)
      .letterSpacing(0.3)
      .fontColor(C_MUTED)
      .width('100%')
      .textAlign(TextAlign.Start)
      .offset({ y: -2.3 })
  }

  @Builder
  settingRow(icon: Resource, title: string, desc: string, tint: string, action: () => void) {
    Row() {
      Image(icon)
        .width(24)
        .height(24)
        .fillColor(tint)

      Row().width(16)

      Column() {
        Text(title)
          .fontFamily(FONT_REGULAR)
          .fontSize(15)
          .lineHeight(23.4)
          .fontColor(C_INK)
          .width('100%')
          .textAlign(TextAlign.Start)
          .offset({ y: -1.0 })
        Text(desc)
          .fontFamily(FONT_REGULAR)
          .fontSize(11)
          .lineHeight(23.4)
          .fontColor(C_MUTED)
          .width('100%')
          .textAlign(TextAlign.Start)
          .margin({ top: 2.9 })
          .offset({ y: -2.1 })
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Image($rawfile('ic_chevron_right.svg'))
        .width(18)
        .height(18)
        .fillColor(C_LINE_STRONG)
    }
    .width('100%')
    .height(77.7)
    .padding({ top: 14, bottom: 14 })
    .alignItems(VerticalAlign.Center)
    .onClick(action)
  }

  @Builder
  divider() {
    Row()
      .width('100%')
      .height(1)
      .backgroundColor(C_DIVIDER)
  }

  build() {
    Column() {
      Scroll() {
        Column({ space: 12.5 }) {
          this.sectionLabel('外观')
          Column() {
            this.settingRow($rawfile('ic_palette.svg'), '界面设置', '主题色、底色与自定义调色', C_ACCENT, () => {
              router.pushUrl({ url: 'pages/AppearancePage' });
            })
          }
          .width('100%')
          .padding(15)
          .borderRadius(20)
          .backgroundColor(C_CARD_BG)
          .border({ width: 1, color: C_CARD_EDGE })

          this.sectionLabel('课表')
          Column() {
            this.settingRow($rawfile('ic_calendar_view_week.svg'), '课表设置', '开学日期、上课时间与节次', C_ACCENT, () => {
              router.pushUrl({ url: 'pages/ScheduleSettingsPage' });
            })
            this.divider()
            this.settingRow($rawfile('ic_widgets.svg'), '桌面小部件', '课程表、今日课程小部件', C_ACCENT, () => {
              router.pushUrl({ url: 'pages/WidgetsPage' });
            })
          }
          .width('100%')
          .padding(15)
          .borderRadius(20)
          .backgroundColor(C_CARD_BG)
          .border({ width: 1, color: C_CARD_EDGE })

          this.sectionLabel('提醒')
          Column() {
            this.settingRow($rawfile('ic_notifications.svg'), '通知设置', '上课提醒、实时通知与每日摘要', C_ACCENT, () => {
              router.pushUrl({ url: 'pages/NotificationSettingsPage' });
            })
          }
          .width('100%')
          .padding(15)
          .borderRadius(20)
          .backgroundColor(C_CARD_BG)
          .border({ width: 1, color: C_CARD_EDGE })

          this.sectionLabel('AI')
          Column() {
            this.settingRow($rawfile('ic_auto_awesome.svg'), 'AI 助手设置', '配置大模型 API 与助手行为', C_BLUE, () => {
              promptAction.showToast({ message: 'AI 助手设置页复刻中' });
            })
          }
          .width('100%')
          .padding(15)
          .borderRadius(20)
          .backgroundColor(C_CARD_BG)
          .border({ width: 1, color: C_CARD_EDGE })

          this.sectionLabel('关于')
          Column() {
            this.settingRow($rawfile('ic_info.svg'), '更新公告', '查看历史版本更新内容', C_ACCENT, () => {
              promptAction.showToast({ message: '更新公告页复刻中' });
            })
          }
          .width('100%')
          .padding(15)
          .borderRadius(20)
          .backgroundColor(C_CARD_BG)
          .border({ width: 1, color: C_CARD_EDGE })

          Row().height(24)
        }
        .width('100%')
        .padding({ left: 16, right: 16 })
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .layoutWeight(1)
      .scrollable(ScrollDirection.Vertical)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(C_PAPER)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
  }
}
