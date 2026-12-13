import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import pasteboard from '@ohos.pasteboard';
import { courseStore } from '../model/Store';
// 说明：复制用 pasteboard.setData 无需权限；读取改用用户在输入框长按粘贴，避免申请 READ_PASTEBOARD 敏感权限。
import { encodeShare, decodeShare } from '../model/ShareCodec';
import { C_BG, C_SURFACE, C_INK, C_INK_SOFT, C_LINE, C_ACCENT, C_ACCENT_SOFT } from '../ui/Theme';

/** 分享码页：生成 SCD v3 分享码 / 粘贴导入他人课表 */
@Entry
@Component
struct SharePage {
  @State shareCode: string = '';
  @State importText: string = '';
  @State mode: number = 0; // 0=生成 1=导入

  aboutToAppear(): void {
    this.generate();
  }

  private generate(): void {
    if (courseStore.courses.length === 0) {
      this.shareCode = '当前课表为空，请先添加课程后再分享。';
      return;
    }
    const name: string = '江理课表';
    const desc: string = '';
    this.shareCode = encodeShare(courseStore.courses, courseStore.settings.startDate, name, desc);
  }

  private async copyCode(): Promise<void> {
    if (this.shareCode.length === 0 || this.shareCode.startsWith('当前课表')) {
      promptAction.showToast({ message: '没有可复制的分享码' });
      return;
    }
    const data: pasteboard.PasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, this.shareCode);
    const board: pasteboard.SystemPasteboard = pasteboard.getSystemPasteboard();
    await board.setData(data);
    promptAction.showToast({ message: '分享码已复制，发给同学即可导入' });
  }

  private async doImport(): Promise<void> {
    if (this.importText.trim().length === 0) {
      promptAction.showToast({ message: '请先粘贴分享码' });
      return;
    }
    const result = decodeShare(this.importText);
    if (!result.ok || !result.data) {
      promptAction.showToast({ message: result.message, duration: 3000 });
      return;
    }
    promptAction.showDialog({
      title: '确认导入',
      message: `${result.data.name}\n${result.message}\n\n导入后将覆盖当前全部课程，是否继续？`,
      buttons: [
        { text: '取消', color: C_INK_SOFT },
        { text: '确认覆盖', color: C_ACCENT }
      ]
    }).then(async (res) => {
      if (res.index === 1 && result.data) {
        await courseStore.replaceAll(result.data.courses);
        promptAction.showToast({ message: `已导入 ${result.data.courses.length} 条课程` });
        router.back();
      }
    });
  }

  build() {
    Column() {
      Row() {
        Text('‹')
          .fontSize(30)
          .fontColor(C_INK)
          .width(40)
          .onClick(() => router.back())
        Text('课表分享码')
          .fontSize(20)
          .fontWeight(FontWeight.Medium)
          .fontColor(C_INK)
        Blank()
      }
      .width('100%')
      .height(56)
      .padding({ left: 12, right: 16 })
      .backgroundColor(C_SURFACE)

      Row() {
        Text('生成分享')
          .fontSize(15)
          .fontColor(this.mode === 0 ? C_SURFACE : C_INK)
          .backgroundColor(this.mode === 0 ? C_ACCENT : C_ACCENT_SOFT)
          .padding({ left: 18, right: 18, top: 9, bottom: 9 })
          .margin({ right: 12 })
          .borderRadius(18)
          .onClick(() => { this.mode = 0; })
        Text('导入分享')
          .fontSize(15)
          .fontColor(this.mode === 1 ? C_SURFACE : C_INK)
          .backgroundColor(this.mode === 1 ? C_ACCENT : C_ACCENT_SOFT)
          .padding({ left: 18, right: 18, top: 9, bottom: 9 })
          .borderRadius(18)
          .onClick(() => { this.mode = 1; })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .padding({ top: 16, bottom: 8 })

      if (this.mode === 0) {
        Column() {
          Text('把下面的分享码发给同学，对方复制到 App 内即可导入你的课表（SCD v3 格式，与安卓端通用）。')
            .fontSize(13)
            .fontColor(C_INK_SOFT)
            .lineHeight(20)
            .width('100%')
          TextArea({ text: this.shareCode, placeholder: '分享码' })
            .fontSize(12)
            .fontColor(C_INK)
            .backgroundColor(C_SURFACE)
            .width('100%')
            .height(200)
            .margin({ top: 12 })
            .borderRadius(10)
          Row() {
            Button('复制分享码')
              .fontSize(15)
              .backgroundColor(C_ACCENT)
              .onClick(() => this.copyCode())
          }
          .width('100%')
          .margin({ top: 14 })
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 18, right: 18, top: 8 })
      } else {
        Column() {
          Text('长按下方输入框粘贴同学分享的课表分享码，解析确认后导入。导入会覆盖当前全部课程。')
            .fontSize(13)
            .fontColor(C_INK_SOFT)
            .lineHeight(20)
            .width('100%')
          TextArea({ text: this.importText, placeholder: '在此粘贴 SCD 分享码…' })
            .fontSize(13)
            .fontColor(C_INK)
            .backgroundColor(C_SURFACE)
            .width('100%')
            .height(200)
            .margin({ top: 12 })
            .borderRadius(10)
            .onChange((v: string) => { this.importText = v; })
          Row() {
            Button('解析并导入')
              .fontSize(14)
              .backgroundColor(C_ACCENT)
              .width('100%')
              .onClick(() => this.doImport())
          }
          .width('100%')
          .margin({ top: 14 })
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 18, right: 18, top: 8 })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(C_BG)
  }
}
