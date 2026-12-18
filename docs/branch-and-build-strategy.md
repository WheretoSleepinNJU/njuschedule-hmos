# 分支模型与构建产物规范

> 本文档定义本仓库的分支职责、构建产物（product）划分与发版流程。
> 仓库级约束见 [AGENTS.md](../AGENTS.md)，命令速查见 [README.md](README.md)。

## 1. 分支模型

```text
origin/main      仅发版：接收 develop 的发布合并 + v* tag
origin/develop   集成分支：所有功能分支与 PR 的合入目标
feature/*        从 develop 拉出，完成后合回 develop
```

| 分支 | 职责 | 允许直接提交 | 推送 |
| --- | --- | --- | --- |
| `main` | 发版基线，只包含已完成并验证的发布提交 | 否（只接受 develop 合并） | 推送后打 tag 触发 Release |
| `develop` | 日常集成，功能与 PR 的合并目标 | 是 | 是 |
| `feature/<topic>` | 单个功能或修复 | 是 | 是 |

流程：

```text
feature/* → develop → main（发版）→ v* tag → Release workflow
```

本地 `develop` 与 `main` 均跟踪同名远程分支，开发只在 `develop` 进行，
`main` 仅在发版时接收 `develop` 的合并。

## 2. 构建产物（product）

同一个工程通过 HarmonyOS 官方「多目标产物」能力构建两个 product，**分支上不写死不同包名**。

| product | bundleName | 应用名 | 用途 | 签名 |
| --- | --- | --- | --- | --- |
| `default` | `com.njuschedulenext.jesse` | 呢喃课表 | 正式发布（AppGallery / Release） | 发布证书 |
| `dev` | `com.njuschedulenext.jesse.dev` | 呢喃课表 开发版 | 本机日常调试，可与正式版共存 | 调试证书 |

两条 product 的差异只体现在 `build-profile.json5` 的 `products` 与资源目录，源码共用一份，
因此 `develop` 与 `main` 的配置文件完全一致，合并时不会互相冲突。

### 常用命令

```bash
# 日常开发（开发版，可与正式版共存）
devecocli build --product dev

# 正式构建（发版用）
devecocli build --product default --build-mode release
```

产物路径分别为：

```text
entry/build/dev/outputs/dev/entry-dev-signed.hap
entry/build/default/outputs/default/entry-default-signed.hap
```

### 签名

两个 product 的 Profile 与 `bundleName` 一一绑定，必须分开申请：

| product | Profile 绑定包名 | 存放位置 |
| --- | --- | --- |
| `dev` | `com.njuschedulenext.jesse.dev` | `~/.ohos/config/default_njuschedule-hmos-dev_*.p7b` |
| `default` | `com.njuschedulenext.jesse` | `~/.ohos/config/default_njuschedule-hmos_*.p7b` |

本地 `external-signing-config.json` 中通过 `productSigningConfigs` 分别指向：

```json
{
  "productSigningConfigs": {
    "default": "localRelease",
    "dev": "localDev"
  }
}
```

`localDev` 复用同一张调试证书与 keystore，只替换 `profile` 字段。
Profile、证书与 keystore 一律只放在 `~/.ohos/config/` 与私有目录，不进入仓库。

若复用正式包的 Profile 给 `dev` 签名，会报：

```text
00303074 Configuration Error
The bundleName in app.json5 does not match the bundleName in the generated SigningConfigs
```

### 数据隔离

两个 product 的 `bundleName` 不同，数据库、preferences、系统日历账户与分享行为天然隔离，
开发版调试不会污染正式版数据。

## 3. 发版流程

1. 在 `develop` 完成功能，并通过 build + `check arkts` + 真机验证；
2. 在 `develop` 更新 `AppScope/app.json5` 版本号与 `CHANGELOG.md`；
3. 本地切到 `main`，合并 `develop` 并推送：

   ```bash
   git switch main
   git pull --ff-only
   git merge --no-ff develop
   git push origin main
   ```

4. 在 `main` 上打 tag 并推送：

   ```bash
   git tag -a v0.3.4 -m "呢喃课表 0.3.4"
   git push origin v0.3.4
   ```

5. tag 触发 `.github/workflows/release.yml`，构建**未签名** HAP 并创建 GitHub Release；
6. 正式签名 `.app` 在私有目录完成，产物与证书不进入本仓库。

`develop` 继续作为下一次开发的起点，无需回并 `main` 的发布提交；
若发版时在 `main` 上产生了额外提交，再把 `main` 合回 `develop`：

```bash
git switch develop && git merge --no-ff main
```

### 共存验证（模拟器）

```bash
devecocli emulator start ui_tablet
devecocli build --product default
devecocli build --product dev
hdc -t 127.0.0.1:5555 install entry/build/default/outputs/default/entry-default-signed.hap
hdc -t 127.0.0.1:5555 install entry/build/dev/outputs/dev/entry-dev-signed.hap
hdc -t 127.0.0.1:5555 shell bm dump -a | grep njuschedulenext
```

预期桌面上同时出现「呢喃课表」与「呢喃课表 开发版」两个图标，且两者数据互不影响。

## 4. CI

| 工作流 | 触发 | 内容 |
| --- | --- | --- |
| `ci.yml` | push `main`/`develop`、PR | 仓库测试、构建 `default` 未签名 HAP、`codelinter` |
| `ci-dev.yml` | push `develop`、PR | 仅构建 `dev` product，确认开发版可构建 |
| `release.yml` | push `v*` tag | 校验版本、构建 `default` 未签名 HAP、发布 Release |

CI 只构建**未签名**产物，不接触任何证书。

## 5. 约束

- 不在 `main` 上直接开发或提交，`main` 只接受来自 `develop` 的发布合并；
- 不为分支写死不同的 `bundleName`，差异一律通过 product 表达；
- `default` product 的 `bundleName`、应用名、签名配置不得随意变更，避免破坏升级与本地数据；
- 证书、keystore、Profile、`.app`/`.hap` 产物一律不入库。
