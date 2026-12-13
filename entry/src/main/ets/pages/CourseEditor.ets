import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { courseStore } from '../model/Store';
import { CourseItem, COURSE_PALETTE, timeRangeText } from '../model/Course';
import { calculateCurrentWeek, WEEK_LABELS, chineseNumber } from '../model/WeekCalculator';
import { C_BG, C_SURFACE, C_INK, C_INK_SOFT, C_LINE, C_ACCENT, hex8 } from '../ui/Theme';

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
  @State week: number = 1;
  @State startPeriod: number = 1;
  @State endPeriod: number = 2;
  @State colorIndex: number = 0;
  @State repeatCount: number = 1;
  @State maxWeeks: number = 20;
  @State ready: boolean = false;

  aboutToAppear(): void {
    const raw: object | undefined = router.getParams();
    const p: EditorParams = raw ? raw as EditorParams : { id: 0, week: 1, day: 1, period: 1 };
    const currentWeek: number = calculateCurrentWeek(courseStore.settings.startDate, courseStore.settings.maxWeeks);
    this.maxWeeks = courseStore.settings.maxWeeks;
    this.week = p.week > 0 ? p.week : currentWeek;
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
        this.week = found.weekNumber;
        this.startPeriod = found.startPeriod;
        this.endPeriod = found.endPeriod;
        const idx: number = COURSE_PALETTE.indexOf(found.color);
        this.colorIndex = idx >= 0 ? idx : 0;
      }
    }
    this.ready = true;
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
    const color: number = COURSE_PALETTE[this.colorIndex % COURSE_PALETTE.length];
    const groupId: string = `g_${Date.now()}_${Math.floor(Math.random() * 10000)}`;
    const count: number = this.editingId > 0 ? 1 : Math.min(Math.max(this.repeatCount, 1), 20);

    for (let i: number = 0; i < count; i++) {
      const w: number = Math.min(this.week + i, this.maxWeeks);
      const item: CourseItem = {
        id: 0,
        name: this.name.trim(),
        teacher: this.teacher.trim(),
        classroom: this.classroom.trim(),
        dayOfWeek: this.day,
        weekNumber: w,
        startPeriod: this.startPeriod,
        endPeriod: this.endPeriod,
        color: color,
        groupId: this.editingId > 0 ? groupId : groupId,
        scheduleId: 1
      };
      if (this.editingId > 0 && i === 0) {
        item.id = this.editingId;
        await courseStore.update(item);
      } else {
        await courseStore.add(item);
      }
    }
    promptAction.showToast({ message: this.editingId > 0 ? '已更新' : '已添加' });
    router.back();
  }

  private async remove(): Promise<void> {
    if (this.editingId > 0) {
      await courseStore.remove(this.editingId);
      promptAction.showToast({ message: '已删除' });
      router.back();
    }
  }

  @Builder
  field(label: string, value: string, onChange: (v: string) => void, placeholder: string) {
    Row() {
      Text(label)
        .fontSize(14)
        .fontColor(C_INK)
        .width(70)
      TextInput({ text: value, placeholder: placeholder })
        .fontSize(14)
        .fontColor(C_INK)
        .backgroundColor(Color.Transparent)
        .layoutWeight(1)
        .onChange((v: string) => onChange(v))
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .backgroundColor(C_SURFACE)
    .border({ width: { bottom: 1 }, color: C_LINE })
  }

  build() {
    Column() {
      Row() {
        Text('‹')
          .fontSize(28)
          .fontColor(C_INK)
          .width(44)
          .onClick(() => router.back())
        Text(this.editingId > 0 ? '编辑课程' : '添加课程')
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor(C_INK)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        Text('')
          .width(44)
      }
      .width('100%')
      .height(52)
      .backgroundColor(C_SURFACE)
      .alignItems(VerticalAlign.Center)

      Scroll() {
        Column() {
          this.field('课程名称', this.name, (v: string) => { this.name = v; }, '如：高等数学')
          this.field('教师', this.teacher, (v: string) => { this.teacher = v; }, '可选')
          this.field('教室', this.classroom, (v: string) => { this.classroom = v; }, '可选')

          Text('星期')
            .fontSize(13)
            .fontColor(C_INK_SOFT)
            .width('100%')
            .padding({ left: 16, top: 18, bottom: 8 })
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(WEEK_LABELS, (label: string, idx: number) => {
              Text(label.replace('周', ''))
                .fontSize(13)
                .fontColor(this.day === idx + 1 ? C_SURFACE : C_INK)
                .padding({ left: 14, right: 14, top: 7, bottom: 7 })
                .margin({ right: 6, bottom: 6 })
                .backgroundColor(this.day === idx + 1 ? C_ACCENT : C_SURFACE)
                .borderRadius(6)
                .onClick(() => { this.day = idx + 1; })
            }, (label: string) => label)
          }
          .width('100%')
          .padding({ left: 16, right: 16 })

          Row() {
            Text('周次')
              .fontSize(14)
              .fontColor(C_INK)
              .width(70)
            Text(`第${chineseNumber(this.week)}周`)
              .fontSize(14)
              .fontColor(C_INK)
              .layoutWeight(1)
            Button('−')
              .fontSize(16)
              .width(32)
              .height(32)
              .backgroundColor(C_SURFACE)
              .fontColor(C_INK)
              .onClick(() => { this.week = Math.max(1, this.week - 1); })
            Button('+')
              .fontSize(16)
              .width(32)
              .height(32)
              .margin({ left: 8 })
              .backgroundColor(C_SURFACE)
              .fontColor(C_INK)
              .onClick(() => { this.week = Math.min(this.maxWeeks, this.week + 1); })
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 16, bottom: 12 })
          .backgroundColor(C_SURFACE)
          .border({ width: { bottom: 1 }, color: C_LINE })

          if (this.editingId === 0) {
            Row() {
              Text('连续周数')
                .fontSize(14)
                .fontColor(C_INK)
                .width(90)
              Slider({
                value: this.repeatCount,
                min: 1,
                max: 20,
                step: 1,
                style: SliderStyle.OutSet
              })
                .layoutWeight(1)
                .onChange((v: number, mode: SliderChangeMode) => {
                  if (mode === SliderChangeMode.End) {
                    this.repeatCount = Math.round(v);
                  } else {
                    this.repeatCount = Math.round(v);
                  }
                })
              Text(`${this.repeatCount}周`)
                .fontSize(13)
                .fontColor(C_INK_SOFT)
                .width(42)
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .backgroundColor(C_SURFACE)
            .border({ width: { bottom: 1 }, color: C_LINE })
          }

          Row() {
            Text('节次')
              .fontSize(14)
              .fontColor(C_INK)
              .width(70)
            TextInput({ text: `${this.startPeriod}` })
              .fontSize(14)
              .width(60)
              .backgroundColor(C_BG)
              .type(InputType.Number)
              .onChange((v: string) => { this.startPeriod = Math.min(10, Math.max(1, Number(v) || 1)); })
            Text('至')
              .fontSize(13)
              .fontColor(C_INK_SOFT)
              .margin({ left: 10, right: 10 })
            TextInput({ text: `${this.endPeriod}` })
              .fontSize(14)
              .width(60)
              .backgroundColor(C_BG)
              .type(InputType.Number)
              .onChange((v: string) => { this.endPeriod = Math.min(10, Math.max(1, Number(v) || 2)); })
            Text(timeRangeText(this.startPeriod, this.endPeriod))
              .fontSize(12)
              .fontColor(C_INK_SOFT)
              .margin({ left: 12 })
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 12, bottom: 12 })
          .backgroundColor(C_SURFACE)
          .border({ width: { bottom: 1 }, color: C_LINE })

          Text('颜色')
            .fontSize(13)
            .fontColor(C_INK_SOFT)
            .width('100%')
            .padding({ left: 16, top: 18, bottom: 8 })
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(COURSE_PALETTE, (color: number, idx: number) => {
              Stack() {
                Circle()
                  .width(30)
                  .height(30)
                  .fill(hex8(color))
                if (this.colorIndex === idx) {
                  Circle()
                    .width(16)
                    .height(16)
                    .fill(Color.White)
                }
              }
              .width(34)
              .height(34)
              .margin({ right: 8, bottom: 8 })
              .onClick(() => { this.colorIndex = idx; })
            }, (color: number) => color.toString())
          }
          .width('100%')
          .padding({ left: 16, right: 16 })

          if (this.editingId > 0) {
            Button('删除课程')
              .width('calc(100% - 32px)')
              .height(42)
              .margin({ top: 20, bottom: 20 })
              .backgroundColor('#FFFFF1EF')
              .fontColor('#FFC0392B')
              .borderRadius(8)
              .onClick(() => this.remove())
          }
        }
        .width('100%')
        .padding({ bottom: 90 })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollable(ScrollDirection.Vertical)

      Button('保存')
        .width('calc(100% - 32px)')
        .height(46)
        .backgroundColor(C_ACCENT)
        .fontColor(C_SURFACE)
        .fontSize(16)
        .borderRadius(10)
        .margin({ bottom: 20 })
        .onClick(() => this.save())
    }
    .width('100%')
    .height('100%')
    .backgroundColor(C_BG)
  }
}
