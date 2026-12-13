import http from '@ohos.net.http';
import webview from '@ohos.web.webview';
import { BusinessError } from '@ohos.base';

/**
 * 学习通 HTTP 层 —— 对齐原版 OkHttp 客户端 + CookieJar
 *
 * 原版靠 OkHttp 的 CookieJar 自动从 WebView 的 CookieManager 读写 cookie；
 * 鸿蒙没有这个机制，所以每次请求手动做三件事：
 *  1. fetchCookieSync(url) 取 cookie 塞进 Cookie 头（= loadForRequest）
 *  2. 把响应里的 set-cookie 写回 CookieManager（= saveFromResponse）
 *  3. 统一 UA / Referer（学习通靠 Referer 判来源，缺了会 403）
 */

export const CX_UA: string =
  'Mozilla/5.0 (Linux; Android 14; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) ' +
  'Chrome/120.0.0.0 Mobile Safari/537.36';

/** 个人空间页必须要桌面 UA，移动 UA 会返回没有 li.user 的精简版 */
export const CX_UA_DESKTOP: string =
  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) ' +
  'Chrome/120.0.0.0 Safari/537.36';

export interface CxResp {
  ok: boolean;
  code: number;
  body: string;
}

/** 取 url 的 scheme://host，用于把 set-cookie 写回对应域 */
function originOf(url: string): string {
  const idx: number = url.indexOf('://');
  if (idx < 0) {
    return url;
  }
  const rest: string = url.substring(idx + 3);
  const slash: number = rest.indexOf('/');
  return idx >= 0 ? url.substring(0, idx + 3) + (slash < 0 ? rest : rest.substring(0, slash)) : url;
}

/** 把响应的 set-cookie 写回系统 cookie store，否则 {courseId}enc 这类服务端下发的 cookie 会丢 */
function saveSetCookie(url: string, header: Object): void {
  if (!header) {
    return;
  }
  const h: Record<string, Object> = header as Record<string, Object>;
  let raw: Object | undefined = h['set-cookie'];
  if (raw === undefined) {
    raw = h['Set-Cookie'];
  }
  if (raw === undefined) {
    return;
  }
  const origin: string = originOf(url);
  const write = (v: string): void => {
    if (v.length === 0) {
      return;
    }
    // 只留 name=value，属性交给系统解析会因平台差异出错，直接整条写入更稳
    try {
      webview.WebCookieManager.configCookieSync(origin, v);
    } catch (e) {
      // 忽略单条失败
    }
  };
  if (typeof raw === 'string') {
    write(raw);
  } else if (Array.isArray(raw)) {
    const arr: string[] = raw as string[];
    for (const one of arr) {
      write(one);
    }
  }
}

export interface CxGetOptions {
  referer?: string;
  /** 以学习通 App 身份请求移动端接口：加 X-Requested-With: com.chaoxing.mobile */
  appHeader?: boolean;
  /** 额外 cookie，原版用于合并 App 专属 token（当前调用方传空） */
  extraCookies?: string;
  userAgent?: string;
}

/**
 * 请求包装。
 * 注意：http 的 request() 有重载，直接 await 时类型会退化，
 * 所以用回调版 + Promise 显式包一层，类型才稳定。
 */
function doGet(url: string, options: http.HttpRequestOptions): Promise<http.HttpResponse> {
  return new Promise<http.HttpResponse>((resolve, reject) => {
    const req = http.createHttp();
    req.request(url, options, (err: BusinessError, data: http.HttpResponse) => {
      if (err) {
        reject(err);
      } else {
        resolve(data);
      }
      req.destroy();
    });
  });
}

/** GET 一个学习通页面/接口，自动带 cookie */
export async function cxGet(url: string, opts: CxGetOptions): Promise<CxResp> {
  let cookie: string = '';
  try {
    cookie = webview.WebCookieManager.fetchCookieSync(url);
  } catch (e) {
    cookie = '';
  }
  const extra: string = opts.extraCookies ? opts.extraCookies : '';
  const mergedCookie: string = extra.length > 0
    ? (cookie.length > 0 ? cookie + '; ' + extra : extra)
    : cookie;

  const headers: Record<string, string> = {
    'User-Agent': opts.userAgent ? opts.userAgent : CX_UA,
    'Accept': '*/*',
    'Accept-Language': 'zh-CN,zh;q=0.9'
  };
  if (opts.referer) {
    headers['Referer'] = opts.referer;
  }
  if (mergedCookie.length > 0) {
    headers['Cookie'] = mergedCookie;
  }
  if (opts.appHeader) {
    headers['X-Requested-With'] = 'com.chaoxing.mobile';
  }

  try {
    const options: http.HttpRequestOptions = {
      method: http.RequestMethod.GET,
      header: headers,
      connectTimeout: 12000,
      readTimeout: 20000,
      expectDataType: http.HttpDataType.STRING,
      usingCache: false
    };
    const resp: http.HttpResponse = await doGet(url, options);
    saveSetCookie(url, resp.header);
    const code: number = resp.responseCode;
    const body: string = typeof resp.result === 'string' ? resp.result as string : '';
    return { ok: code >= 200 && code < 400, code: code, body: body } as CxResp;
  } catch (e) {
    return { ok: false, code: 0, body: '' } as CxResp;
  }
}

/** 读某域下的 cookie 串（等价 CookieManager.getCookie） */
export function cxCookieOf(url: string): string {
  try {
    return webview.WebCookieManager.fetchCookieSync(url);
  } catch (e) {
    return '';
  }
}
