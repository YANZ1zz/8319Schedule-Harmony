# 江理课程表 · 鸿蒙版

江西理工大学课程表的 HarmonyOS 原生客户端，基于 Android 版 [8319Schedule](https://github.com/feng114514-int/8319Schedule) 复刻。

当前版本为 **V3.1（视觉对齐版）**：在 V3（课表分享码 SCD v3、考试 / 成绩 / 培养方案、桌面卡片）基础上，将主界面**视觉与交互精确对齐 Android 原版**——Studio 调色板、顶部日期与描边胶囊、每日诗句横幅、方角课程卡片、液态玻璃悬浮底部导航。全部功能均在本机完成解析与存储，不上传数据、不使用 Cookie 或抓包信息。

## 视觉对齐说明（V3.1）

主界面按 Android 版 `ScheduleScreen` / `MainActivity` / `StudioPalette` 逐项复刻：

| 视觉元素 | Android 原版 | 鸿蒙版实现 |
|---|---|---|
| 调色板 | StudioPalette.WARM（accent `#E54728`、paper `#F8F4EF`、card `#FEFBF8`） | `ui/Theme.ets` 精确对齐 |
| 顶部标题 | `M月d日 · 周X` + 描边胶囊「第 N 周 ▾」/「+ 添加」 | `headerView()` |
| 每日诗句 | `DailyQuote` 570 条，按天固定 | `model/DailyQuote.ets`（561 条）+ `quoteBanner()` |
| 课表网格 | 5 大节 × 7 天，方角、今日列高亮、`base` 10% 叠 card 卡片 | `scheduleView()` + `CourseCardView` |
| 底部导航 | 液态玻璃胶囊 + 滑动液滴，课表/学习通/我的 | `liquidNav()`（悬浮 Stack + 位移动画） |

学习通 tab 为合规占位页：涉及第三方账号 Cookie 与授权的功能不纳入本版本，改为说明与教务 HTML 导入引导。

## 技术栈

- DevEco Studio 26.0.1 / HarmonyOS API 26
- ArkTS + ArkUI（Stage 模型）
- `@ohos.data.preferences` 本地持久化（课程 / 设置 / 考试 / 成绩 / 培养方案）
- `pako`（GZIP）+ 手写魔改 Base85 / CRC32 —— 分享码 SCD v3
- `FormExtensionAbility` 桌面课表卡片
- hvigor 构建，产物为未签名 HAP

## 构建

```bash
# 需先配置 DevEco SDK（local.properties 的 sdk.dir）
hvigorw --mode module -p module=entry@default -p product=default assembleHap
```

产物：`entry/build/default/outputs/default/entry-default-unsigned.hap`

上架前需要在 DevEco Studio 中配置签名证书（File > Project Structure > Signing Configs），并使用 `release` 构建打包 `.app`。

## 功能对照（Android → HarmonyOS）

| Android | HarmonyOS V1 | 状态 |
|---|---|---|
| Compose 课表网格 | ArkUI 5×7 课表网格 | ✅ |
| 课程增删改 | CourseEditor 页面 | ✅ |
| Room 课程表 | Preferences JSON | ✅ |
| DataStore 设置 | Preferences JSON | ✅ |
| WeekCalculator | ArkTS 移植 | ✅ |
| 教务 HTML 导入（Jsoup） | 正则解析（`TimetableParser.ets`），支持单双周与多段课程 | ✅ |
| 纯文本课表导入 | `parsePlainText` | ✅ |
| 课程冲突检测 | `ConflictDetector.ets` + 导入预览提示 | ✅ |
| 教务 HTML 导入（Jsoup） | 正则解析（`ExamParser`/`ScoreParser`/`TrainingPlanParser`） | ✅ |
| 考试 / 成绩 / 培养方案列表 | `OtherInfoPage` 三标签页 + 本地存储 | ✅ |
| 课表分享码（SCD v3） | `ShareCodec.ets`：GZIP + 魔改 Base85 + CRC32，与安卓字节级互通 | ✅ |
| 桌面小部件 / 卡片 | `EntryFormAbility` 2×2「今日课表」卡片 | ✅ |
| AI 聊天 / 视觉导入 | — | 暂不实现（个人开发者算法备案限制） |
| 超星登录抓取 | — | 暂不实现（Cookie/资质风险） |

## 分享码兼容性说明

SCD v3 分享码与 Android 版字节级互通：GZIP 压缩 → 魔改 Base85（自定义字符表）→ CRC32 校验，JSON 字段顺序与默认值省略策略与 `kotlinx.serialization` 对齐。安卓端生成的 `SCD:3:...` 分享码可直接在本 App「更多 → 课表分享码 → 导入分享」中粘贴导入，反之亦然。

## 协作规范

分支模型、Commit Message、PR 与 Tag 规范见 [CONTRIBUTING.md](CONTRIBUTING.md)（轻量版 Git Flow + Conventional Commits，裁剪自「一线大厂的 Git 规范」）。仓库已配置 commit-msg 与 pre-push 钩子（安全红线检查），克隆后执行：

```bash
git config core.hooksPath .githooks
```

## 许可证与署名

本项目以 **GNU GPL v3.0**（`GPL-3.0-only`）发布。

- 原始仓库：https://github.com/feng114514-int/8319Schedule
- 衍生作品对外分发时，必须保留 `NOTICE` 中的版权与来源说明，并明确标注基于「江理课程表 (8319Schedule)」，附上原始仓库链接。
- 不得移除或遮挡上述署名信息。

详见 [LICENSE](LICENSE) 与 [NOTICE](NOTICE)。
