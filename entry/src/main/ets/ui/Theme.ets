/**
 * 设计令牌 —— 精确对齐 Android 版 ui/theme/StudioPalette.kt
 * 默认底色 WARM + 默认主题色 #E54728
 */

// ---- 原版 APK 内置字体（MiSans，从 app-standard-release.apk 提取）----
// 对应 Compose 端 typography：标题 Demibold，正文 Regular
export const FONT_REGULAR: string = 'MiSans';
export const FONT_MEDIUM: string = 'MiSansDemibold';

// ---- StudioPalette.WARM 中性色（对应 StudioPalette.kt 38-51 行）----
export const C_ACCENT: string = '#FFE54728';       // 主题色
export const C_BLUE: string = '#FF286CAB';
export const C_PAPER: string = '#FFF8F4EF';        // 页面底色
export const C_PAPER2: string = '#FFF1EBE3';
export const C_CARD: string = '#FFFEFBF8';         // 卡片底色
export const C_INK: string = '#FF281E17';
export const C_INK_SOFT: string = '#FF594D46';
export const C_MUTED: string = '#FF7E766F';
export const C_LINE: string = '#FFDBD6D1';
export const C_LINE_STRONG: string = '#FFBEB8B3';

// ---- 兼容旧引用：C_BG/C_SURFACE 是早期命名，映射到新调色板 ----
export const C_BG: string = C_PAPER;
export const C_SURFACE: string = C_CARD;

// accentPress = darken(accent, 0.18) => #BC3A21
export const C_ACCENT_PRESS: string = '#FFBC3A21';
// accentSoft = accent 10% 叠在 card 上 => 约 #FAE8E3
export const C_ACCENT_SOFT: string = '#FFFAE8E3';

/** ARGB int 转 #AARRGGBB */
export function hex8(color: number): string {
  let s: string = color.toString(16);
  while (s.length < 8) {
    s = '0' + s;
  }
  return '#' + s;
}

/**
 * 将 base 以 alpha 透明度叠在 card 底之上（模拟 compose 的 compositeOver）
 * 对应 CourseCard.kt: base.copy(alpha=0.10f).compositeOver(StudioCard)
 */
export function overlayOnCard(color: number, alpha: number, cardRgb: number = 0xFEFBF8): string {
  const a: number = (color >>> 24) & 0xFF;
  const r: number = (color >>> 16) & 0xFF;
  const g: number = (color >>> 8) & 0xFF;
  const b: number = color & 0xFF;
  const cr: number = (cardRgb >>> 16) & 0xFF;
  const cg: number = (cardRgb >>> 8) & 0xFF;
  const cb: number = cardRgb & 0xFF;
  const eff: number = (a / 255) * alpha;
  const nr: number = Math.round(r * eff + cr * (1 - eff));
  const ng: number = Math.round(g * eff + cg * (1 - eff));
  const nb: number = Math.round(b * eff + cb * (1 - eff));
  return '#' + (0xFF000000 | (nr << 16) | (ng << 8) | nb).toString(16).toUpperCase();
}

/** 将颜色与白色按比例混合（保留旧调用） */
export function tintWhite(color: number, ratio: number): number {
  const a: number = (color >>> 24) & 0xFF;
  const r: number = (color >>> 16) & 0xFF;
  const g: number = (color >>> 8) & 0xFF;
  const b: number = color & 0xFF;
  const nr: number = Math.round(r * ratio + 255 * (1 - ratio));
  const ng: number = Math.round(g * ratio + 255 * (1 - ratio));
  const nb: number = Math.round(b * ratio + 255 * (1 - ratio));
  return ((a << 24) | (nr << 16) | (ng << 8) | nb) >>> 0;
}
