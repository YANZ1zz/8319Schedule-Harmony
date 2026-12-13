import dataPreferences from '@ohos.data.preferences';
import webview from '@ohos.web.webview';
import hilog from '@ohos.hilog';

const DOMAIN: number = 0x8319;
const TAG: string = 'CxAuth';

/**
 * 学习通登录态管理 —— 对齐原版 data/ChaoxingAuth.kt
 *
 * 学习通没有 OAuth / JWT，本质是一串 cookie（_uid、_d、fid、uf 等）。
 * 职责与原版一致：
 *  1. 从 Web 组件的 CookieManager 汇总 cookie 并落盘
 *  2. 冷启动时把 cookie 写回 CookieManager，供 Web 与 HTTP 共用
 *  3. 依据 _uid 判断登录态
 *
 * 与原版的差异：原版用 EncryptedSharedPreferences（保持 AES256-GCM），
 * 鸿蒙这里先用 preferences（应用沙箱，其它应用不可读）。
 * 后续可平滑换到 @ohos.security.asset（Asset Store Kit，系统级凭据加密存储）。
 */

/** cookie 分布在多个子域，取并集才不会丢 */
const HOSTS: string[] = [
  'https://passport2.chaoxing.com',
  'https://i.chaoxing.com',
  'https://mooc1.chaoxing.com',
  'https://mooc1-api.chaoxing.com',
  'https://mooc2-ans.chaoxing.com',
  'https://mobilelearn.chaoxing.com'
];

const STORE_NAME: string = 'chaoxing_auth';
const KEY_COOKIE: string = 'cookie';
const KEY_UID: string = 'uid';
const KEY_LOGIN_AT: string = 'login_at';
const KEY_REAL_NAME: string = 'real_name';
const KEY_COURSE_COUNT: string = 'course_count';

export class CxAuth {
  private static prefs: dataPreferences.Preferences | null = null;
  private static uidCache: string = '';
  private static cookieCache: string = '';
  private static nameCache: string = '';
  private static loginAtCache: number = 0;
  private static courseCountCache: number = -1;

  static async init(context: Context): Promise<void> {
    if (CxAuth.prefs) {
      return;
    }
    CxAuth.prefs = await dataPreferences.getPreferences(context, STORE_NAME);
    CxAuth.cookieCache = await CxAuth.prefs.get(KEY_COOKIE, '') as string;
    CxAuth.uidCache = await CxAuth.prefs.get(KEY_UID, '') as string;
    CxAuth.nameCache = await CxAuth.prefs.get(KEY_REAL_NAME, '') as string;
    CxAuth.loginAtCache = await CxAuth.prefs.get(KEY_LOGIN_AT, 0) as number;
    CxAuth.courseCountCache = await CxAuth.prefs.get(KEY_COURSE_COUNT, -1) as number;
  }

  /** 汇总所有 chaoxing 域下的 cookie，按名字去重后拼成 "k=v; k2=v2" */
  static dumpCookies(): string {
    const order: string[] = [];
    const map: Map<string, string> = new Map<string, string>();
    for (const host of HOSTS) {
      let raw: string = '';
      try {
        raw = webview.WebCookieManager.fetchCookieSync(host);
      } catch (e) {
        raw = '';
      }
      if (!raw) {
        continue;
      }
      const parts: string[] = raw.split(';');
      for (const part of parts) {
        const t: string = part.trim();
        if (t.length === 0) {
          continue;
        }
        const idx: number = t.indexOf('=');
        if (idx <= 0) {
          continue;
        }
        const k: string = t.substring(0, idx);
        const v: string = t.substring(idx + 1);
        if (!map.has(k)) {
          order.push(k);
        }
        map.set(k, v);
      }
    }
    const out: string[] = [];
    for (const k of order) {
      out.push(k + '=' + map.get(k));
    }
    const joined: string = out.join('; ');
    // 只打键名与长度，不落 cookie 值，避免日志泄露登录态
    hilog.info(DOMAIN, TAG, 'dumpCookies: %{public}d keys, len=%{public}d',
      order.length, joined.length);
    return joined;
  }

