import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { courseStore } from '../model/Store';
import { CourseItem } from '../model/Course';
import { calculateCurrentWeek } from '../model/WeekCalculator';
import {
  C_INK, C_INK_SOFT, C_MUTED, C_LINE, C_LINE_STRONG, C_ACCENT,
  C_PAPER, FONT_REGULAR, FONT_MEDIUM, hex8
} from '../ui/Theme';

/**
 * 添加/编辑课程 —— 逐像素对齐 Android 版 AddEditCourseScreen（v2.2.1 实机截图）
 * 结构：固定头部（关闭圆钮 + 标题 + 副标题）/ 滚动区（方角描边卡片组）/ 底部操作条
 * 卡片：底色 #F8E7E0（accent 8% 叠纸色），1dp 描边 #EF9F8D，直角，内边距 16
 * 字段：高 56.4，1dp #DBD6D1 描边，聚焦 1.6dp accent + 浮动标签
 * 滑条：双竖条拇指高 43.9、宽 4.1，轨道/选中段高 15.8，刻度点 3.7，末点 accent
 */

const CARD_BG: string = '#FFF8E7E0';
const CARD_LINE: string = '#FFEF9F8D';
const ACCENT_35: string = '#59E54728';

/** 编辑器可见调色板（原版实机为 14 色，2 行 × 7） */
const EDITOR_COLORS: number[] = [
  0xFF4CAF50, 0xFF2196F3, 0xFFFF9800, 0xFF9C27B0, 0xFFF44336, 0xFF00BCD4, 0xFFE91E63,
  0xFF795548, 0xFF607D8B, 0xFF8BC34A, 0xFF03A9F4, 0xFFFFC107, 0xFF9E9E9E, 0xFFFF5722
];

const DAY_SHORT: string[] = ['一', '二', '三', '四', '五', '六', '日'];
const DAY_FULL: string[] = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];

const FIELD_H: number = 56.4;
const BAR_H: number = 44;
const TRACK_H: number = 15.8;
const THUMB_W: number = 4.1;
const TICK_IN: number = 9.5;

interface EditorParams {
  id: number;
  week: number;
  day: number;
  period: number;
}

@Entry
@Component
struct CourseEditor {
  @State editingId: number = 0;
  @State name: string = '';
  @State teacher: string = '';
  @State classroom: string = '';
  @State day: number = 1;
  @State startWeek: number = 1;
  @State endWeek: number = 16;
  @State weekNo: number = 1;
  @State startPeriod: number = 1;
  @State endPeriod: number = 2;
  @State colorIndex: number = 0;
  @State focusField: number = -1;
  @State barW: number = 302;
  @State scopeWeek: boolean = true;
  @State ready: boolean = false;
  private maxWeeks: number = 20;
  private dragKind: number = -1;
  private dragWhich: number = 0;

  aboutToAppear(): void {
    const raw: object | undefined = router.getParams();
    const p: EditorParams = raw ? raw as EditorParams : { id: 0, week: 1, day: 1, period: 1 };
    const currentWeek: number = calculateCurrentWeek(courseStore.settings.startDate, courseStore.settings.maxWeeks);
    this.maxWeeks = courseStore.settings.maxWeeks > 0 ? courseStore.settings.maxWeeks : 20;
    this.weekNo = p.week > 0 ? p.week : currentWeek;
    this.day = p.day > 0 ? p.day : 1;
    this.startPeriod = p.period > 0 ? p.period : 1;
    this.endPeriod = this.startPeriod + 1 > 10 ? 10 : this.startPeriod + 1;

    if (p.id > 0) {
      const found: CourseItem | undefined = courseStore.courses.find(
        (c: CourseItem) => c.id === p.id
      );
      if (found) {
        this.editingId = found.id;
        this.name = found.name;
        this.teacher = found.teacher;
        this.classroom = found.classroom;
        this.day = found.dayOfWeek;
        this.weekNo = found.weekNumber;
        this.startWeek = found.weekNumber;
        this.endWeek = found.weekNumber;
        this.startPeriod = found.startPeriod;
        this.endPeriod = found.endPeriod;
        const idx: number = EDITOR_COLORS.indexOf(found.color);
        this.colorIndex = idx >= 0 ? idx : 0;
      }
    }
    this.ready = true;
  }

