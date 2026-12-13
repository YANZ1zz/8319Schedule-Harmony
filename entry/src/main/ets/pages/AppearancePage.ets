import promptAction from '@ohos.promptAction';
import picker from '@ohos.file.picker';
import { courseStore } from '../model/Store';
import { SemesterSettings } from '../model/Course';
import { FONT_REGULAR, FONT_MEDIUM } from '../ui/Theme';

/**
 * 界面设置 —— 逐像素对齐原版 AppearanceSettingsScreen.kt（900×1600 @394dpi 实机截图）
 *
 * 结构（dp 取自源码 + 实机测量）：
 *  · 滚动列 spacedBy 12、水平 16，首卡紧贴安全区顶部
 *  · 卡片 = 白色 18%→6% 竖向渐变叠在页底上（等价实色：暖纸 #F9F5F0）+ 1dp 白 48% 描边 + 圆角 20
 *  · 预览卡：标签 12sp/24.3 → 10 → 预览条（圆角 12、1dp #DBD6D1、底色 #F8F4EF、内边距 12；色条 3×40、
 *    标题 14sp Medium、副 10sp、右侧 10sp 主题色）
 *  · 主题色卡：标签 + 右侧 #hex 10sp；调色板 8 色 × 36 + 10.3 间距（右侧被裁）；16；自定义调色 12sp；
 *    8；180 高方块（白→透明 横向 + 透明→黑 竖向）；12；22 高色相条；8；色相/饱和度 10sp；4；说明 9sp
 *  · 底色卡：三张选项（圆角 12、1dp 描边、选中 1.5dp 主题色 + 6% 底 + 18dp 勾）
 *  · 背景图卡 / 课程卡片透明 / 水波折射（禁用）/ 恢复默认按钮（52 高、方角、1dp 35% 描边）
 */

const PRESET_ACCENTS: string[] = [
  '#FFE54728', '#FF286CAB', '#FF2E7D32', '#FF7B4D9E',
  '#FFE67E22', '#FF0F8B8D', '#FFD81B60', '#FF5D4037'
];

interface BgPalette {
  paper: string;
  card: string;
  ink: string;
  inkSoft: string;
  muted: string;
  line: string;
  lineStrong: string;
}

const BG_WARM: BgPalette = {
  paper: '#FFF8F4EF', card: '#FFFEFBF8', ink: '#FF281E17',
  inkSoft: '#FF594D46', muted: '#FF7E766F', line: '#FFDBD6D1', lineStrong: '#FFBEB8B3'
};
const BG_GRAY: BgPalette = {
  paper: '#FFF2F3F5', card: '#FFFFFFFF', ink: '#FF1F2328',
  inkSoft: '#FF4B5563', muted: '#FF6B7280', line: '#FFDDE1E6', lineStrong: '#FFC4C9D0'
};
const BG_WHITE: BgPalette = {
  paper: '#FFFFFFFF', card: '#FFFFFFFF', ink: '#FF17181A',
  inkSoft: '#FF4A4D52', muted: '#FF7A7E85', line: '#FFE7E8EA', lineStrong: '#FFCFD2D6'
};

function toRgb(hex: string): number[] {
  const h: string = hex.length === 9 ? hex.substring(3) : hex.substring(1);
  return [
    parseInt(h.substring(0, 2), 16),
    parseInt(h.substring(2, 4), 16),
    parseInt(h.substring(4, 6), 16)
  ];
}

function toHex(r: number, g: number, b: number): string {
  const f = (v: number): string => {
    let s: string = Math.round(Math.max(0, Math.min(255, v))).toString(16);
    return s.length < 2 ? '0' + s : s;
  };
  return '#' + f(r) + f(g) + f(b);
}

/** 把 color 以 alpha 叠到 white 上（等价 Compose 的白玻璃叠加） */
function overWhite(hex: string, alpha: number): string {
  const c: number[] = toRgb(hex);
  return toHex(c[0] + (255 - c[0]) * alpha, c[1] + (255 - c[1]) * alpha, c[2] + (255 - c[2]) * alpha);
}

/** color 以 alpha 叠到 base 之上 */
function mix(hex: string, base: string, alpha: number): string {
  const c: number[] = toRgb(hex);
  const b: number[] = toRgb(base);
  return toHex(c[0] * alpha + b[0] * (1 - alpha), c[1] * alpha + b[1] * (1 - alpha),
    c[2] * alpha + b[2] * (1 - alpha));
}

