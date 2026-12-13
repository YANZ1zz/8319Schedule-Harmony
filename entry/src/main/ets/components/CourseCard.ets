import { CourseItem } from '../model/Course';
import { C_INK, C_INK_SOFT, hex8, overlayOnCard, FONT_REGULAR } from '../ui/Theme';

/**
 * 课表格子里的课程卡片 —— 精确对应 Kotlin ui/components/CourseCard.kt
 * 方角 + base 10% 叠在 card 上的浅底 + 1px base 55% 边框 + 左侧 3px 实色竖条
 */
@Component
export struct CourseCardView {
  @Prop course: CourseItem;
  onTap: (course: CourseItem) => void = () => {};

  /** base 颜色但 alpha = 55%（对应 base.copy(alpha = 0.55f)） */
  private cardBorder(): string {
    const rgb: number = this.course.color & 0x00FFFFFF;
    return hex8(((0x8C << 24) | rgb) >>> 0);
  }

  build() {
    Row() {
      // 左侧课程色竖条（3dp 实色）
      Column()
        .width(3)
        .height('100%')
        .backgroundColor(hex8(this.course.color))

      Column() {
        Text(this.course.name)
          .fontFamily(FONT_REGULAR)
          .fontSize(12)
          .lineHeight(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(C_INK)
          .maxLines(3)
          .ellipsisMode(EllipsisMode.END)
        if (this.course.classroom.length > 0) {
          Text(this.course.classroom)
            .fontFamily(FONT_REGULAR)
            .fontSize(9.5)
            .lineHeight(12)
            .fontColor(C_INK_SOFT)
            .maxLines(1)
            .margin({ top: 3 })
        }
        if (this.course.teacher.length > 0) {
          Text(this.course.teacher)
            .fontFamily(FONT_REGULAR)
            .fontSize(9.5)
            .lineHeight(12)
            .fontColor(C_INK_SOFT)
            .maxLines(2)
            .margin({ top: 1 })
        }
      }
      .height('100%')
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 6, right: 6, top: 5, bottom: 5 })
    }
    .width('100%')
    .height('100%')
    // base 10% 叠在 card 上（compositeOver StudioCard）
    .backgroundColor(overlayOnCard(this.course.color, 0.10))
    // 1px base 55% 边框
    .border({ width: 1, color: this.cardBorder() })
    .onClick(() => this.onTap(this.course))
  }
}