  private periodFootnote(): string {
    const a: number = Math.floor((this.startPeriod - 1) / 2) + 1;
    const b: number = Math.floor((this.endPeriod - 1) / 2) + 1;
    return `对应大节 第 ${a} - ${b} 节`;
  }

  private async save(): Promise<void> {
    if (this.name.trim().length === 0) {
      promptAction.showToast({ message: '请输入课程名称' });
      return;
    }
    if (this.endPeriod < this.startPeriod) {
      promptAction.showToast({ message: '结束节次不能小于开始节次' });
      return;
    }
    const color: number = EDITOR_COLORS[this.colorIndex % EDITOR_COLORS.length];
    const groupId: string = `g_${Date.now()}_${Math.floor(Math.random() * 10000)}`;

    if (this.editingId > 0) {
      const found: CourseItem | undefined = courseStore.courses.find(
        (c: CourseItem) => c.id === this.editingId
      );
      if (found) {
        const gid: string = found.groupId;
        const targets: CourseItem[] = this.scopeWeek
          ? [found]
          : courseStore.courses.filter(
            (c: CourseItem) => gid.length > 0 && c.groupId === gid
          );
        const list: CourseItem[] = targets.length > 0 ? targets : [found];
        for (const c of list) {
          const item: CourseItem = {
            id: c.id,
            name: this.name.trim(),
            teacher: this.teacher.trim(),
            classroom: this.classroom.trim(),
            dayOfWeek: this.day,
            weekNumber: c.weekNumber,
            startPeriod: this.startPeriod,
            endPeriod: this.endPeriod,
            color: color,
            groupId: gid,
            scheduleId: c.scheduleId
          };
          await courseStore.update(item);
        }
      }
      promptAction.showToast({ message: '已保存' });
    } else {
      for (let w: number = this.startWeek; w <= this.endWeek; w++) {
        const item: CourseItem = {
          id: 0,
          name: this.name.trim(),
          teacher: this.teacher.trim(),
          classroom: this.classroom.trim(),
          dayOfWeek: this.day,
          weekNumber: Math.min(w, this.maxWeeks),
          startPeriod: this.startPeriod,
          endPeriod: this.endPeriod,
          color: color,
          groupId: groupId,
          scheduleId: 1
        };
        await courseStore.add(item);
      }
      promptAction.showToast({ message: '已添加' });
    }
    router.back();
  }

  private async remove(): Promise<void> {
    if (this.editingId <= 0) {
      return;
    }
    const found: CourseItem | undefined = courseStore.courses.find(
      (c: CourseItem) => c.id === this.editingId
    );
    if (found && !this.scopeWeek && found.groupId.length > 0) {
      const others: CourseItem[] = courseStore.courses.filter(
        (c: CourseItem) => c.groupId === found.groupId
      );
      for (const c of others) {
        await courseStore.remove(c.id);
      }
    } else {
      await courseStore.remove(this.editingId);
    }
    promptAction.showToast({ message: '已删除' });
    router.back();
  }

  // ---------------- 滑条几何 ----------------
  private tickStep(min: number, max: number): number {
    const w: number = this.barW > 20 ? this.barW : 302;
    return (w - TICK_IN * 2) / (max - min);
  }

  private tickX(v: number, min: number, max: number): number {
    return TICK_IN + (v - min) * this.tickStep(min, max);
  }

  /** 拇指位置：最小值贴住轨道左端（原版行为，与刻度映射不同），其余按刻度 */
  private thumbX(v: number, min: number, max: number): number {
    return v === min ? 2.05 : this.tickX(v, min, max);
  }

  private valueAt(x: number, min: number, max: number): number {
    const step: number = this.tickStep(min, max);
    const v: number = Math.round(min + (x - TICK_IN) / step);
    return Math.min(max, Math.max(min, v));
  }

  private applyRange(kind: number, which: number, v: number): void {
    if (kind === 0) {
      if (which === 0) {
        this.startWeek = Math.min(v, this.endWeek);
      } else {
        this.endWeek = Math.max(v, this.startWeek);
      }
    } else {
      if (which === 0) {
        this.startPeriod = Math.min(v, this.endPeriod);
      } else {
        this.endPeriod = Math.max(v, this.startPeriod);
      }
    }
  }

  private tickValues(min: number, max: number): number[] {
    const out: number[] = [];
    for (let v: number = min; v <= max; v++) {
      out.push(v);
    }
    return out;
  }