/** 给 #RRGGBB 加透明度 */
function alphaHex(hex: string, alpha: number): string {
  let a: string = Math.round(alpha * 255).toString(16);
  if (a.length < 2) { a = '0' + a; }
  const h: string = hex.length === 9 ? hex.substring(3) : hex.substring(1);
  return '#' + a + h;
}

function hsvToHex(h: number, s: number, v: number): string {
  const c: number = v * s;
  const hh: number = (h % 360) / 60;
  const x: number = c * (1 - Math.abs((hh % 2) - 1));
  let r: number = 0;
  let g: number = 0;
  let b: number = 0;
  if (hh < 1) { r = c; g = x; }
  else if (hh < 2) { r = x; g = c; }
  else if (hh < 3) { g = c; b = x; }
  else if (hh < 4) { g = x; b = c; }
  else if (hh < 5) { r = x; b = c; }
  else { r = c; b = x; }
  const m: number = v - c;
  const f = (t: number): string => {
    let s2: string = Math.round((t + m) * 255).toString(16);
    return s2.length < 2 ? '0' + s2 : s2;
  };
  return '#' + f(r) + f(g) + f(b);
}

function rgbToHsv(hex: string): number[] {
  const c: number[] = toRgb(hex);
  const r: number = c[0] / 255;
  const g: number = c[1] / 255;
  const b: number = c[2] / 255;
  const max: number = Math.max(r, g, b);
  const min: number = Math.min(r, g, b);
  const d: number = max - min;
  let h: number = 0;
  if (d !== 0) {
    if (max === r) { h = 60 * (((g - b) / d) % 6); }
    else if (max === g) { h = 60 * ((b - r) / d + 2); }
    else { h = 60 * ((r - g) / d + 4); }
  }
  if (h < 0) { h += 360; }
  return [h, max === 0 ? 0 : d / max, max];
}

@Entry
@Component
struct AppearancePage {
  @State accent: string = '#FFE54728';
  @State bgMode: string = 'warm';
  @State hue: number = 10;
  @State sat: number = 0.83;
  @State val: number = 0.90;
  @State transparentCards: boolean = false;
  @State cardAlpha: number = 1;
  @State bgImage: string = '';
  @State sqW: number = 300;
  @State sqH: number = 178;
  @State hueW: number = 300;

  aboutToAppear(): void {
    const s: SemesterSettings = courseStore.settings;
    this.accent = s.accent && s.accent.length > 0 ? s.accent : '#FFE54728';
    this.bgMode = s.bgMode && s.bgMode.length > 0 ? s.bgMode : 'warm';
    this.transparentCards = s.transparentCards === true;
    this.cardAlpha = s.cardAlpha && s.cardAlpha > 0 ? s.cardAlpha : 1;
    this.bgImage = s.bgImage ? s.bgImage : '';
    const hsv: number[] = rgbToHsv(this.accent);
    this.hue = hsv[0];
    this.sat = hsv[1];
    this.val = hsv[2];
  }

  private pal(): BgPalette {
    if (this.bgMode === 'gray') { return BG_GRAY; }
    if (this.bgMode === 'white') { return BG_WHITE; }
    return BG_WARM;
  }

  private pageBg(): string {
    return this.pal().paper;
  }

  private cardBg(): string {
    return overWhite(this.pal().paper, 0.14);
  }

  private cardEdge(): string {
    return overWhite(this.pal().paper, 0.48);
  }

  /** ArkUI 行盒把字压在偏下的位置，按字号做视觉校正（实测拟合） */
  private ty(size: number): number {
    return -(1.0 + 0.275 * (15 - size));
  }

  private accentHex(): string {
    return '#' + this.accent.substring(3).toUpperCase();
  }

  private save(): void {
    const s: SemesterSettings = courseStore.settings;
    s.accent = this.accent;
    s.bgMode = this.bgMode;
    s.transparentCards = this.transparentCards;
    s.cardAlpha = this.cardAlpha;
    s.bgImage = this.bgImage;
    courseStore.saveSettings(s);
  }

  private applyAccent(hex: string): void {
    this.accent = hex;
    const hsv: number[] = rgbToHsv(hex);
    this.hue = hsv[0];
    this.sat = hsv[1];
    this.val = hsv[2];
    this.save();
  }

  private applyHsv(): void {
    this.accent = '#FF' + hsvToHex(this.hue, this.sat, this.val).substring(1).toUpperCase();
    this.save();
  }

  private updateSV(x: number, y: number): void {
    this.sat = Math.max(0, Math.min(1, x / this.sqW));
    this.val = Math.max(0, Math.min(1, 1 - y / this.sqH));
  }

