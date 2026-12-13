import router from '@ohos.router';
import webview from '@ohos.web.webview';
import promptAction from '@ohos.promptAction';
import { CxAuth } from '../chaoxing/CxAuth';
import { C_BG, C_INK, C_INK_SOFT, C_MUTED, C_ACCENT, C_LINE, FONT_REGULAR, FONT_MEDIUM } from '../ui/Theme';

/**
 * 学习通登录页 —— 对齐原版 ui/screens/ChaoxingLoginScreen.kt
 *
 * 用 Web 组件加载官方登录页，账号密码、滑块、学校统一身份认证（CAS）
 * 全部由官方页面自己处理，本应用只在检测到 cookie 里出现 _uid 时取走登录态。
 * 不接触、不存储用户密码。
 */
const LOGIN_URL: string = 'https://passport2.chaoxing.com/login?refer=https%3A%2F%2Fi.chaoxing.com';

@Entry
@Component
struct ChaoxingLogin {
  private controller: webview.WebviewController = new webview.WebviewController();
  @State progress: number = 0;
  @State finished: boolean = false;
  @State tip: string = '正在加载学习通登录页…';
  private checkTimer: number = -1;

  aboutToAppear(): void {
    CxAuth.init(getContext(this));
  }

  aboutToDisappear(): void {
    if (this.checkTimer >= 0) {
      clearTimeout(this.checkTimer);
    }
  }

  /** cookie 由 cookie store 异步写入，检查要留余量（原版 1500ms / 800ms） */
  private scheduleCheck(delay: number): void {
    if (this.finished) {
      return;
    }
    if (this.checkTimer >= 0) {
      clearTimeout(this.checkTimer);
    }
    this.checkTimer = setTimeout(async () => {
      if (this.finished) {
        return;
      }
      const ok: boolean = await CxAuth.save();
      if (ok) {
        this.finished = true;
        this.tip = '登录成功';
        promptAction.showToast({ message: '已获取学习通登录态' });
        // 返回来源页而不是 replaceUrl：避免返回栈里叠两个 ChaoxingHome，
        // 且来源页的 onPageShow 会自动重新拉数据
        router.back();
      }
    }, delay);
  }

  build() {
    Column() {
      // 顶部栏
      Row() {
        Text('‹')
          .fontFamily(FONT_REGULAR)
          .fontSize(28)
          .fontColor(C_INK)
          .width(40)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            router.back();
          })
        Column() {
          Text('学习通登录')
            .fontFamily(FONT_MEDIUM)
            .fontSize(16)
            .fontColor(C_INK)
          Text(this.tip)
            .fontFamily(FONT_REGULAR)
            .fontSize(10)
            .fontColor(C_MUTED)
            .margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text('刷新')
          .fontFamily(FONT_REGULAR)
          .fontSize(13)
          .fontColor(C_INK_SOFT)
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .onClick(() => {
            try {
              this.controller.refresh();
            } catch (e) {
              // 忽略
            }
          })
      }
      .width('100%')
      .height(52)
      .padding({ left: 4, right: 8 })
      .backgroundColor(C_BG)
      .border({ width: { bottom: 1 }, color: C_LINE })

      // 进度条
      if (this.progress < 100 && !this.finished) {
        Row() {
          Row()
            .width(this.progress + '%')
            .height(2)
            .backgroundColor(C_ACCENT)
        }
        .width('100%')
        .height(2)
        .backgroundColor('#00000000')
      }

      Web({ src: LOGIN_URL, controller: this.controller })
        .width('100%')
        .layoutWeight(1)
        .javaScriptAccess(true)
        .domStorageAccess(true)
        .fileAccess(false)
        .mixedMode(MixedMode.Compatible)
        .onProgressChange((e) => {
          this.progress = e.newProgress;
          if (e.newProgress >= 100) {
            this.tip = '登录后会自动返回';
          }
        })
        .onPageBegin(() => {
          this.scheduleCheck(1500);
        })
        .onPageEnd(() => {
          this.scheduleCheck(800);
        })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(C_BG)
  }
}