  // ---------------- 组件 ----------------
  @Builder
  sectionLabel(text: string, extra: string) {
    Row() {
      Text(text)
        .fontSize(12.2)
        .fontFamily(FONT_REGULAR)
        .fontColor(C_MUTED)
        .lineHeight(20)
      Blank()
      if (extra.length > 0) {
        Text(extra)
          .fontSize(11.6)
          .fontFamily(FONT_MEDIUM)
          .fontColor(C_ACCENT)
          .lineHeight(20)
      }
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  editorField(idx: number, label: string, value: string, required: boolean, onCh: (v: string) => void) {
    Stack({ alignContent: Alignment.TopStart }) {
      TextInput({ text: value })
        .width('100%')
        .height(FIELD_H)
        .padding({ left: 15.5, right: 15.5 })
        .fontSize(15.6)
        .fontFamily(FONT_REGULAR)
        .fontColor(C_INK)
        .backgroundColor(Color.Transparent)
        .borderRadius(0)
        .caretColor(C_ACCENT)
        .border({
          width: this.focusField === idx ? 1.6 : 1,
          color: this.focusField === idx ? C_ACCENT : C_LINE
        })
        .onChange((v: string) => onCh(v))
        .onFocus(() => {
          this.focusField = idx;
        })
        .onBlur(() => {
          this.focusField = -1;
        })

      if (value.length === 0 && this.focusField !== idx) {
        Row() {
          Text(label)
            .fontSize(15.6)
            .fontFamily(FONT_REGULAR)
            .fontColor(C_MUTED)
          if (required) {
            Text(' *')
              .fontSize(15.6)
              .fontFamily(FONT_REGULAR)
              .fontColor(C_MUTED)
          }
        }
        .height(FIELD_H)
        .margin({ left: 15.5 })
        .hitTestBehavior(HitTestMode.Transparent)
      }

      if (value.length > 0 || this.focusField === idx) {
        Row() {
          Text(label)
            .fontSize(11.9)
            .fontFamily(FONT_REGULAR)
            .fontColor(this.focusField === idx ? C_ACCENT : C_MUTED)
          if (required) {
            Text(' *')
              .fontSize(11.9)
              .fontFamily(FONT_REGULAR)
              .fontColor(this.focusField === idx ? C_ACCENT : C_MUTED)
          }
        }
        .backgroundColor(CARD_BG)
        .padding({ left: 4, right: 4 })
        .position({ x: 11.5, y: -7.5 })
        .hitTestBehavior(HitTestMode.Transparent)
      }
    }
    .width('100%')
    .height(FIELD_H)
  }

  @Builder
  daySelector() {
    Row({ space: 5.8 }) {
      ForEach(DAY_SHORT, (label: string, idx: number) => {
        Text(label)
          .fontSize(12.2)
          .fontFamily(FONT_REGULAR)
          .fontColor(this.day === idx + 1 ? Color.White : C_INK_SOFT)
          .textAlign(TextAlign.Center)
          .height(44.7)
          .layoutWeight(1)
          .backgroundColor(this.day === idx + 1 ? C_ACCENT : Color.Transparent)
          .border({
            width: this.day === idx + 1 ? 0 : 1,
            color: C_LINE
          })
          .onClick(() => {
            this.day = idx + 1;
          })
      }, (label: string) => label)
    }
    .width('100%')
  }

  @Builder
  rangeSlider(kind: number, min: number, max: number, a: number, b: number) {
    Stack({ alignContent: Alignment.TopStart }) {
      if (a > min) {
        Column()
          .width(this.thumbX(a, min, max) - 10)
          .height(TRACK_H)
          .backgroundColor(C_LINE)
          .borderRadius(TRACK_H / 2)
          .position({ x: 2, y: (BAR_H - TRACK_H) / 2 })
      }
      if (this.thumbX(b, min, max) - 8 > this.thumbX(a, min, max) + 8) {
        Column()
          .width(this.thumbX(b, min, max) - this.thumbX(a, min, max) - 16)
          .height(TRACK_H)
          .backgroundColor(C_ACCENT)
          .borderRadius(TRACK_H / 2)
          .position({ x: this.thumbX(a, min, max) + 8, y: (BAR_H - TRACK_H) / 2 })
      }
      if (b < max) {
        Column()
          .width(this.barW - 10 - this.thumbX(b, min, max))
          .height(TRACK_H)
          .backgroundColor(C_LINE)
          .borderRadius(TRACK_H / 2)
          .position({ x: this.thumbX(b, min, max) + 8, y: (BAR_H - TRACK_H) / 2 })
      }
      ForEach(this.tickValues(min, max), (v: number) => {
        Column()
          .width(3.7)
          .height(3.7)
          .borderRadius(1.85)
          .backgroundColor(v === max ? C_ACCENT : (v >= a && v <= b ? Color.White : C_LINE_STRONG))
          .position({ x: this.tickX(v, min, max) - 1.85, y: BAR_H / 2 - 1.85 })
      }, (v: number) => `${kind}_${v}_${a}_${b}`)
      Column()
        .width(THUMB_W)
        .height(43.9)
        .backgroundColor(C_ACCENT)
        .borderRadius(THUMB_W / 2)
        .position({ x: this.thumbX(a, min, max) - THUMB_W / 2, y: 0 })
      Column()
        .width(THUMB_W)
        .height(43.9)
        .backgroundColor(C_ACCENT)
        .borderRadius(THUMB_W / 2)
        .position({ x: this.thumbX(b, min, max) - THUMB_W / 2, y: 0 })
    }
    .width('100%')
    .height(BAR_H)
    .onAreaChange((_o: Area, n: Area) => {
      const w: number = Number(n.width);
      if (w > 20 && Math.abs(w - this.barW) > 0.3) {
        this.barW = w;
      }
    })
    .gesture(
      PanGesture({ fingers: 1, direction: PanDirection.Horizontal, distance: 1 })
        .onActionStart((e: GestureEvent) => {
          const x: number = e.fingerList[0].localX;
          this.dragKind = kind;
          const da: number = Math.abs(x - this.thumbX(a, min, max));
          const db: number = Math.abs(x - this.thumbX(b, min, max));
          this.dragWhich = da <= db ? 0 : 1;
          this.applyRange(kind, this.dragWhich, this.valueAt(x, min, max));
        })
        .onActionUpdate((e: GestureEvent) => {
          if (this.dragKind !== kind) {
            return;
          }
          const x: number = e.fingerList[0].localX;
          this.applyRange(kind, this.dragWhich, this.valueAt(x, min, max));
        })
        .onActionEnd(() => {
          this.dragKind = -1;
        })
    )
  }

  @Builder
  swatchFixed(color: number, idx: number) {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .border({
          width: this.colorIndex === idx ? 2 : 1.2,
          color: this.colorIndex === idx ? C_INK : C_LINE
        })
        .borderRadius(15)
      Column()
        .width(25.9)
        .height(25.9)
        .backgroundColor(hex8(color))
        .borderRadius(13)
      if (this.colorIndex === idx) {
        Image($rawfile('ic_check.svg'))
          .width(10)
          .height(10)
          .fillColor(Color.White)
      }
    }
    .width(36.1)
    .height(30.1)
    .onClick(() => {
      this.colorIndex = idx;
    })
  }

  @Builder
  swatchFlex(color: number, idx: number) {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .border({
          width: this.colorIndex === idx ? 2 : 1.2,
          color: this.colorIndex === idx ? C_INK : C_LINE
        })
        .borderRadius(15)
      Column()
        .width('calc(100% - 10.4vp)')
        .height(25.9)
        .backgroundColor(hex8(color))
        .borderRadius(13)
      if (this.colorIndex === idx) {
        Image($rawfile('ic_check.svg'))
          .width(10)
          .height(10)
          .fillColor(Color.White)
      }
    }
    .layoutWeight(1)
    .height(30.1)
    .onClick(() => {
      this.colorIndex = idx;
    })
  }

