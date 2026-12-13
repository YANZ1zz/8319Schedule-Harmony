import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import picker from '@ohos.file.picker';
import fileIo from '@ohos.file.fs';
import buffer from '@ohos.buffer';
import { courseStore } from '../model/Store';
import {
  Exam, Score, TrainingPlan, ParseOutput,
  parseExams, parseScores, parseTrainingPlans, isPublicElective, formatExamTime
} from '../model/OtherInfo';
import { C_BG, C_SURFACE, C_INK, C_INK_SOFT, C_LINE, C_ACCENT, C_ACCENT_SOFT } from '../ui/Theme';

/** 考试 / 成绩 / 培养方案 —— 强智教务 HTML 导入与本地展示 */
@Entry
@Component
struct OtherInfoPage {
  @State tab: number = 0;
  @State showImport: boolean = false;
  @State inputText: string = '';
  @State message: string = '';

  @State exams: Exam[] = [];
  @State scores: Score[] = [];
  @State plans: TrainingPlan[] = [];

  aboutToAppear(): void {
    this.refresh();
  }

  onPageShow(): void {
    this.refresh();
  }

  private refresh(): void {
    this.exams = courseStore.exams.slice();
    this.scores = courseStore.scores.slice();
    this.plans = courseStore.plans.slice();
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
        this.inputText = buffer.from(buf).toString('utf-8');
        promptAction.showToast({ message: '文件已读取，点击「解析」继续' });
      } finally {
        fileIo.closeSync(file);
      }
    } catch (e) {
      promptAction.showToast({ message: '读取文件失败' });
    }
  }

  private async doImport(): Promise<void> {
    const text: string = this.inputText.trim();
    if (text.length === 0) {
      promptAction.showToast({ message: '请先粘贴 HTML 或选择文件' });
      return;
    }
    if (this.tab === 0) {
      const out: ParseOutput<Exam> = parseExams(text, '');
      this.message = out.message;
      if (out.items.length > 0) {
        await courseStore.importExams(out.items);
        this.refresh();
        promptAction.showToast({ message: out.message });
        this.showImport = false;
        this.inputText = '';
      } else {
        promptAction.showToast({ message: out.message });
      }
    } else if (this.tab === 1) {
      const out: ParseOutput<Score> = parseScores(text);
      this.message = out.message;
      if (out.items.length > 0) {
        await courseStore.importScores(out.items);
        this.refresh();
        promptAction.showToast({ message: out.message });
        this.showImport = false;
        this.inputText = '';
      } else {
        promptAction.showToast({ message: out.message });
      }
    } else {
      const out: ParseOutput<TrainingPlan> = parseTrainingPlans(text);
      this.message = out.message;
      if (out.items.length > 0) {
        await courseStore.importPlans(out.items);
        this.refresh();
        promptAction.showToast({ message: out.message });
        this.showImport = false;
        this.inputText = '';
      } else {
        promptAction.showToast({ message: out.message });
      }
    }
  }

  @Builder
  importPanel() {
    Column() {
      Row() {
        Text('导入' + (this.tab === 0 ? '考试安排' : this.tab === 1 ? '成绩' : '培养方案'))
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor(C_INK)
        Blank()
        Text('✕')
          .fontSize(20)
          .fontColor(C_INK_SOFT)
          .onClick(() => { this.showImport = false; })
      }
      .width('100%')
      .padding({ top: 14, bottom: 12 })

      Text('从教务系统对应页面复制整张表格 HTML，粘贴到下方或选择 .html 文件。解析全程在本地完成，不上传任何数据。')
        .fontSize(12)
        .fontColor(C_INK_SOFT)
        .lineHeight(18)
        .width('100%')

      TextArea({ text: this.inputText, placeholder: '在此粘贴 HTML 表格…' })
        .fontSize(12)
        .fontColor(C_INK)
        .backgroundColor(C_SURFACE)
        .width('100%')
        .height(160)
        .margin({ top: 10 })
        .borderRadius(10)
        .onChange((v: string) => { this.inputText = v; })

      if (this.message.length > 0) {
        Text(this.message)
          .fontSize(12)
          .fontColor(C_ACCENT)
          .margin({ top: 8 })
      }

      Row() {
        Button('选择文件')
          .fontSize(14)
          .backgroundColor(C_ACCENT_SOFT)
          .fontColor(C_INK)
          .margin({ right: 10 })
          .onClick(() => this.pickFile())
        Button('解析并导入')
          .fontSize(14)
          .backgroundColor(C_ACCENT)
          .onClick(() => this.doImport())
      }
      .width('100%')
      .margin({ top: 14, bottom: 16 })
    }
    .width('100%')
    .padding({ left: 18, right: 18 })
    .backgroundColor(C_SURFACE)
    .borderRadius({ topLeft: 16, topRight: 16 })
  }

  @Builder
  examList() {
    Column() {
      if (this.exams.length === 0) {
        Blank().height(60)
        Text('暂无考试安排').fontSize(15).fontColor(C_INK_SOFT)
        Text('点击右上角「导入」从教务系统导入').fontSize(12).fontColor(C_INK_SOFT).margin({ top: 8 })
      } else {
        ForEach(this.exams, (e: Exam) => {
          Column() {
            Row() {
              Text(e.courseName).fontSize(16).fontWeight(FontWeight.Medium).fontColor(C_INK)
              Blank()
              Text(e.examTimeRaw).fontSize(12).fontColor(C_INK_SOFT)
            }
            .width('100%')
            Row() {
              Text(`考场 ${e.examRoom || '--'}`).fontSize(12).fontColor(C_INK_SOFT)
              Text(`  座位 ${e.seatNumber || '--'}`).fontSize(12).fontColor(C_INK_SOFT)
              Text(`  监考 ${e.invigilator || '--'}`).fontSize(12).fontColor(C_INK_SOFT)
            }
            .width('100%')
            .margin({ top: 6 })
            if (e.remark.length > 0) {
              Text(e.remark).fontSize(11).fontColor(C_INK_SOFT).width('100%').margin({ top: 4 })
            }
          }
          .width('100%')
          .padding(14)
          .margin({ bottom: 10 })
          .backgroundColor(C_SURFACE)
          .borderRadius(12)
        }, (e: Exam) => e.id.toString())
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 16 })
  }

  @Builder
  scoreList() {
    Column() {
      if (this.scores.length === 0) {
        Blank().height(60)
        Text('暂无成绩数据').fontSize(15).fontColor(C_INK_SOFT)
        Text('点击右上角「导入」从教务系统导入').fontSize(12).fontColor(C_INK_SOFT).margin({ top: 8 })
      } else {
        ForEach(this.scores, (s: Score) => {
          Row() {
            Column() {
              Text(s.courseName).fontSize(15).fontWeight(FontWeight.Medium).fontColor(C_INK)
              Text(`${s.semester}  ${s.courseCode}  ${s.credit}学分`)
                .fontSize(11).fontColor(C_INK_SOFT).margin({ top: 4 })
              if (isPublicElective(s)) {
                Text('公选课').fontSize(10).fontColor(C_ACCENT).margin({ top: 2 })
              }
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            Column() {
              Text(s.score || '--').fontSize(18).fontWeight(FontWeight.Bold).fontColor(C_ACCENT)
              Text(`绩点 ${s.gradePoint || '--'}`).fontSize(11).fontColor(C_INK_SOFT).margin({ top: 2 })
            }
            .alignItems(HorizontalAlign.End)
          }
          .width('100%')
          .padding(14)
          .margin({ bottom: 10 })
          .backgroundColor(C_SURFACE)
          .borderRadius(12)
        }, (s: Score) => s.id.toString())
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 16 })
  }

  @Builder
  planList() {
    Column() {
      if (this.plans.length === 0) {
        Blank().height(60)
        Text('暂无培养方案').fontSize(15).fontColor(C_INK_SOFT)
        Text('点击右上角「导入」从教务系统导入').fontSize(12).fontColor(C_INK_SOFT).margin({ top: 8 })
      } else {
        ForEach(this.plans, (p: TrainingPlan) => {
          Column() {
            Row() {
              Text(p.courseName).fontSize(15).fontWeight(FontWeight.Medium).fontColor(C_INK)
              Blank()
              Text(`${p.credit}学分 / ${p.totalHours}学时`).fontSize(12).fontColor(C_ACCENT)
            }
            .width('100%')
            Text(`${p.semester}  ${p.courseCode}  ${p.department}`)
              .fontSize(11).fontColor(C_INK_SOFT).width('100%').margin({ top: 5 })
            Text(`${p.courseNature}  ${p.courseAttribute}  ${p.assessmentType}`)
              .fontSize(11).fontColor(C_INK_SOFT).width('100%').margin({ top: 3 })
          }
          .width('100%')
          .padding(14)
          .margin({ bottom: 10 })
          .backgroundColor(C_SURFACE)
          .borderRadius(12)
        }, (p: TrainingPlan) => p.id.toString())
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 16 })
  }

  build() {
    Stack() {
      Column() {
        Row() {
          Text('‹')
            .fontSize(30)
            .fontColor(C_INK)
            .width(40)
            .onClick(() => router.back())
          Text('学习信息')
            .fontSize(20)
            .fontWeight(FontWeight.Medium)
            .fontColor(C_INK)
          Blank()
          Text('导入')
            .fontSize(15)
            .fontColor(C_ACCENT)
            .padding({ left: 12, right: 4 })
            .onClick(() => { this.message = ''; this.showImport = true; })
        }
        .width('100%')
        .height(56)
        .padding({ left: 12, right: 16 })
        .backgroundColor(C_SURFACE)

        Tabs({ index: this.tab }) {
          TabContent() {
            Scroll() { this.examList() }.width('100%').height('100%')
          }
          .tabBar('考试')
          TabContent() {
            Scroll() { this.scoreList() }.width('100%').height('100%')
          }
          .tabBar('成绩')
          TabContent() {
            Scroll() { this.planList() }.width('100%').height('100%')
          }
          .tabBar('培养方案')
        }
        .width('100%')
        .layoutWeight(1)
        .barBackgroundColor(C_SURFACE)
        .barPosition(BarPosition.Start)
        .onChange((idx: number) => { this.tab = idx; this.message = ''; })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(C_BG)

      if (this.showImport) {
        Column() {
          Row()
            .width('100%')
            .height('100%')
            .backgroundColor('#66000000')
            .onClick(() => { this.showImport = false; })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.End)

        Column() {
          this.importPanel()
        }
        .width('100%')
        .position({ x: 0, y: 'calc(100% - 340px)' })
      }
    }
    .width('100%')
    .height('100%')
  }
}
