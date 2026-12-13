import UIAbility from '@ohos.app.ability.UIAbility';
import type AbilityConstant from '@ohos.app.ability.AbilityConstant';
import type Want from '@ohos.app.ability.Want';
import type window from '@ohos.window';
import hilog from '@ohos.hilog';
import { font } from '@kit.ArkUI';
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
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err: BusinessError) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'loadContent failed: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, 'loadContent ok');
    });
  }

  onForeground(): void { hilog.info(DOMAIN, TAG, 'onForeground'); }
  onBackground(): void { hilog.info(DOMAIN, TAG, 'onBackground'); }
  onDestroy(): void { hilog.info(DOMAIN, TAG, 'onDestroy'); }
}
