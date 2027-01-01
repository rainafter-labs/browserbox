# BrowserBox

[![Build Base Image](https://github.com/rainafter-labs/browserbox/actions/workflows/build-base.yml/badge.svg)](https://github.com/rainafter-labs/browserbox/actions/workflows/build-base.yml)
[![Engines](https://img.shields.io/badge/Engines-Chromium%20%7C%20Firefox%20%7C%20WebKit-14795e)](#镜像分层与能力矩阵)
[![Arch](https://img.shields.io/badge/Arch-linux%2Famd64%20%7C%20linux%2Farm64-2f6f9f)](#镜像分层与能力矩阵)
[![Playwright](https://img.shields.io/badge/Playwright-v1.66.1--noble-6b7280)](version.env)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![English README](https://img.shields.io/badge/README-English-blue)](README_en.md)

简体中文 | [English](README_en.md) · [版本清单](version.env) · [开源基础镜像](docker/Dockerfile.base) · [扩展层模板](docker/Dockerfile.full) · [Fontconfig 规则](docker/fontconfig/64-cjk-base.conf) · [CI 工作流](.github/workflows/build-base.yml)

**BrowserBox** 是面向任意前端项目测试、GitHub Actions CI 与 AI Coding Agent 的跨内核浏览器测试盒，在同一 Ubuntu 24.04 LTS 容器内集成 **Chromium**、**Firefox**、**WebKit** 三大浏览器内核、Node.js / pnpm 运行时与完整中英文字体栈，消除宿主机发行版差异（如滚动发行版缺少 WebKit 依赖库）及本机与 CI 字体/排版不一致问题。

> **定位与合规边界**：本公开仓库仅包含 `Dockerfile`、Fontconfig 映射规则、构建/运行封装与自检脚本，**不包含、不存储、也不分发任何 Microsoft / Apple 商业专有字体文件**。使用 [`docker/Dockerfile.full`](docker/Dockerfile.full) 叠加本地合法持有字体所构建的衍生镜像，仅限在个人受控本地环境或私有容器仓库（Private Registry）中使用。

## 镜像分层与能力矩阵

BrowserBox 采用**公开开源基础镜像 + 可选私有专有字体扩展层**的双层设计，严格与 [`version.env`](version.env) 中锁定的 `PLAYWRIGHT_VERSION`（当前 `1.66.1`）及 `PNPM_VERSION`（当前 `11.7.0`）保持一致：

| 维度 | 公开基础镜像 (`browserbox`) | 私有扩展镜像 (`browserbox-full`) |
| :--- | :--- | :--- |
| **镜像地址** | `ghcr.io/rainafter-labs/browserbox:v1.66.1-noble` | 仅限私有 Registry（本地或私有 GHCR） |
| **架构与底座** | `linux/amd64` + `linux/arm64` · `mcr.microsoft.com/playwright:v1.66.1-noble` | 继承 `browserbox` 同版本底座 |
| **浏览器内核** | Chromium + Firefox + WebKit（与 Playwright 版本 1:1 锁定） | 同左 |
| **中文字体** | 思源黑体/宋体 7 字重（`fonts-noto-cjk` / `-extra`）、AR PL UKai 楷体、AR PL UMing 宋体、文泉驿正黑/微米黑 | 叠加合法持有的 Windows / macOS 专有字体（微软雅黑 / UI、宋体、黑体、楷体、仿宋、等线、冬青黑体、Songti SC、Heiti SC、SF 等） |
| **西文 / 代码 / Emoji** | Inter、Roboto、Liberation、Carlito、Caladea、DejaVu、JetBrains Mono、Fira Code、Noto Color Emoji | 叠加 Segoe UI、Consolas、Arial、Times New Roman、Menlo、Helvetica Neue、SFNSMono 等 |
| **系统 Locale** | `zh_CN.UTF-8` + 中文优先 Fontconfig 映射 | 支持 `FONT_PROFILE=default\|windows\|macos\|linux` 动态切换 |

## 字体映射与多系统 Profile

容器入口 [`docker/entrypoint.sh`](docker/entrypoint.sh) 通过环境变量 `FONT_PROFILE` 在启动时动态切换 `FONTCONFIG_FILE`，无需修改 `/etc/fonts`，兼容非 root 与只读根文件系统：

| `FONT_PROFILE` | 配置文件 | 行为说明 |
| :--- | :--- | :--- |
| `default`（默认） | `/etc/fonts/conf.d/64-cjk-base.conf` | 按 CSS `font-family` 精确匹配；未安装专有字体时自动回落至同类开源中/英文字体 |
| `windows` | [`profile-windows.conf`](docker/fontconfig/profile-windows.conf) | 将默认无衬线/衬线/等宽族切换为 Windows 中文习惯（`Microsoft YaHei UI` / `SimSun` / `Consolas`，缺失时平滑回落开源字体） |
| `macos` | [`profile-macos.conf`](docker/fontconfig/profile-macos.conf) | 将默认字体族切换为 macOS 中文习惯（优先标准 TrueType `PingFang SC`，否则回落 macOS 原生 `Hiragino Sans GB` / `Songti SC` / `Menlo`） |
| `linux` | [`profile-linux.conf`](docker/fontconfig/profile-linux.conf) | 将默认字体族强制映射至纯开源 Linux 栈（`Noto Sans CJK SC` / `Noto Serif CJK SC` / `JetBrains Mono`） |

> **关于 macOS 15 / 26 苹方字体格式说明**：Apple 自 macOS 15 Sequoia 起将系统内置 `PingFangUI.ttc` 切换为私有 `hvgl` 轮廓表格式（移除了标准 TrueType `glyf` / OpenType `CFF` 表），Linux FreeType 暂无法解析。若在 `.local/fonts/macos/` 中放入 macOS 14 及更早版本的标准 TrueType `PingFang.ttc`，[`64-cjk-base.conf`](docker/fontconfig/64-cjk-base.conf) 会自动优先命中；否则会平滑映射到同源的 macOS 原生 `Hiragino Sans GB`（冬青黑体简体中文）。

## 快速开始

### 1. 构建镜像与镜像自检

```bash
# 构建开源基础镜像，并运行三内核 + 字体映射自检
./scripts/build.sh base

# 可选：将本地合法持有的 Windows / macOS 标准字体放入 .local/fonts/ 后构建私有完整镜像
# （.local/ 已被 .gitignore 严格忽略）
./scripts/build.sh full
```

构建脚本在打包完成后会自动调用 [`scripts/verify-image.mjs`](scripts/verify-image.mjs) 校验三内核实际启动渲染、中文 `font-family` 命中结果以及 `windows` / `macos` / `linux` 三个 Profile 的解析准确性。

### 2. 在任意前端项目或 AI Agent 中调用

可将 [`scripts/browserbox.sh`](scripts/browserbox.sh) 软链至 `PATH`（例如 `~/.local/bin/browserbox`）：

```bash
ln -sf "$(pwd)/scripts/browserbox.sh" ~/.local/bin/browserbox
```

随后在任意前端项目根目录直接运行测试或浏览器脚本：

```bash
# 自动优先使用本机已构建的 full 镜像，否则回退至 base 镜像
browserbox -- pnpm run test:e2e

# 切换 Windows 或 macOS 系统默认字体度量回归
browserbox --profile windows -- pnpm run test:e2e
browserbox --profile macos -- pnpm run test:e2e

# 运行 Vitest Browser Mode 组件测试或自定义 Node/Playwright 脚本
browserbox -- pnpm run test:browser
browserbox -- node scripts/capture-screenshots.mjs
```

[`scripts/browserbox.sh`](scripts/browserbox.sh) 与 [`docker/entrypoint.sh`](docker/entrypoint.sh) 默认处理了开发与 Agent 自动化常见陷阱：
- 自动透传 `--init --ipc=host` 防止 Chromium/WebKit `/dev/shm` 崩溃与僵尸进程残留；
- 通过 `HOST_UID` / `HOST_GID` 配合 `gosu` 降权执行，挂载宿主机工作区后不会留下 `root` 属主文件；
- 默认设置 `pnpm_config_verify_deps_before_run=false`，防止挂载宿主机 `node_modules` 时因 store 路径差异被 pnpm 11 误清空；
- 默认注入 `PW_ENABLE_WEBKIT=1`，便于测试配置在容器内自动启用 WebKit。

### 3. 在 GitHub Actions 中使用

直接使用公开基础镜像：

```yaml
jobs:
  e2e:
    runs-on: ubuntu-24.04
    container:
      image: ghcr.io/rainafter-labs/browserbox:v1.66.1-noble
      options: --init --ipc=host
    env:
      pnpm_config_store_dir: /tmp/pnpm-store
    steps:
      - uses: actions/checkout@v4
      - run: pnpm install --frozen-lockfile
      - run: pnpm run build
      - name: Run Playwright E2E
        # GitHub Actions 容器以 root 运行但挂载非 root 属主的 /github/home，Firefox 需显式指定 HOME=/root
        env:
          HOME: /root
        run: pnpm run test:e2e
```

如需在主仓库使用私有 `browserbox-full`、同时让外部 Fork PR 自动降级至公开 `browserbox`，可前置一个轻量 `resolve-runner` Job，依据 `${{ secrets.GHCR_READ_TOKEN != '' }}` 动态输出目标镜像名并在 `container.credentials` 中传入 `${{ secrets.GHCR_READ_TOKEN || github.token }}`。

## 仓库结构

```text
browserbox/
├── version.env                          # 单一版本真源（Playwright / pnpm / 镜像名称）
├── docker/
│   ├── Dockerfile.base                  # 公开开源多架构基础镜像
│   ├── Dockerfile.full                  # 本地专有字体叠加层模板（从 gitignored .local/fonts/ 复制）
│   ├── entrypoint.sh                    # FONT_PROFILE 切换与 gosu 降权入口
│   └── fontconfig/
│       ├── 64-cjk-base.conf             # 通用中英文字体优先级与度量回落规则
│       ├── profile-windows.conf         # Windows 默认字体 Profile
│       ├── profile-macos.conf           # macOS 默认字体 Profile
│       └── profile-linux.conf           # 纯开源 Linux 默认字体 Profile
├── scripts/
│   ├── build.sh                         # 本地构建与自检脚本（base / full）
│   ├── browserbox.sh                    # 面向开发者与 AI Agent 的统一 CLI 封装
│   └── verify-image.mjs                 # 三内核启动渲染与 Fontconfig 自证脚本
└── .github/workflows/build-base.yml     # 公开多架构 base 镜像 CI 构建、自检与发布流水线
```

## 开源许可证

本仓库源码与配置基于 [MIT License](LICENSE) 开源。镜像内预装的各开源字体与上游 Playwright / Node.js 运行时分别遵循其各自上游许可证。
