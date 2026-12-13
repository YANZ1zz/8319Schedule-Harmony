/** 设计令牌 —— 对齐 Android 版 Studio 配色 */
export const C_BG: string = '#FFF8F4EF';
export const C_SURFACE: string = '#FFFFFFFF';
export const C_INK: string = '#FF281E17';
export const C_INK_SOFT: string = '#FF7E766F';
export const C_LINE: string = '#FFE7E0D8';
export const C_ACCENT: string = '#FFB5533B';
export const C_ACCENT_SOFT: string = '#FFF3E4DE';

export function hex8(color: number): string {
  let s: string = color.toString(16);
  while (s.length < 8) {
    s = '0' + s;
  }
  return '#' + s;
}

/** 将颜色与白色按比例混合，生成课程卡片浅底 */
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
