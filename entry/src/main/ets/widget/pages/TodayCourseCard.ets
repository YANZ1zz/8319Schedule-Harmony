@Entry
@Component
struct TodayCourseCard {
  @LocalStorageProp('title') title: string = '今日课表';
  @LocalStorageProp('course') course: string = '打开 App 导入课表';
  @LocalStorageProp('time') time: string = '';
  @LocalStorageProp('room') room: string = '';

  build() {
    Column() {
      Row() {
        Text('📅')
          .fontSize(16)
        Text(this.title)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FF7E766F')
          .margin({ left: 6 })
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: 12 })

      Text(this.course)
        .fontSize(19)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FF281E17')
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
        .padding({ left: 14, right: 14, top: 10 })

      Row() {
        if (this.time.length > 0) {
          Text(this.time)
            .fontSize(12)
            .fontColor('#FFB5533B')
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .backgroundColor('#FFF3E4DE')
            .borderRadius(6)
        }
        if (this.room.length > 0) {
          Text(this.room)
            .fontSize(12)
            .fontColor('#FF7E766F')
            .margin({ left: 8 })
        }
      }
      .width('100%')
      .padding({ left: 14, right: 14, bottom: 12, top: 6 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FFFFFFFF')
    .borderRadius(12)
  }
}
