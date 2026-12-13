import { CourseItem, timeRangeText } from '../model/Course';
import { C_INK, C_INK_SOFT, hex8, tintWhite } from '../ui/Theme';

/** 课表格子里的课程卡片 —— 对应 Kotlin ui/components/CourseCard.kt */
@Component
export struct CourseCardView {
  @Prop course: CourseItem;
  onTap: (course: CourseItem) => void = () => {};

  build() {
    Column() {
      Row() {
        Text(this.course.name)
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(C_INK)
          .maxLines(3)
          .ellipsisMode(EllipsisMode.END)
          .lineHeight(15)
      }
      .width('100%')

      if (this.course.classroom.length > 0) {
        Text(this.course.classroom)
          .fontSize(10)
          .fontColor(C_INK_SOFT)
          .maxLines(1)
          .margin({ top: 2 })
      }
      if (this.course.teacher.length > 0) {
        Text(this.course.teacher)
          .fontSize(10)
          .fontColor(C_INK_SOFT)
          .maxLines(1)
          .margin({ top: 1 })
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 5, right: 3, top: 4, bottom: 3 })
    .backgroundColor(hex8(tintWhite(this.course.color, 0.12)))
    .border({ width: { left: 3 }, color: hex8(this.course.color) })
    .onClick(() => this.onTap(this.course))
  }
}
