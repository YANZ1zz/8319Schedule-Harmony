# 江理课程表 · 鸿蒙版

江西理工大学课程表的 HarmonyOS 原生客户端，使用 ArkTS + ArkUI 开发，运行于 HarmonyOS NEXT。课程、设置、考试、成绩等数据均在本机完成解析与存储，不上传数据，不使用 Cookie 或抓包信息。

## 功能

- **课表**：按周查看课程，支持单双周与多段课程，今日高亮
- **课程管理**：添加、编辑、删除课程，自动检测时间冲突
- **课表导入**：从教务 HTML 或纯文本导入课表，导入前可预览
- **分享码**：导出课表分享码，也可导入他人分享的课表
- **其他信息**：考试安排、成绩查询、培养方案
- **桌面卡片**：2×2「今日课表」小组件
- **通知**：上课提醒、每日课表摘要、上课实时通知、系统日程提醒
- **界面设置**：主题色、节次时间、学期日期等可自定义

## 技术栈

- DevEco Studio 26.0.1 / HarmonyOS API 26
- ArkTS + ArkUI（Stage 模型）
- `@ohos.data.preferences` 本地持久化
- `FormExtensionAbility` 桌面课表卡片
- hvigor 构建，产物为未签名 HAP

## 构建

```bash
# 需先配置 DevEco SDK（local.properties 的 sdk.dir）
hvigorw --mode module -p module=entry@default -p product=default assembleHap
```

产物：`entry/build/default/outputs/default/entry-default-unsigned.hap`

上架前需要在 DevEco Studio 中配置签名证书（File > Project Structure > Signing Configs），并使用 `release` 构建打包 `.app`。

## 协作规范

分支模型、Commit Message、PR 与 Tag 规范见 [CONTRIBUTING.md](CONTRIBUTING.md)。仓库已配置 commit-msg 与 pre-push 钩子，克隆后执行：

```bash
git config core.hooksPath .githooks
```

## 许可证与署名

本项目以 **GNU GPL v3.0**（`GPL-3.0-only`）发布。

- 原始项目：江理课程表 (8319Schedule) — https://github.com/feng114514-int/8319Schedule
- 对外分发时须保留 `NOTICE` 中的版权与来源说明，并附上原始项目链接。

详见 [LICENSE](LICENSE) 与 [NOTICE](NOTICE)。
