# BrowserBox

面向任意前端项目测试、GitHub Actions CI 与 AI Agent 的跨内核浏览器测试盒（`Chromium` + `Firefox` + `WebKit`），基于微软官方 `mcr.microsoft.com/playwright:v<ver>-noble`（Ubuntu 24.04 LTS）构建。

## 特性

- **三内核版本严格锁定**：与 `version.env` 中声明的 `PLAYWRIGHT_VERSION` 1:1 对齐，同时提供 `linux/amd64` 与 `linux/arm64`。
- **完整开源中/英/代码/Emoji 字体矩阵（公开 `base` 镜像）**：
  - 思源黑体 / 思源宋体 7 档全字重（`fonts-noto-cjk`、`fonts-noto-cjk-extra`）；
  - 开源楷体 / 宋体 / 黑体（`fonts-arphic-ukai`、`fonts-arphic-uming`、`fonts-wqy-zenhei`、`fonts-wqy-microhei`）；
  - 西文与度量兼容字体（`fonts-inter`、`fonts-roboto`、`fonts-liberation`、`fonts-crosextra-carlito`、`fonts-crosextra-caladea`、`fonts-dejavu-core`）；
  - 等宽代码字体与彩色 Emoji（`fonts-jetbrains-mono`、`fonts-firacode`、`fonts-noto-color-emoji`）；
  - `zh_CN.UTF-8` locale 与中文优先 Fontconfig 映射（[64-cjk-base.conf](docker/fontconfig/64-cjk-base.conf)）。
- **私有专有字体扩展层（`full` 镜像，禁止公开发布）**：
  - 如需在本地或私有 GHCR 镜像中叠加合法拥有的 Windows / macOS 专有字体（微软雅黑、Microsoft YaHei UI、宋体、楷体、黑体、仿宋、等线、冬青黑体、Songti SC、Heiti SC、SF 等），将标准 TrueType/OpenType 字体放入本地 `.local/fonts/`（已被 `.gitignore` 严格忽略），执行 `./scripts/build.sh full` 即可生成私有镜像；
    > 注：macOS 15/26 系统内置的 `PingFangUI.ttc` 采用 Apple 私有 `hvgl` 轮廓表，Linux FreeType 暂不解析；若放入标准 TrueType 版 `PingFang.ttc` 会自动优先命中，否则 `PingFang SC` 自动平滑命中 macOS 原生 `Hiragino Sans GB`（冬青黑体简体中文）。
  - 支持通过环境变量 `FONT_PROFILE=default|windows|macos|linux` 切换系统默认字体解析策略，在单一容器内复现不同操作系统的默认字体度量。
- **开箱即用的 Agent / 开发者封装**：
  - [scripts/browserbox.sh](scripts/browserbox.sh)（可软链为全局 `browserbox` 命令）自动注入 `--init --ipc=host`、`PW_ENABLE_WEBKIT=1` 并通过 `gosu` 映射宿主机 UID/GID，避免在工作区留下 `root` 属主产物。

## 快速开始

### 1. 构建镜像

```bash
# 构建开源 base 镜像
./scripts/build.sh base

# 可选：将本地合法拥有的 Windows/macOS 字体放入 .local/fonts/ 后构建私有 full 镜像
./scripts/build.sh full
```

### 2. 在任意前端项目目录中运行全内核测试

```bash
# 默认优先使用本地 full 镜像，否则自动回退至 base 镜像
browserbox -- pnpm run test:e2e

# 切换 Windows（微软雅黑 UI）或 macOS（苹方）系统默认字体 Profile
browserbox --profile windows -- pnpm run test:e2e
browserbox --profile macos -- pnpm run test:e2e
```

### 3. 在 GitHub Actions 中使用

```yaml
jobs:
  e2e:
    runs-on: ubuntu-24.04
    container:
      image: ghcr.io/rainafter-labs/browserbox:v1.66.1-noble
      options: --init --ipc=host
    steps:
      - uses: actions/checkout@v4
      - run: pnpm install --frozen-lockfile
      - run: pnpm run build:e2e && pnpm run test:e2e
```

## 版权与合规说明

本公开仓库仅包含 `Dockerfile`、Fontconfig 映射规则与构建/运行脚本，**不包含也不分发任何 Microsoft / Apple 专有字体文件**。使用 `Dockerfile.full` 叠加专有字体构建的衍生镜像仅限在获得授权的个人本地环境或私有容器仓库（Private Registry）中使用。
