# 协作规范（Contributing）

本项目按「轻量版 Git Flow + Conventional Commits」协作。规范的目的不是管人，是让版本可追溯、CI 可自动化、出问题能快速定位。单人/小团队可裁剪，但**红线不可破**。

## 1. 分支模型（轻量版 Git Flow）

保留两条长期分支，短期分支用完即删：

| 分支 | 用途 | 说明 |
|---|---|---|
| `main` | 生产/可上架版本 | **禁止直接 push**，只接受来自 `release/*` / `hotfix/*` 的合并 |
| `develop` | 日常开发集成 | 功能分支合并到这里 |

短期分支（从 `develop` 拉，合回 `develop`）：

| 前缀 | 用途 | 示例 |
|---|---|---|
| `feature/` | 新功能 | `feature/share-code-v3` |
| `bugfix/` | 非紧急 bug | `bugfix/import-week-range` |
| `hotfix/` | 线上紧急修复（从 `main` 拉） | `hotfix/v1.0.1-crash-on-launch` |
| `release/` | 发版准备，只改版本号/文档 | `release/v1.0.0` |
| `chore/` | 构建/依赖/工具变更 | `chore/add-pako` |

> 单人开发可只保留 `main` + `feature/*`，但合并进 `main` 的提交仍须符合下面第 2、3 节。

## 2. 分支命名

格式：`<类型>/<语义化描述>`，可带版本号或工单号。

- ✅ `feature/exam-score-import`、`hotfix/v1.0.1-calendar-crash`
- ❌ `feature/aaa`、`test`、`new1`

## 3. Commit Message（Conventional Commits）

格式：`<type>(<scope可选>): <subject>`

| type | 含义 |
|---|---|
| `feat` | 新功能 |
| `fix` | 修 bug |
| `docs` | 文档 |
| `style` | 格式（不影响逻辑） |
| `refactor` | 重构 |
| `perf` | 性能优化 |
| `test` | 测试 |
| `chore` | 构建/工具/依赖 |

规则：
- subject 用祈使句、首字母小写、句尾无句号、不超过 50 字符
- 一个提交只解决一类问题，单次提交建议不超过 300 行
- 提交前必须本地构建通过（`hvigor assembleHap`）

示例：
```
feat(share): 实现 SCD v3 分享码编解码
fix(import): 修复单双周解析塌陷为连续周
docs: 补充上架合规清单
```

仓库已配置 `.githooks/commit-msg`，不合规的 message 会被直接拒绝。启用一次：
```bash
git config core.hooksPath .githooks
```

## 4. 合并与 Code Review

- 合并进 `main` 必须通过 PR，至少自审一遍 checklist；多人协作时至少 1 名 reviewer
- PR 描述使用 `.github/PULL_REQUEST_TEMPLATE.md`
- 合并前 CI 门禁：`assembleHap` 构建成功（后续接入静态检查与单测）

## 5. Tag / 版本

遵循语义化版本 `MAJOR.MINOR.PATCH`：
- MAJOR：不兼容变更
- MINOR：向下兼容的新功能
- PATCH：向下兼容的修复

发版打带注释的 tag：
```bash
git tag -a v1.0.0 -m "Release v1.0.0: 首个可上架版本"
git push origin v1.0.0
```

## 6. 安全与开源合规红线

- **禁止提交**：签名证书（`.p12`/`.cer`/`.p7b`/profile）、Cookie、抓包数据、`local.properties`（含本机 SDK 路径）
- 本项目 GPL-3.0，衍生作品必须保留 `LICENSE` 与 `NOTICE` 的原始署名和仓库链接，不得移除
- 提交前确认没有把用户隐私数据写死进代码

---

> 本规范裁剪自「一线大厂的 Git 规范」（苏三说技术）：轻量版 Git Flow、Conventional Commits、分支保护、CI 门禁、语义化 Tag。小项目去掉了 release 分支（用 tag 代替）和强制双 reviewer。