  build() {
    Column() {
      // ---- 头部 ----
      Row() {
        if (this.editingId === 0) {
          Stack() {
            Image($rawfile('ic_close.svg'))
              .width(18)
              .height(18)
              .fillColor(C_INK)
          }
          .width(40)
          .height(40)
          .borderRadius(20)
          .border({ width: 1, color: C_LINE_STRONG })
          .margin({ right: 8 })
          .onClick(() => {
            router.back();
          })
        }
        Column() {
          Text(this.editingId === 0 ? '添加课程' : '编辑课程')
            .fontSize(20.2)
            .fontFamily(FONT_MEDIUM)
            .fontColor(C_INK)
            .lineHeight(24)
            .letterSpacing(0.7)
          Text(this.editingId === 0 ? '手动添加一门课程' : `第 ${this.weekNo} 周`)
            .fontSize(11.7)
            .fontFamily(FONT_REGULAR)
            .fontColor(C_MUTED)
            .lineHeight(16)
            .margin({ top: 8 })
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
      }
      .width('100%')
      .padding({ left: this.editingId === 0 ? 15 : 16.5, right: 16, top: 12, bottom: 17 })
      .alignItems(VerticalAlign.Center)

      // ---- 滚动区 ----
      Scroll() {
        Column() {
          if (this.editingId === 0) {
            // ============ 添加模式 ============
            Column() {
              this.sectionLabel('基本信息', '')
              Row().height(21)
              this.editorField(0, '课程名称', this.name, true, (v: string) => {
                this.name = v;
              })
              Row().height(20.3)
              this.editorField(1, '授课教师', this.teacher, false, (v: string) => {
                this.teacher = v;
              })
              Row().height(20.3)
              this.editorField(2, '上课地点', this.classroom, false, (v: string) => {
                this.classroom = v;
              })
            }
            .width('100%')
            .padding(16)
            .backgroundColor(CARD_BG)
            .border({ width: 1, color: CARD_LINE })
            .margin({ bottom: 12.2 })

            Column() {
              this.sectionLabel('上课星期', DAY_FULL[this.day - 1])
              Row().height(13.3)
              this.daySelector()
            }
            .width('100%')
            .padding(16)
            .backgroundColor(CARD_BG)
            .border({ width: 1, color: CARD_LINE })
            .margin({ bottom: 12.2 })

            Column() {
              this.sectionLabel('上课节次', `第 ${this.startPeriod} - ${this.endPeriod} 节`)
              Row().height(4)
              this.rangeSlider(1, 1, 10, this.startPeriod, this.endPeriod)
              Row().height(9.3)
              Text(this.periodFootnote())
                .fontSize(9.6)
                .fontFamily(FONT_REGULAR)
                .fontColor(C_MUTED)
                .lineHeight(12)
                .width('100%')
            }
            .width('100%')
            .padding(16)
            .backgroundColor(CARD_BG)
            .border({ width: 1, color: CARD_LINE })
            .margin({ bottom: 12.2 })

            Column() {
              this.sectionLabel('上课周次', `第 ${this.startWeek} - ${this.endWeek} 周`)
              Row().height(4)
              this.rangeSlider(0, 1, this.maxWeeks, this.startWeek, this.endWeek)
            }
            .width('100%')
            .padding(16)
            .backgroundColor(CARD_BG)
            .border({ width: 1, color: CARD_LINE })
            .margin({ bottom: 12.2 })

            Column() {
              this.sectionLabel('课程颜色', '')
              Row().height(18)
              Row({ space: 10.2 }) {
                ForEach(EDITOR_COLORS.slice(0, 7), (c: number, i: number) => {
                  this.swatchFixed(c, i)
                }, (c: number) => `a_${c}`)
              }
              .width('100%')
              Row().height(19.2)
              Row({ space: 10.2 }) {
                ForEach(EDITOR_COLORS.slice(7), (c: number, i: number) => {
                  if (i === 6) {
                    this.swatchFlex(c, i + 7)
                  } else {
                    this.swatchFixed(c, i + 7)
                  }
                }, (c: number) => `b_${c}`)
              }
              .width('100%')
            }
            .width('100%')
            .padding(16)
            .backgroundColor(CARD_BG)
            .border({ width: 1, color: CARD_LINE })
            .margin({ bottom: 12.2 })

            Row() {
              Image($rawfile('ic_check.svg'))
                .width(13)
                .height(13)
                .fillColor(Color.White)
              Text('添加课程')
                .fontSize(14.5)
                .fontFamily(FONT_MEDIUM)
                .fontColor(Color.White)
                .margin({ left: 6 })
            }
            .width('100%')
            .height(52)
            .justifyContent(FlexAlign.Center)
            .backgroundColor(this.name.trim().length > 0 ? C_ACCENT : ACCENT_35)
            .onClick(() => {
              this.save();
            })
          } else {
            // ============ 编辑模式 ============
            Column() {
              this.sectionLabel('课程信息', '')
              Row().height(21)
              this.editorField(0, '课程名称', this.name, false, (v: string) => {
                this.name = v;
              })
              Row().height(15)
              this.sectionLabel('上课星期', '可调整')
              Row().height(13.3)
              this.daySelector()
            }
            .width('100%')
            .padding(16)
            .backgroundColor(CARD_BG)
            .border({ width: 1, color: CARD_LINE })
            .margin({ bottom: 12.2 })

            Column() {
              this.sectionLabel('上课节次', `第 ${this.startPeriod} - ${this.endPeriod} 节`)
              Row().height(4)
              this.rangeSlider(1, 1, 10, this.startPeriod, this.endPeriod)
            }
            .width('100%')
            .padding(16)
            .backgroundColor(CARD_BG)
            .border({ width: 1, color: CARD_LINE })
            .margin({ bottom: 12.2 })

            Column() {
              this.sectionLabel('编辑范围', '')
              Row().height(14.4)
              Row({ space: 8.1 }) {
                Text('仅本周')
                  .fontSize(13)
                  .fontFamily(FONT_MEDIUM)
                  .fontColor(this.scopeWeek ? Color.White : C_INK)
                  .textAlign(TextAlign.Center)
                  .height(43.9)
                  .layoutWeight(1)
                  .backgroundColor(this.scopeWeek ? C_ACCENT : Color.Transparent)
                  .border({ width: this.scopeWeek ? 0 : 1, color: C_LINE })
                  .onClick(() => {
                    this.scopeWeek = true;
                  })
                Text('所有周次')
                  .fontSize(13)
                  .fontFamily(FONT_MEDIUM)
                  .fontColor(this.scopeWeek ? C_INK : Color.White)
                  .textAlign(TextAlign.Center)
                  .height(43.9)
                  .layoutWeight(1)
                  .backgroundColor(this.scopeWeek ? Color.Transparent : C_ACCENT)
                  .border({ width: this.scopeWeek ? 1 : 0, color: C_LINE })
                  .onClick(() => {
                    this.scopeWeek = false;
                  })
              }
              .width('100%')
              Row().height(21.8)
              this.editorField(1, '授课教师', this.teacher, false, (v: string) => {
                this.teacher = v;
              })
              Row().height(20.3)
              this.editorField(2, '上课地点', this.classroom, false, (v: string) => {
                this.classroom = v;
              })
            }
            .width('100%')
            .padding(16)
            .backgroundColor(CARD_BG)
            .border({ width: 1, color: CARD_LINE })
            .margin({ bottom: 12.2 })

            Row({ space: 10.1 }) {
              Text('取消')
                .fontSize(12.5)
                .fontFamily(FONT_MEDIUM)
                .fontColor(C_INK_SOFT)
                .textAlign(TextAlign.Center)
                .height(51.9)
                .layoutWeight(1)
                .border({ width: 1, color: C_LINE_STRONG })
                .onClick(() => {
                  router.back();
                })
              Row() {
                Image($rawfile('ic_save.svg'))
                  .width(13)
                  .height(13)
                  .fillColor(Color.White)
                Text('保存')
                  .fontSize(14.5)
                  .fontFamily(FONT_MEDIUM)
                  .fontColor(Color.White)
                  .margin({ left: 6 })
              }
              .height(51.9)
              .layoutWeight(1)
              .justifyContent(FlexAlign.Center)
              .backgroundColor(C_ACCENT)
              .onClick(() => {
                this.save();
              })
            }
            .width('100%')
            .margin({ bottom: 12.2 })

            Row() {
              Image($rawfile('ic_delete.svg'))
                .width(13)
                .height(13)
                .fillColor(C_ACCENT)
              Text(this.scopeWeek ? '删除本周的这门课' : '删除所有周次的这门课')
                .fontSize(13)
                .fontFamily(FONT_MEDIUM)
                .fontColor(C_ACCENT)
                .margin({ left: 6 })
            }
            .width('100%')
            .height(52)
            .justifyContent(FlexAlign.Center)
            .border({ width: 1, color: CARD_LINE })
            .onClick(() => {
              this.remove();
            })
          }

          Row().height(36.1)
        }
        .width('100%')
        .padding({ left: 16, right: 16 })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(C_PAPER)
    .alignItems(HorizontalAlign.Start)
  }
}