  private async pickImage(): Promise<void> {
    try {
      const options: picker.PhotoSelectOptions = new picker.PhotoSelectOptions();
      options.MIMEType = picker.PhotoViewMIMETypes.IMAGE_TYPE;
      options.maxSelectNumber = 1;
      const photoPicker: picker.PhotoViewPicker = new picker.PhotoViewPicker();
      const result: picker.PhotoSelectResult = await photoPicker.select(options);
      if (result.photoUris.length === 0) {
        return;
      }
      this.bgImage = result.photoUris[0];
      this.save();
    } catch (e) {
      promptAction.showToast({ message: '未能打开图片选择器' });
    }
  }

  private resetAll(): void {
    this.accent = '#FFE54728';
    this.hue = 10;
    this.sat = 0.83;
    this.val = 0.90;
    this.bgMode = 'warm';
    this.transparentCards = false;
    this.cardAlpha = 1;
    this.bgImage = '';
    this.save();
    promptAction.showToast({ message: '已恢复默认外观' });
  }

  @Builder
  sectionLabel(title: string) {
    Text(title)
      .fontFamily(FONT_REGULAR)
      .fontSize(12)
      .lineHeight(24.4)
      .letterSpacing(0.3)
      .fontColor(this.pal().muted)
      .width('100%')
      .textAlign(TextAlign.Start)
      .offset({ y: -2.3 })
  }

