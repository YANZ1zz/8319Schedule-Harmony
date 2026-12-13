import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import picker from '@ohos.file.picker';
import fileIo from '@ohos.file.fs';
import buffer from '@ohos.buffer';
import { courseStore } from '../model/Store';
import { CourseItem } from '../model/Course';
import { parseHtml, parsePlainText, ScheduleParseResult } from '../model/TimetableParser';
import { detectConflicts, ConflictInfo, formatConflictsBrief } from '../model/ConflictDetector';
import { C_BG, C_SURFACE, C_INK, C_INK_SOFT, C_LINE, C_ACCENT, C_ACCENT_SOFT } from '../ui/Theme';

const WEEK_NAMES: string[] = ['一', '二', '三', '四', '五', '六', '日'];

@Entry
@Component
struct ImportPage {
  @State inputText: string = '';
  @State result: ScheduleParseResult | null = null;
  @State conflicts: ConflictInfo[] = [];
  @State busy: boolean = false;

  private previewCount(): number {
    return this.result ? this.result.courses.length : 0;
  }

  private previewLines(): string[] {
    if (!this.result) {
      return [];
    }
    const lines: string[] = [];
    const limit: number = Math.min(this.result.courses.length, 12);
    for (let i: number = 0; i < limit; i++) {
      const c: CourseItem = this.result.courses[i];
      lines.push('周' + WEEK_NAMES[c.dayOfWeek - 1] + ' 第' + c.weekNumber + '周 第' + c.startPeriod + '-' + c.endPeriod +
        '节  ' + c.name + (c.classroom.length > 0 ? ' @' + c.classroom : ''));
    }
    if (this.result.courses.length > limit) {
      lines.push('…… 还有 ' + (this.result.courses.length - limit) + ' 条');
    }
    return lines;
  }

  private doParse(): void {
    const text: string = this.inputText.trim();
    if (text.length === 0) {
      promptAction.showToast({ message: '请先粘贴课表内容或选择 HTML 文件' });
      return;
    }
    this.busy = true;
    const looksHtml: boolean = text.indexOf('<') >= 0 && text.toLowerCase().indexOf('table') >= 0;
    const parsed: ScheduleParseResult = looksHtml ? parseHtml(text) : parsePlainText(text);
    this.result = parsed;
    if (parsed.success) {
      this.conflicts = detectConflicts(parsed.courses, courseStore.courses);
      promptAction.showToast({ message: parsed.message });
    } else {
      this.conflicts = [];
      promptAction.showToast({ message: parsed.message });
    }
    this.busy = false;
  }

  private async pickFile(): Promise<void> {
    try {
      const options: picker.DocumentSelectOptions = new picker.DocumentSelectOptions();
      options.fileSuffixFilters = ['.html', '.htm', '.txt'];
      const docPicker: picker.DocumentViewPicker = new picker.DocumentViewPicker();
      const uris: string[] = await docPicker.select(options);
      if (uris.length === 0) {
        return;
      }
      const file = fileIo.openSync(uris[0], fileIo.OpenMode.READ_ONLY);
      try {
        const stat = fileIo.statSync(file.fd);
        const buf: ArrayBuffer = new ArrayBuffer(stat.size);
        fileIo.readSync(file.fd, buf);
        const text: string = buffer.from(buf).toString('utf-8');
        this.inputText = text;
        promptAction.showToast({ message: '文件已读取，点击「解析课表」继续' });
      } finally {
        fileIo.closeSync(file);
      }
    } catch (e) {
      const err: Error = e as Error;
      promptAction.showToast({ message: '读取文件失败: ' + err.message });
    }
  }

  private async confirmImport(): Promise<void> {
    if (!this.result || !this.result.success) {
      return;
    }
    await courseStore.replaceAll(this.result.courses);
    promptAction.showToast({ message: '已导入 ' + this.result.courses.length + ' 条课程' });
    router.back();
  }

