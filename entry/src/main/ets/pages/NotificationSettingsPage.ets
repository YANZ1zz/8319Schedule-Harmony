import promptAction from '@ohos.promptAction';
import { C_ACCENT, C_BLUE, C_PAPER, C_MUTED, C_LINE, FONT_REGULAR, FONT_MEDIUM } from '../ui/Theme';

/**
 * 通知设置 —— 逐像素对齐原版 NotificationSettingsScreen.kt（900×1600 @2.4625px/dp）
 *
 * 原版实机测量（dp，状态栏 24，视口宽 365.5）：
 *  · 卡片 x 15.8..349.6（宽 333.8）、圆角 16、底 #F9F5F0、1dp 描边 #FCFAF8、间距 12.2
 *  · 电池卡高 68.2：icon 24 + spacer 12 + 标题 14sp/20.3 + 副标题 12sp/16.2，右侧「关闭」
 *  · 自启动卡高 84.5：副标题 2 行；「去设置」「我已开启」
 *  · 分节标题 14sp/20.3 #7E766F，距上卡 16.3、距下卡 12.2
 *  · 开关卡高 56.9：图标底 48.3 圆角 12（卡左+11.8，卡顶+4.4），图标 22；
 *    文字 x84.1、标题 16sp/24.4、副标题 12sp/16.2；轨道 48.7×27.6 圆角 13.8、thumb 20.3
 *  · 实时通知卡高 89.3（副标题 3 行）；温馨提示卡内 padding 16、正文 12sp/19.5
 *  · 弹窗 310.3 宽圆角 24、居中于状态栏下→屏底；选项行 44.3、按钮 48.3 胶囊
 */
const C_CARD_BG: string = '#FFF9F5F0';
const C_CARD_EDGE: string = '#FFFCFAF8';
const C_ERROR: string = '#FFB3261E';
const C_BODY: string = '#FF594D46';
const C_INK_PURE: string = '#FF000000';
const C_ICON_RED_BG: string = '#FFF7E0D9';
const C_ICON_PURPLE_BG: string = '#FFEAE1E0';
const C_ICON_PURPLE: string = '#FF9C6B7E';
const C_ICON_BLUE_BG: string = '#FFE0E4E9';
const C_TIP_BG: string = '#FFF9F6F2';

const REMIND_LABELS: string[] = ['提前 5 分钟', '提前 10 分钟', '提前 15 分钟', '提前 20 分钟', '提前 30 分钟', '提前 45 分钟', '提前 1 小时'];
const ICS_LABELS: string[] = ['无提醒', '提前 5 分钟', '提前 10 分钟', '提前 15 分钟', '提前 30 分钟', '提前 1 小时'];

@Entry
@Component
struct NotificationSettingsPage {
  @State courseOn: boolean = false;
  @State dailyOn: boolean = false;
  @State liveOn: boolean = true;
  @State autostartDone: boolean = false;
  @State remindIdx: number = 2;
  @State icsIdx: number = -1;
  @State hour: string = '07';
  @State minute: string = '00';
  @State showRemindDlg: boolean = false;
  @State showTimeDlg: boolean = false;
  @State showIcsDlg: boolean = false;

  @Builder
  sectionLabel(text: string) {
    Text(text)
      .fontFamily(FONT_MEDIUM)
      .fontSize(14)
      .lineHeight(20.3)
      .fontColor(C_MUTED)
      .width('100%')
      .textAlign(TextAlign.Start)
      .offset({ y: -1.5 })
      .margin({ top: 4 })
  }

  @Builder
  switchTrack(on: boolean) {
    Stack({ alignContent: on ? Alignment.End : Alignment.Start }) {
      Row()
        .width(48.7)
        .height(27.6)
        .borderRadius(13.8)
        .backgroundColor(on ? C_ACCENT : C_BLUE)
      Row()
        .width(20.3)
        .height(20.3)
        .borderRadius(10.15)
        .backgroundColor('#FFFFFFFF')
        .margin({ right: on ? 3.7 : 0, left: on ? 0 : 3.7 })
        .shadow({ radius: 3, color: '#33000000', offsetX: 0, offsetY: 1 })
    }
    .width(48.7)
    .height(27.6)
  }