  /** 从 cookie 串里取 _uid，拿到即视为已登录 */
  static extractUid(cookie: string): string {
    const parts: string[] = cookie.split(';');
    for (const part of parts) {
      const t: string = part.trim();
      if (t.startsWith('_uid=')) {
        const v: string = t.substring(5).trim();
        if (v.length > 0 && v !== '0' && v !== '-1') {
          return v;
        }
      }
    }
    return '';
  }

  /** 登录成功后调用：汇总 + 判定 + 落盘 */
  static async save(): Promise<boolean> {
    const cookie: string = CxAuth.dumpCookies();
    const uid: string = CxAuth.extractUid(cookie);
    hilog.info(DOMAIN, TAG, 'save: uid=%{public}s', uid.length > 0 ? 'found' : 'none');
    if (uid.length === 0 || !CxAuth.prefs) {
      return false;
    }
    CxAuth.cookieCache = cookie;
    CxAuth.uidCache = uid;
    await CxAuth.prefs.put(KEY_COOKIE, cookie);
    await CxAuth.prefs.put(KEY_UID, uid);
    await CxAuth.prefs.put(KEY_LOGIN_AT, Date.now());
    await CxAuth.prefs.flush();
    return true;
  }

  static isLoggedIn(): boolean {
    return CxAuth.uidCache.length > 0;
  }

  static uid(): string {
    return CxAuth.uidCache;
  }

  static cookie(): string {
    return CxAuth.cookieCache;
  }

  static realName(): string {
    return CxAuth.nameCache;
  }

  static async saveRealName(name: string): Promise<void> {
    if (name.length === 0 || !CxAuth.prefs) {
      return;
    }
    CxAuth.nameCache = name;
    await CxAuth.prefs.put(KEY_REAL_NAME, name);
    await CxAuth.prefs.flush();
  }

  /** 头像地址：按 uid 拼，规则来自个人空间页的 img.icon-head */
  static avatarUrl(): string {
    const uid: string = CxAuth.uidCache;
    return uid.length > 0 ? 'https://photo.chaoxing.com/p/' + uid + '_80' : '';
  }

  static loginAt(): number {
    return CxAuth.loginAtCache;
  }

  /** 上次同步到的课程数（-1 表示还没同步过） */
  static courseCount(): number {
    return CxAuth.courseCountCache;
  }

  static async setCourseCount(n: number): Promise<void> {
    CxAuth.courseCountCache = n;
    if (!CxAuth.prefs) {
      return;
    }
    await CxAuth.prefs.put(KEY_COURSE_COUNT, n);
    await CxAuth.prefs.flush();
  }

  /**
   * 冷启动把已存 cookie 写回 CookieManager。
   * 必须在打开任何 Web 页之前做，否则 Web 会走未登录流程。
   */
  static restoreToCookieManager(): boolean {
    const cookie: string = CxAuth.cookieCache;
    if (cookie.length === 0) {
      return false;
    }
    const parts: string[] = cookie.split(';');
    for (const part of parts) {
      const t: string = part.trim();
      if (t.length === 0) {
        continue;
      }
      for (const host of HOSTS) {
        try {
          webview.WebCookieManager.configCookieSync(host, t);
        } catch (e) {
          // 单个域写入失败不影响其它域
        }
      }
    }
    return true;
  }

  /** 退出登录：换账号必须清掉会话缓存，否则会读到上一个人的数据 */
  static async logout(): Promise<void> {
    for (const host of HOSTS) {
      try {
        webview.WebCookieManager.configCookieSync(host, '');
      } catch (e) {
        // 忽略
      }
    }
    CxAuth.uidCache = '';
    CxAuth.cookieCache = '';
    CxAuth.nameCache = '';
    if (CxAuth.prefs) {
      await CxAuth.prefs.clear();
      await CxAuth.prefs.flush();
    }
  }
}
