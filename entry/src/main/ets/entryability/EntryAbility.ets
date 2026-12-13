import UIAbility from '@ohos.app.ability.UIAbility';
import type AbilityConstant from '@ohos.app.ability.AbilityConstant';
import type Want from '@ohos.app.ability.Want';
import type window from '@ohos.window';
import hilog from '@ohos.hilog';
import { font } from '@kit.ArkUI';
import webview from '@ohos.web.webview';
import { courseStore } from '../model/Store';

const DOMAIN: number = 0x8319;
const TAG: string = 'EntryAbility';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, 'onCreate');
    // 注册原版 APK 内置字体 MiSans（Compose 端默认字体），做到字形完全一致
    try {
      font.registerFont({
        familyName: 'MiSans',
        familySrc: '/rawfile/MiSans-Regular.ttf'
      });
      font.registerFont({
        familyName: 'MiSansDemibold',
        familySrc: '/rawfile/MiSans-Demibold.ttf'
      });
      hilog.info(DOMAIN, TAG, 'MiSans fonts registered');
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'registerFont failed: %{public}s', JSON.stringify(e));
    }
    courseStore.init(this.context).catch((e: Error) => {
      hilog.error(DOMAIN, TAG, 'store init failed: %{public}s', e.message);
    });
    // ArkWeb 引擎提前初始化：学习通登录页依赖 Web 组件，不预初始化时首个 Web 页可能白屏
    try {
      webview.WebviewController.initializeWebEngine();
      hilog.info(DOMAIN, TAG, 'web engine initialized');
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'initializeWebEngine failed: %{public}s', JSON.stringify(e));
    }
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err: BusinessError) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'loadContent failed: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, 'loadContent ok');
    });
    // 系统栏底色刷成纸色，与页面背景连成一片（原版 enableEdgeToEdge，系统栏区域也为纸色）
    try {
      const win: window.Window = windowStage.getMainWindowSync();
      win.setWindowSystemBarProperties({
        statusBarColor: '#FFF8F4EF',
        navigationBarColor: '#FFF8F4EF',
        statusBarContentColor: '#FF281E17',
        navigationBarContentColor: '#FF281E17'
      }).catch((e: BusinessError) => {
        hilog.warn(DOMAIN, TAG, 'setWindowSystemBarProperties failed: %{public}s', JSON.stringify(e));
      });
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'system bar setup failed');
    }
  }

  onForeground(): void { hilog.info(DOMAIN, TAG, 'onForeground'); }
  onBackground(): void { hilog.info(DOMAIN, TAG, 'onBackground'); }
  onDestroy(): void { hilog.info(DOMAIN, TAG, 'onDestroy'); }
}
