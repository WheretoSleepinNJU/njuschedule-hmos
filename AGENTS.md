# AGENTS.md — 呢喃课表 · HarmonyOS（ArkTS 重写）

> 适用范围：本仓库全部目录。面向参与本仓库的开发者与 AI Agent。
> 项目介绍见 [README.md](README.md)，贡献流程与 AI 辅助规则见 [CONTRIBUTING.md](CONTRIBUTING.md)。

## 0. 开发前查证（T0）

修复缺陷、实现功能或调整 UI 与交互前，先查证相关 API、组件能力和事件时序。优先复用官方机制，不凭记忆猜测。

1. **先查官方文档**。通过[华为开发者知识 MCP](https://developer.huawei.com/consumer/cn/doc/start/hosknowledgemcp-0000002664603963/)（`harmonyos_developer_knowledge`）调用 `searchDocuments`，将结果中的 `parent` 组成 `names` 数组，调用 `getDocumentsById` 阅读原文。只发送公开技术问题，不上传源码、日志或签名信息。
   MCP 不可用时，用 `devecocli docs search <关键词>` 和 `devecocli docs read "<完整文档路径>"` 查阅本地文档，或访问华为官网。
2. **核对项目 SDK**。接口声明、适用版本和事件时序以本机 API 26 的 `.d.ts` 及其注释为准。
3. **按需补充**。官方文档未覆盖的问题，再查官方示例、开发者联盟问答、社区博客或同类工程。涉及产品行为时对照上游。将依据和结论写入代码注释或提交信息，仍不确定时先讨论。

项目级 Skills 位于 `.agents/skills/<名称>/SKILL.md`，按任务选读。通用示例须遵守本仓库的 V2、HDS 和隐私约定。

### 反面清单（本项目已踩过的坑）

- 凭直觉用 `@Builder` 传参做动态标题 → 参数变化不重绘；先查 Builder/状态管理文档。
- Swiper 用外部状态驱动 `.index()` 又在动画回调里改该状态 → 滑动闪动/回弹；保持 `currentIndex` 单一来源。
- 沉浸式布局到处加 `expandSafeArea` 而不查「窗口沉浸 + 避让区」文档 → 底部空白/内容被遮挡。
- 自己写手势模拟翻页 → 方向、阈值、连切都容易错；优先使用 `Swiper` 等系统组件。

## 1. 项目定位

- 用 ArkTS / ArkUI 原生重写的南京大学课程表 App「呢喃课表」，目标设备 phone / tablet / 2in1。
- 上游行为基准：[WheretoSleepinNJU/NJU-Class-Shedule-Flutter](https://github.com/WheretoSleepinNJU/NJU-Class-Shedule-Flutter)（只读参考）。
  功能范围、教务导入流程、数据模型以它为准；UI 按 HarmonyOS 规范重做，不逐像素复刻。
- `bundleName` 保持 `com.njuschedulenext.jesse`（不改包名，避免破坏升级与本地数据）。
- 仅 ArkTS 原生实现，不做 Flutter / WebView 壳。

## 2. 工具链与常用命令

HarmonyOS 26 SDK（API 26）+ DevEco Command Line Tools（`devecocli`）。`targetSdkVersion`: `26.0.0`；`compatibleSdkVersion`: `26.0.0`：

```bash
devecocli build [--build-mode release]
devecocli check arkts $(find entry/src/main/ets -name '*.ets' | tr '\n' ' ')
devecocli check lint
devecocli device list
devecocli ui screenshot --device <serial> --path /tmp/shot.png
```

- 签名材料不入库：`build-profile.json5` 的 `signingConfigs` 保持为空；本机签名放 `external-signing-config.json`（已 gitignore，示例见 `external-signing-config.example.json`），由根 `hvigorfile.ts` 条件注入。
- 提交前必须通过 build + check arkts；涉及 UI 的改动需真机验证（使用 Demo 数据）。
- 构建产物分 `default` / `dev` 两个 product，**不为分支写死不同包名**：
  - `dev`：`devecocli build --product dev`，包名 `com.njuschedulenext.jesse.dev`，应用名「呢喃课表 开发版」，可与 AppGallery 正式版共存；
  - `default`：`devecocli build --product default --build-mode release`，正式包名与应用名，仅用于发版。

## 3. UI 与代码约定

```
entry/src/main/ets/
  app/        AppContext / AppPreferences / AppState / AppStore / AppBootstrap / Appearance / ThemeAccent
  common/     常量、日期/路由工具、AppVersion、NavStackResolver
    design/   Tokens（颜色/尺寸/间距/字号/圆角）、Breakpoints
    ui/       跨功能组件（HdsSubPage / HdsTabPage / DesktopSideBar / EmptyState / Feedback /
              SettingsListItems / SheetOptions / ArrayDataSource）
  data/       Db / RdbUtil / Repository / ScheduleModel / WeekUtil / ColorPool / DemoData /
              Lecture / BackgroundImage / ShareCodec / WidgetData
  widget/     桌面小组件（2x2 / 2x4 / 4x4）
  features/   timetable / courses / import / share / lectures / settings
  pages/      Index.ets（HdsNavigation + HdsTabs + NavPathStack）
```

- 外壳使用 HDS 组件（`HdsNavigation` / `HdsTabs` / `hdsMaterial`），不自行调模糊/材质参数。
- 子页面统一使用 `HdsNavDestination` + `common/ui/HdsSubPage.hdsSubPageTitleBar()`，禁止自绘标题栏。
- 颜色走 `$r('app.color.*')` + `resources/dark`；尺寸/字号/圆角走 `Tokens.ets`，禁止硬编码。
- **状态管理只用 V2**：`@ComponentV2` / `@Local` / `@Param` / `@Event` / `@ObservedV2` / `@Trace`；
  全局状态走 `AppStore`（`AppStorageV2`），写入统一走 `AppState.setXxx`；禁止新增 V1 装饰器。
- 通用组件放 `common/ui`，业务组件放 `features/<域>`；网络与存储不直接写进页面。

## 4. 数据、隐私与合规

- [应用清单](entry/src/main/module.json5)声明网络、振动、手势检测和日历读写权限。仅在用户主动导出到系统日历时请求日历读写权限，导出 ICS 文件无需日历权限。
- 无独立账号体系、无自建服务器、无第三方 SDK/广告/统计/推送/崩溃上报。
- 课程、课表、设置与背景图默认保存在本机。分享码在本机生成和解析，分享与导出由用户主动触发。
- 教务导入使用 ArkWeb + 注入 `rawfile/import/tools/*.js`；账号密码由学校页面直接处理，应用不读取/不保存。
- 新增权限、第三方依赖、数据 schema、导入域名/方式前，先在 Issue 中讨论。
- 隐私政策由华为 AGC 托管，应用内只展示托管声明；涉及修订请直接联系维护者，不要自行修改本地文本或版本号。
- 新增开源依赖时同步 `features/settings/ThirdPartyLicenseData.ets` 与 `NOTICE`。

## 5. Git 与提交

- 分支职责（详见 [docs/branch-and-build-strategy.md](docs/branch-and-build-strategy.md)）：
  - `main`（远程 `origin/main`）**只发版**：合并 `develop` 并推送 `main` 与 `v*` tag，不直接开发；
  - `develop`（远程 `origin/develop`）为集成分支：功能/修复从 `develop` 拉 `feature/<topic>`，完成后合回。
- 提交信息使用 `type: 描述`（如 `feat: 课表周视图`、`fix: 分享码多帧合并`），遵循 Conventional Commits。
- 不提交构建产物、签名材料、密钥、设备序列号、真实课表/账号等敏感信息。
- 推荐小步提交；一个 PR 只解决一件事。

## 6. 文档

- 开发速查：[docs/README.md](docs/README.md)
- 隐私政策：华为 AGC 托管（本地 `docs/privacy-policy.md` 仅归档）
- 版本记录：[CHANGELOG.md](CHANGELOG.md)
- 完整移植调研与开发过程文档已归档，不在仓库内；如需查阅请向维护者索取。