  @Builder
  toggleCard(icon: Resource, boxBg: string, iconColor: string, title: string, desc: string,
             on: boolean, onToggle: () => void) {
    Row() {
      Stack() {
        Image(icon).width(22).height(22).fillColor(iconColor)
      }
      .width(48.3).height(48.3).borderRadius(12).backgroundColor(boxBg)

      Row().width(8.2)

      Column() {
        Text(title)
          .fontFamily(FONT_MEDIUM).fontSize(16).lineHeight(24.4)
          .fontColor(C_INK_PURE).width('100%').textAlign(TextAlign.Start)
        Text(desc)
          .fontFamily(FONT_REGULAR).fontSize(12).lineHeight(16.2)
          .fontColor(C_BODY).width('100%').textAlign(TextAlign.Start)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      this.switchTrack(on)
    }
    .width('100%')
    .height(56.9)
    .padding({ left: 11.1, right: 15.1 })
    .alignItems(VerticalAlign.Center)
    .onClick(onToggle)
  }

  @Builder
  remindDlg() {
    Column() {
      Text('提前提醒时间')
        .fontFamily(FONT_MEDIUM).fontSize(22).lineHeight(29.6)
        .fontColor(C_INK_PURE).width('100%').textAlign(TextAlign.Start)
        .margin({ bottom: 6.2 })

      ForEach(REMIND_LABELS, (label: string, idx: number) => {
        Row() {
          Text(label)
            .fontFamily(FONT_REGULAR).fontSize(14.5).lineHeight(20)
            .fontColor(C_INK_PURE).layoutWeight(1).textAlign(TextAlign.Start)
          if (idx === this.remindIdx) {
            Image($rawfile('ic_check.svg')).width(18).height(18).fillColor(C_ACCENT)
          }
        }
        .width('100%').height(44.3).padding({ left: 2, right: 2 })
        .alignItems(VerticalAlign.Center)
        .borderRadius(8)
        .onClick(() => {
          this.remindIdx = idx;
          this.showRemindDlg = false;
        })
      }, (label: string) => label)

      Row().height(20.7)

      Text('关闭')
        .fontFamily(FONT_MEDIUM).fontSize(16)
        .fontColor('#FFFFFFFF').width('100%').height(48.3)
        .textAlign(TextAlign.Center).borderRadius(24.15)
        .backgroundColor(C_ACCENT)
        .onClick(() => { this.showRemindDlg = false; })
    }
    .width(310.3)
    .padding({ left: 19.9, right: 19.9, top: 19.9, bottom: 18.7 })
    .borderRadius(24)
    .backgroundColor('#2EFFFFFF')
    .backdropBlur(24)
    .border({ width: 1, color: '#2EFFFFFF' })
    .offset({ y: -56.5 })
  }

  @Builder
  icsDlg() {
    Column() {
      Text('日历提醒时间')
        .fontFamily(FONT_MEDIUM).fontSize(22).lineHeight(29.6)
        .fontColor(C_INK_PURE).width('100%').textAlign(TextAlign.Start)
        .margin({ bottom: 6.2 })

      ForEach(ICS_LABELS, (label: string, idx: number) => {
        Row() {
          Text(label)
            .fontFamily(FONT_REGULAR).fontSize(14.5).lineHeight(20)
            .fontColor(C_INK_PURE).layoutWeight(1).textAlign(TextAlign.Start)
        }
        .width('100%').height(44.3).padding({ left: 2, right: 2 })
        .alignItems(VerticalAlign.Center).borderRadius(8)
        .onClick(() => {
          this.icsIdx = idx;
          this.showIcsDlg = false;
          promptAction.showToast({ message: '已选择「' + label + '」，正在生成日历文件' });
        })
      }, (label: string) => label)

      Row().height(20.7)

      Text('取消')
        .fontFamily(FONT_MEDIUM).fontSize(16)
        .fontColor('#FFFFFFFF').width('100%').height(48.3)
        .textAlign(TextAlign.Center).borderRadius(24.15)
        .backgroundColor(C_ACCENT)
        .onClick(() => { this.showIcsDlg = false; })
    }
    .width(310.3)
    .padding({ left: 19.9, right: 19.9, top: 19.9, bottom: 18.7 })
    .borderRadius(24)
    .backgroundColor('#2EFFFFFF')
    .backdropBlur(24)
    .border({ width: 1, color: '#2EFFFFFF' })
    .offset({ y: -56.5 })
  }

  @Builder
  timeDlg() {
    Column() {
      Text('选择推送时间')
        .fontFamily(FONT_MEDIUM).fontSize(22).lineHeight(29.6)
        .fontColor(C_INK_PURE).width('100%').textAlign(TextAlign.Start)
        .margin({ bottom: 6.2 })

      Row() {
        Stack({ alignContent: Alignment.TopStart }) {
          TextInput({ text: this.hour })
            .fontFamily(FONT_REGULAR).fontSize(16).fontColor(C_INK_PURE)
            .type(InputType.Number).width(80).height(51.6)
            .padding({ left: 12, right: 12, top: 14 })
            .borderRadius(14).backgroundColor('#FFF0F0F0')
            .onChange((v: string) => { this.hour = v; })
          Text('时').fontFamily(FONT_REGULAR).fontSize(10)
            .fontColor(C_MUTED).margin({ left: 12, top: 6 })
        }
        .width(80).height(51.6)

        Text(':').fontFamily(FONT_REGULAR).fontSize(16)
          .fontColor(C_INK_PURE).width(20.3).textAlign(TextAlign.Center)

        Stack({ alignContent: Alignment.TopStart }) {
          TextInput({ text: this.minute })
            .fontFamily(FONT_REGULAR).fontSize(16).fontColor(C_INK_PURE)
            .type(InputType.Number).width(80).height(51.6)
            .padding({ left: 12, right: 12, top: 14 })
            .borderRadius(14).backgroundColor('#FFF0F0F0')
            .onChange((v: string) => { this.minute = v; })
          Text('分').fontFamily(FONT_REGULAR).fontSize(10)
            .fontColor(C_MUTED).margin({ left: 12, top: 6 })
        }
        .width(80).height(51.6)
      }
      .width('100%').justifyContent(FlexAlign.Center)

      Row() {
        Text('取消')
          .fontFamily(FONT_REGULAR).fontSize(16).fontColor(C_INK_PURE)
          .layoutWeight(1).height(48.3).textAlign(TextAlign.Center)
          .borderRadius(24.15).backgroundColor('#22000000')
          .onClick(() => { this.showTimeDlg = false; })
        Row().width(12.2)
        Text('确定')
          .fontFamily(FONT_MEDIUM).fontSize(16).fontColor('#FFFFFFFF')
          .layoutWeight(1).height(48.3).textAlign(TextAlign.Center)
          .borderRadius(24.15).backgroundColor(C_ACCENT)
          .onClick(() => { this.showTimeDlg = false; })
      }
      .width('100%').margin({ top: 22.9 })
    }
    .width(310.3)
    .padding({ left: 19.9, right: 19.9, top: 19.9, bottom: 18.7 })
    .borderRadius(24)
    .backgroundColor('#2EFFFFFF')
    .backdropBlur(24)
    .border({ width: 1, color: '#2EFFFFFF' })
    .offset({ y: -56.5 })
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Scroll() {
        Column({ space: 12.2 }) {
          // 未关闭电池优化
          Column() {
            Row() {
              Image($rawfile('ic_battery_alert.svg')).width(24).height(24).fillColor(C_ERROR)
              Row().width(12)
              Column() {
                Text('未关闭电池优化')
                  .fontFamily(FONT_MEDIUM).fontSize(14).lineHeight(20.3)
                  .fontColor(C_ERROR).width('100%').textAlign(TextAlign.Start)
                Text('省电策略可能杀后台导致通知失效')
                  .fontFamily(FONT_REGULAR).fontSize(12).lineHeight(16.2)
                  .fontColor(C_BODY).width('100%').textAlign(TextAlign.Start)
              }
              .layoutWeight(1).alignItems(HorizontalAlign.Start)
              Text('关闭')
                .fontFamily(FONT_REGULAR).fontSize(14).fontColor(C_ACCENT)
                .onClick(() => promptAction.showToast({ message: '请在系统设置中关闭电池优化' }))
            }
            .width('100%').height(68.2).padding({ left: 16, right: 8.5 })
            .alignItems(VerticalAlign.Center)
          }
          .width('100%').borderRadius(16)
          .backgroundColor(C_CARD_BG).border({ width: 1, color: C_CARD_EDGE })

          // 允许自启动
          Column() {
            Row() {
              Image($rawfile(this.autostartDone ? 'ic_check_circle.svg' : 'ic_play_circle.svg'))
                .width(24).height(24).fillColor(this.autostartDone ? C_ACCENT : C_BLUE)
              Row().width(12)
              Column() {
                Text(this.autostartDone ? '自启动 已开启' : '允许自启动')
                  .fontFamily(FONT_MEDIUM).fontSize(14).lineHeight(20.3)
                  .fontColor(this.autostartDone ? C_ACCENT : C_BLUE)
                  .width('100%').textAlign(TextAlign.Start)
                Text('被杀后台后能自动恢复通知')
                  .fontFamily(FONT_REGULAR).fontSize(11).lineHeight(16.2)
                  .fontColor(C_BODY).width('100%').textAlign(TextAlign.Start)
              }
              .width(133.6).alignItems(HorizontalAlign.Start)
              Text('去设置')
                .fontFamily(FONT_REGULAR).fontSize(14).fontColor(C_ACCENT)
                .width(49.9).textAlign(TextAlign.Center)
                .onClick(() => promptAction.showToast({ message: '请在系统设置中允许自启动' }))
              Row().width(15.8)
              Text('我已开启')
                .fontFamily(FONT_MEDIUM).fontSize(14).fontColor(C_ACCENT)
                .width(66.6).textAlign(TextAlign.Center)
                .onClick(() => {
                  this.autostartDone = true;
                  promptAction.showToast({ message: '已记录自启动状态' });
                })
            }
            .width('100%').height(84.5).padding({ left: 16, right: 15.8 })
            .alignItems(VerticalAlign.Center)
          }
          .width('100%').borderRadius(16)
          .backgroundColor(C_CARD_BG).border({ width: 1, color: C_CARD_EDGE })

          this.sectionLabel('上课提醒')

          // 上课提醒
          Column() {
            this.toggleCard($rawfile('ic_notifications_active.svg'), C_ICON_RED_BG, C_ACCENT,
              '上课提醒', '课程开始前发送通知提醒', this.courseOn,
              () => { this.courseOn = !this.courseOn; })
            if (this.courseOn) {
              Row().width('100%').height(1).backgroundColor(C_LINE)
                .margin({ left: 16, right: 16 })
              Row() {
                Text('提前提醒时间')
                  .fontFamily(FONT_REGULAR).fontSize(14).fontColor(C_INK_PURE)
                  .layoutWeight(1).textAlign(TextAlign.Start)
                Row() {
                  Text(REMIND_LABELS[this.remindIdx])
                    .fontFamily(FONT_REGULAR).fontSize(14).fontColor(C_ACCENT)
                  Image($rawfile('ic_expand_more.svg')).width(16).height(16).fillColor(C_ACCENT)
                }
                .onClick(() => { this.showRemindDlg = true; })
              }
              .width('100%').height(48.3).padding({ left: 16, right: 16 })
              .alignItems(VerticalAlign.Center)
            }
          }
          .width('100%').borderRadius(16)
          .backgroundColor(C_CARD_BG).border({ width: 1, color: C_CARD_EDGE })

          this.sectionLabel('每日课表摘要')

          // 每日课表摘要
          Column() {
            this.toggleCard($rawfile('ic_calendar.svg'), C_ICON_PURPLE_BG, C_ICON_PURPLE,
              '每日课表摘要', '每天早上推送今日课程概览', this.dailyOn,
              () => { this.dailyOn = !this.dailyOn; })
            if (this.dailyOn) {
              Row().width('100%').height(1).backgroundColor(C_LINE)
                .margin({ left: 16, right: 16 })
              Row() {
                Text('推送时间')
                  .fontFamily(FONT_REGULAR).fontSize(14).fontColor(C_INK_PURE)
                  .layoutWeight(1).textAlign(TextAlign.Start)
                Row() {
                  Image($rawfile('ic_schedule.svg')).width(18).height(18).fillColor(C_ACCENT)
                  Row().width(4)
                  Text(this.hour + ':' + this.minute)
                    .fontFamily(FONT_REGULAR).fontSize(14).fontColor(C_ACCENT)
                }
                .onClick(() => { this.showTimeDlg = true; })
              }
              .width('100%').height(48.3).padding({ left: 16, right: 16 })
              .alignItems(VerticalAlign.Center)
            }
          }
          .width('100%').borderRadius(16)
          .backgroundColor(C_CARD_BG).border({ width: 1, color: C_CARD_EDGE })

          this.sectionLabel('上课实时通知')

          // 上课实时通知（副标题 3 行）
          Column() {
            Row() {
              Stack() {
                Image($rawfile('ic_schedule.svg')).width(22).height(22).fillColor(C_ACCENT)
              }
              .width(48.3).height(48.3).borderRadius(12).backgroundColor(C_ICON_RED_BG)
              Row().width(8.2)
              Column() {
                Text('上课实时通知')
                  .fontFamily(FONT_MEDIUM).fontSize(16).lineHeight(24.4)
                  .fontColor(C_INK_PURE).width('100%').textAlign(TextAlign.Start)
                Text('上课期间在通知栏顶部、锁屏与状态栏胶囊中显示进度和倒计时（Android 16+）')
                  .fontFamily(FONT_REGULAR).fontSize(12).lineHeight(16.2)
                  .fontColor(C_BODY).width(196).textAlign(TextAlign.Start)
              }
              .layoutWeight(1).alignItems(HorizontalAlign.Start)
              this.switchTrack(this.liveOn)
            }
            .width('100%').height(89.3).padding({ left: 11.1, right: 15.1 })
            .alignItems(VerticalAlign.Center)
            .onClick(() => { this.liveOn = !this.liveOn; })
          }
          .width('100%').borderRadius(16)
          .backgroundColor(C_CARD_BG).border({ width: 1, color: C_CARD_EDGE })

          // 添加到系统日程
          Column() {
            Row() {
              Stack() {
                Image($rawfile('ic_event.svg')).width(22).height(22).fillColor(C_BLUE)
              }
              .width(48.3).height(48.3).borderRadius(12).backgroundColor(C_ICON_BLUE_BG)
              Row().width(8.2)
              Column() {
                Text('添加到系统日程')
                  .fontFamily(FONT_MEDIUM).fontSize(16).lineHeight(24.4)
                  .fontColor(C_INK_PURE).width('100%').textAlign(TextAlign.Start)
                Text('导入手机日历，可选择提醒时间')
                  .fontFamily(FONT_REGULAR).fontSize(12).lineHeight(16.2)
                  .fontColor(C_BODY).width('100%').textAlign(TextAlign.Start)
              }
              .layoutWeight(1).alignItems(HorizontalAlign.Start)
              Text('添加')
                .fontFamily(FONT_MEDIUM).fontSize(14).fontColor(C_ACCENT)
                .onClick(() => { this.showIcsDlg = true; })
            }
            .width('100%').height(56.9).padding({ left: 11.1, right: 15.1 })
            .alignItems(VerticalAlign.Center)
          }
          .width('100%').borderRadius(16)
          .backgroundColor(C_CARD_BG).border({ width: 1, color: C_CARD_EDGE })

          // 温馨提示
          Column() {
            Row() {
              Image($rawfile('ic_info.svg')).width(16).height(16).fillColor(C_MUTED)
              Row().width(4)
              Text('温馨提示')
                .fontFamily(FONT_MEDIUM).fontSize(12).lineHeight(16.2)
                .fontColor(C_MUTED)
            }
            .width('100%').alignItems(VerticalAlign.Center)

            Row().height(8)

            Text('• 开机后闹钟会自动重新注册\n• 切换课表后请重新进入本页面以更新闹钟\n• MIUI 用户还需在系统设置中允许「后台弹出界面」\n• 如果通知仍然不准时，请将应用加锁（最近任务栏下拉锁定）\n建议直接使用导入日历功能，通知功能仅具可玩性')
              .fontFamily(FONT_REGULAR).fontSize(12).lineHeight(19.5)
              .fontColor(C_BODY).width('100%').textAlign(TextAlign.Start)
          }
          .width('100%').padding(16).alignItems(HorizontalAlign.Start)
          .borderRadius(16).backgroundColor(C_TIP_BG)
          .margin({ top: 4 })

          Row().height(24)
        }
        .width('100%')
        .padding({ left: 15.8, right: 15.8, top: 8, bottom: 16 })
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%').height('100%')
      .scrollable(ScrollDirection.Vertical).scrollBar(BarState.Off)
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])

      if (this.showRemindDlg || this.showTimeDlg || this.showIcsDlg) {
        Column()
          .width('100%').height('100%')
          .backgroundColor('#99000000')
          .onClick(() => {
            this.showRemindDlg = false;
            this.showTimeDlg = false;
            this.showIcsDlg = false;
          })
        if (this.showRemindDlg) { this.remindDlg() }
        if (this.showTimeDlg) { this.timeDlg() }
        if (this.showIcsDlg) { this.icsDlg() }
      }
    }
    .width('100%').height('100%')
    .backgroundColor(C_PAPER)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
  }
}