  // ---------- 预览 ----------
  @Builder
  previewCard() {
    Column() {
      this.sectionLabel('预览')
      Row().height(10)
      Row() {
        Column()
          .width(3)
          .height(40)
          .borderRadius(2)
          .backgroundColor(this.accent)
        Row().width(10)
        Column() {
          Text('高等数学')
            .fontFamily(FONT_MEDIUM)
            .fontSize(14)
            .lineHeight(23.55)
            .fontColor('#FF281E17')
            .offset({ y: this.ty(14) })
          Text('第5-6节 · 教1-101')
            .fontFamily(FONT_REGULAR)
            .fontSize(10)
            .lineHeight(23.55)
            .fontColor('#FF7E766F')
            .margin({ top: 2 })
            .offset({ y: this.ty(10) })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text('第15周')
          .fontFamily(FONT_MEDIUM)
          .fontSize(10)
          .lineHeight(23.55)
          .fontColor(this.accent)
          .offset({ y: this.ty(10) })
      }
      .width('100%')
      .padding(12)
      .borderRadius(12)
      .backgroundColor('#FFF8F4EF')
      .border({ width: 1, color: '#FFDBD6D1' })
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding(15)
    .borderRadius(20)
    .backgroundColor(this.cardBg())
    .border({ width: 1, color: this.cardEdge() })
  }

  // ---------- 主题色 ----------
  @Builder
  paletteRow() {
    Row({ space: 10.3 }) {
      ForEach(PRESET_ACCENTS, (c: string) => {
        Stack() {
          Stack() {
            if (c === this.accent) {
              Image($rawfile('ic_check.svg'))
                .width(14)
                .height(14)
                .fillColor('#FFFFFFFF')
            }
          }
          .width('100%')
          .height('100%')
          .borderRadius(100)
          .backgroundColor(c)
        }
        .width(36)
        .height(36)
        .borderRadius(18)
        .border({ width: c === this.accent ? 2 : 1, color: c === this.accent ? this.pal().ink : this.pal().line })
        .padding({ left: c === this.accent ? 3 : 4, right: c === this.accent ? 3 : 4,
          top: c === this.accent ? 3 : 4, bottom: c === this.accent ? 3 : 4 })
        .onClick(() => this.applyAccent(c))
      }, (c: string) => c)
    }
    .width(296.4)
    .clip(true)
  }

  @Builder
  colorPicker() {
    Column() {
      // 饱和度 / 明度方块
      Stack({ alignContent: Alignment.TopStart }) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(hsvToHex(this.hue, 1, 1))
        Column()
          .width('100%')
          .height('100%')
          .linearGradient({ angle: 90, colors: [['#FFFFFFFF', 0.0], ['#00FFFFFF', 1.0]] })
        Column()
          .width('100%')
          .height('100%')
          .linearGradient({ angle: 180, colors: [['#00000000', 0.0], ['#FF000000', 1.0]] })
        Stack() {
          Column()
            .width(19)
            .height(19)
            .borderRadius(9.5)
            .border({ width: 1, color: '#59000000' })
          Column()
            .width(16)
            .height(16)
            .borderRadius(8)
            .border({ width: 2, color: '#FFFFFFFF' })
        }
        .width(19)
        .height(19)
        .position({ x: this.sat * this.sqW - 9.5, y: (1 - this.val) * this.sqH - 9.5 })
      }
      .width('100%')
      .height(180)
      .borderRadius(12)
      .border({ width: 1, color: this.pal().line })
      .clip(true)
      .onAreaChange((o: Area, n: Area) => {
        this.sqW = Number(n.width);
        this.sqH = Number(n.height);
      })
      .onTouch((e: TouchEvent) => {
        const t: TouchObject = e.touches[0];
        if (e.type === TouchType.Down || e.type === TouchType.Move) {
          this.updateSV(t.x, t.y);
        } else if (e.type === TouchType.Up) {
          this.applyHsv();
        }
      })

      Row().height(12)

      // 色相条
      Stack({ alignContent: Alignment.TopStart }) {
        Column()
          .width('100%')
          .height('100%')
          .linearGradient({
            angle: 90,
            colors: [
              ['#FFFF0000', 0.0], ['#FFFFFF00', 0.1667], ['#FF00FF00', 0.3333],
              ['#FF00FFFF', 0.5], ['#FF0000FF', 0.6667], ['#FFFF00FF', 0.8333],
              ['#FFFF0000', 1.0]
            ]
          })
        Column()
          .width(3)
          .height('100%')
          .backgroundColor('#FFFFFFFF')
          .position({ x: this.hue / 359 * this.hueW - 1.5, y: 0 })
      }
      .width('100%')
      .height(22)
      .borderRadius(11)
      .clip(true)
      .onAreaChange((o: Area, n: Area) => {
        this.hueW = Number(n.width);
      })
      .onTouch((e: TouchEvent) => {
        const t: TouchObject = e.touches[0];
        if (e.type === TouchType.Down || e.type === TouchType.Move) {
          this.hue = Math.max(0, Math.min(359, t.x / this.hueW * 359));
        } else if (e.type === TouchType.Up) {
          this.applyHsv();
        }
      })

      Row().height(8)
      Row() {
        Text(`色相 ${Math.round(this.hue)}°`)
          .fontFamily(FONT_REGULAR)
          .fontSize(10)
          .lineHeight(24.4)
          .fontColor(this.pal().muted)
          .offset({ y: this.ty(10) })
        Blank()
        Text(`饱和度 ${Math.round(this.sat * 100)}% · 明度 ${Math.round(this.val * 100)}%`)
          .fontFamily(FONT_REGULAR)
          .fontSize(10)
          .lineHeight(24.4)
          .fontColor(this.pal().muted)
          .offset({ y: this.ty(10) })
      }
      .width('100%')

      Row().height(4)
      Text('在方块内点击或拖动取色，松手后应用到全局')
        .fontFamily(FONT_REGULAR)
        .fontSize(9)
        .lineHeight(24.4)
        .fontColor(this.pal().muted)
        .width('100%')
        .textAlign(TextAlign.Start)
        .offset({ y: this.ty(9) })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  themeCard() {
    Column() {
      Row() {
        Text('主题色')
          .fontFamily(FONT_REGULAR)
          .fontSize(12)
          .lineHeight(24.4)
          .letterSpacing(0.3)
          .fontColor(this.pal().muted)
          .layoutWeight(1)
          .textAlign(TextAlign.Start)
          .offset({ y: -2.3 })
        Text(this.accentHex())
          .fontFamily(FONT_REGULAR)
          .fontSize(10)
          .lineHeight(24.4)
          .fontColor(this.pal().muted)
          .offset({ y: this.ty(10) })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row().height(12.5)
      this.paletteRow()
      Row().height(16)
      Text('自定义调色')
        .fontFamily(FONT_REGULAR)
        .fontSize(12)
        .lineHeight(24.4)
        .letterSpacing(0.3)
        .fontColor(this.pal().muted)
        .width('100%')
        .textAlign(TextAlign.Start)
        .offset({ y: -2.3 })
      Row().height(8)
      this.colorPicker()
    }
    .width('100%')
    .padding(15)
    .borderRadius(20)
    .backgroundColor(this.cardBg())
    .border({ width: 1, color: this.cardEdge() })
    .alignItems(HorizontalAlign.Start)
  }

  // ---------- 底色 ----------
  @Builder
  bgOption(mode: string, title: string, desc: string) {
    Row() {
      Stack() {
        Stack()
          .width(14)
          .height(14)
          .borderRadius(7)
          .backgroundColor(mode === 'warm' ? '#FFFEFBF8' : (mode === 'gray' ? '#FFFFFFFF' : '#FFFFFFFF'))
          .border({ width: 1, color: mode === 'warm' ? '#FFDBD6D1' : (mode === 'gray' ? '#FFDDE1E6' : '#FFE7E8EA') })
      }
      .width(34)
      .height(34)
      .borderRadius(17)
      .backgroundColor(mode === 'warm' ? '#FFF8F4EF' : (mode === 'gray' ? '#FFF2F3F5' : '#FFFFFFFF'))
      .border({
        width: 1,
        color: mode === 'warm' ? '#FFBEB8B3' : (mode === 'gray' ? '#FFC4C9D0' : '#FFCFD2D6')
      })
      .alignContent(Alignment.Center)

      Row().width(12)

      Column() {
        Text(title)
          .fontFamily(FONT_MEDIUM)
          .fontSize(13)
          .lineHeight(24.4)
          .fontColor(this.pal().ink)
          .offset({ y: this.ty(13) })
        Text(desc)
          .fontFamily(FONT_REGULAR)
          .fontSize(10)
          .lineHeight(24.4)
          .fontColor(this.pal().muted)
          .margin({ top: 2 })
          .offset({ y: this.ty(10) })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (mode === this.bgMode) {
        Image($rawfile('ic_check.svg'))
          .width(18)
          .height(18)
          .fillColor(this.accent)
      }
    }
    .width('100%')
    .padding(12)
    .borderRadius(12)
    .backgroundColor(mode === this.bgMode ? mix(this.accent, this.cardBg(), 0.06) : Color.Transparent)
    .border({
      width: mode === this.bgMode ? 1.5 : 1,
      color: mode === this.bgMode ? this.accent : this.pal().line
    })
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      this.bgMode = mode;
      this.save();
    })
  }

  @Builder
  backgroundCard() {
    Column() {
      this.sectionLabel('底色')
      Row().height(10)
      this.bgOption('warm', '暖纸色', '默认，偏暖的纸感')
      Row().height(8)
      this.bgOption('gray', '灰纸色', '中性冷灰，更克制')
      Row().height(8)
      this.bgOption('white', '白色', '纯白背景，卡片靠描边区分')
    }
    .width('100%')
    .padding(15)
    .borderRadius(20)
    .backgroundColor(this.cardBg())
    .border({ width: 1, color: this.cardEdge() })
    .alignItems(HorizontalAlign.Start)
  }

  // ---------- 背景图 ----------
  @Builder
  imageCard() {
    Column() {
      this.sectionLabel('背景图')
      Row().height(10)
      if (this.bgImage.length > 0) {
        Image(this.bgImage)
          .width('100%')
          .height(140)
          .borderRadius(12)
          .objectFit(ImageFit.Cover)
        Row().height(10)
        Row({ space: 10 }) {
          Column() {
            this.outlineButton('更换图片', () => { this.pickImage(); }, false)
          }
          .layoutWeight(1)
          Column() {
            this.outlineButton('移除', () => {
              this.bgImage = '';
              this.save();
            }, true)
          }
          .layoutWeight(1)
        }
        .width('100%')
      } else {
        Text('选择一张图片作为课表背景，支持按手机屏幕比例框选显示区域。')
          .fontFamily(FONT_REGULAR)
          .fontSize(11)
          .lineHeight(24.4)
          .fontColor(this.pal().muted)
          .width('100%')
          .textAlign(TextAlign.Start)
          .offset({ y: this.ty(11) })
        Row().height(10)
        this.outlineButton('选择图片', () => { this.pickImage(); }, false)
      }

      Row().height(8)
      Text('暖纸色 / 灰纸色会自动叠加对应色调的浅蒙版，白色不叠加。')
        .fontFamily(FONT_REGULAR)
        .fontSize(9)
        .lineHeight(24.4)
        .fontColor(this.pal().muted)
        .width('100%')
        .textAlign(TextAlign.Start)
        .offset({ y: this.ty(9) })
    }
    .width('100%')
    .padding(15)
    .borderRadius(20)
    .backgroundColor(this.cardBg())
    .border({ width: 1, color: this.cardEdge() })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  outlineButton(label: string, action: () => void, accentText: boolean) {
    Row() {
      Text(label)
        .fontFamily(FONT_MEDIUM)
        .fontSize(14)
        .lineHeight(24.4)
        .fontColor(accentText ? this.accent : this.pal().inkSoft)
        .offset({ y: this.ty(14) })
    }
    .width('100%')
    .height(52)
    .justifyContent(FlexAlign.Center)
    .borderRadius(0)
    .border({ width: 1, color: alphaHex(accentText ? this.accent : this.pal().inkSoft, 0.35) })
    .onClick(action)
  }

  // ---------- 开关行 ----------
  @Builder
  switchRow(title: string, desc: string, on: boolean, enabled: boolean, onChange: (v: boolean) => void) {
    Row() {
      Column() {
        Text(title)
          .fontFamily(FONT_MEDIUM)
          .fontSize(13)
          .lineHeight(24.4)
          .fontColor(enabled ? this.pal().ink : this.pal().muted)
          .offset({ y: this.ty(13) })
        Text(desc)
          .fontFamily(FONT_REGULAR)
          .fontSize(10)
          .lineHeight(24.4)
          .fontColor(this.pal().muted)
          .margin({ top: 2 })
          .offset({ y: this.ty(10) })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      // 原版 Switch 为 M3 规格 52×32、关闭态描边 #BEB8B3 + 轨道 #E6E0E9、拇指 16
      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width(52)
          .height(32)
          .borderRadius(16)
          .backgroundColor(on ? this.accent : '#FFE6E0E9')
          .border({ width: on ? 0 : 2, color: '#FFBEB8B3' })
        Row()
          .width(on ? 24 : 16)
          .height(on ? 24 : 16)
          .borderRadius(100)
          .backgroundColor(on ? '#FFFFFFFF' : '#FFBEB8B3')
          .margin({ left: on ? 26 : 8 })
      }
      .width(52)
      .height(32)
      .onClick(() => {
        if (enabled) {
          onChange(!on);
        }
      })
    }
    .width('100%')
    .padding(15)
    .alignItems(VerticalAlign.Center)
  }

  build() {
    Column() {
      Scroll() {
        Column({ space: 12.5 }) {
          this.previewCard()
          this.themeCard()
          this.backgroundCard()
          this.imageCard()

          // 课程卡片透明
          Column() {
            this.switchRow('课程卡片透明', '降低卡片不透明度，让背景图透出来', this.transparentCards, true,
              (v: boolean) => {
                this.transparentCards = v;
                this.save();
              })
            if (this.transparentCards) {
              Row().height(10)
              Row() {
                Text('不透明度')
                  .fontFamily(FONT_REGULAR)
                  .fontSize(11)
                  .lineHeight(24.4)
                  .fontColor(this.pal().muted)
                  .offset({ y: this.ty(11) })
                Blank()
                Text(`${Math.round(this.cardAlpha * 100)}%`)
                  .fontFamily(FONT_REGULAR)
                  .fontSize(11)
                  .lineHeight(24.4)
                  .fontColor(this.pal().muted)
                  .offset({ y: this.ty(11) })
              }
              .width('100%')
              Slider({
                value: this.cardAlpha * 100,
                min: 15,
                max: 100,
                step: 1,
                style: SliderStyle.OutSet
              })
                .width('100%')
                .padding({ left: 12, right: 12 })
                .selectedColor(this.accent)
                .trackColor(this.pal().line)
                .onChange((v: number) => {
                  this.cardAlpha = Math.max(0.15, Math.min(1, v / 100));
                })
            }
          }
          .width('100%')
          .borderRadius(20)
          .backgroundColor(this.cardBg())
          .border({ width: 1, color: this.cardEdge() })

          // 水波折射（原版需 Android 13+，鸿蒙侧暂不提供）
          Column() {
            this.switchRow('水波折射', '鸿蒙版暂不支持水波折射', false, false, (v: boolean) => {
            })
          }
          .width('100%')
          .borderRadius(20)
          .backgroundColor(this.cardBg())
          .border({ width: 1, color: this.cardEdge() })

          // 恢复默认
          Row() {
            Text('恢复默认')
              .fontFamily(FONT_MEDIUM)
              .fontSize(14)
              .lineHeight(24.4)
              .fontColor(this.pal().inkSoft)
              .offset({ y: this.ty(14) })
          }
          .width('100%')
          .height(52)
          .justifyContent(FlexAlign.Center)
          .border({ width: 1, color: alphaHex(this.pal().inkSoft, 0.35) })
          .onClick(() => this.resetAll())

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
    .backgroundColor(this.pageBg())
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
  }
}