  build() {
    Column() {
      Row() {
        Text('‹')
          .fontSize(28)
          .fontColor(C_INK)
          .width(44)
          .onClick(() => router.back())
        Text('导入课表')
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
          Text('方式一：粘贴课表内容')
            .fontSize(13)
            .fontColor(C_INK_SOFT)
            .width('100%')
            .padding({ left: 16, top: 16, bottom: 8 })

          TextArea({ text: this.inputText, placeholder: '粘贴教务系统导出的 HTML，或 AI 生成的纯文本课表…' })
            .fontSize(12)
            .fontColor(C_INK)
            .width('calc(100% - 24px)')
            .height(120)
            .backgroundColor(C_SURFACE)
            .borderRadius(10)
            .onChange((v: string) => { this.inputText = v; })

          Row() {
            Button('选择 HTML / 文本文件')
              .fontSize(13)
              .height(36)
              .backgroundColor(C_ACCENT_SOFT)
              .fontColor(C_ACCENT)
              .borderRadius(8)
              .onClick(() => this.pickFile())
            Blank()
            Button(this.busy ? '解析中…' : '解析课表')
              .fontSize(13)
              .height(36)
              .backgroundColor(C_ACCENT)
              .fontColor(C_SURFACE)
              .borderRadius(8)
              .onClick(() => this.doParse())
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 12 })

          Text('说明：解析完全在本机完成，不上传任何数据；不会使用 Cookie 或抓包信息。')
            .fontSize(11)
            .fontColor(C_INK_SOFT)
            .width('100%')
            .padding({ left: 16, right: 16, top: 10 })

          if (this.result) {
            Column() {
              Row() {
                Text(this.result.success ? '解析成功' : '解析失败')
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.result.success ? C_ACCENT : '#FFC0392B')
                Blank()
                Text(this.result.message)
                  .fontSize(11)
                  .fontColor(C_INK_SOFT)
              }
              .width('100%')

              if (this.result.semesterInfo.length > 0) {
                Text(this.result.semesterInfo)
                  .fontSize(11)
                  .fontColor(C_INK_SOFT)
                  .width('100%')
                  .margin({ top: 4 })
              }

              if (this.result.success) {
                Text('预览（前 12 条）')
                  .fontSize(12)
                  .fontColor(C_INK_SOFT)
                  .width('100%')
                  .margin({ top: 12, bottom: 6 })

                ForEach(this.previewLines(), (line: string, idx: number) => {
                  Text(line)
                    .fontSize(11)
                    .fontColor(C_INK)
                    .width('100%')
                    .padding({ top: 3, bottom: 3 })
                }, (line: string, idx: number) => idx.toString())

                if (this.conflicts.length > 0) {
                  Column() {
                    Text(formatConflictsBrief(this.conflicts))
                      .fontSize(11)
                      .fontColor('#FFC0392B')
                      .width('100%')
                    Text('导入将覆盖当前全部课程，冲突课程会同时保留，请自行调整。')
                      .fontSize(10)
                      .fontColor(C_INK_SOFT)
                      .width('100%')
                      .margin({ top: 4 })
                  }
                  .width('100%')
                  .padding(10)
                  .backgroundColor('#FFFFF1EF')
                  .borderRadius(8)
                  .margin({ top: 10 })
                }
              }
            }
            .width('100%')
            .padding(14)
            .backgroundColor(C_SURFACE)
            .borderRadius(12)
            .margin({ left: 12, right: 12, top: 16 })
          }
        }
        .width('100%')
        .padding({ bottom: 100 })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollable(ScrollDirection.Vertical)

      if (this.result && this.result.success) {
        Button('确认导入并覆盖当前课表')
          .width('calc(100% - 32px)')
          .height(46)
          .backgroundColor(C_ACCENT)
          .fontColor(C_SURFACE)
          .fontSize(15)
          .borderRadius(10)
          .margin({ bottom: 20 })
          .onClick(() => this.confirmImport())
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(C_BG)
  }
}
