# BrowserBox

[![Build Base Image](https://github.com/rainafter-labs/browserbox/actions/workflows/build-base.yml/badge.svg)](https://github.com/rainafter-labs/browserbox/actions/workflows/build-base.yml)
[![Engines](https://img.shields.io/badge/Engines-Chromium%20%7C%20Firefox%20%7C%20WebKit-14795e)](#image-layers--capabilities)
[![Arch](https://img.shields.io/badge/Arch-linux%2Famd64%20%7C%20linux%2Farm64-2f6f9f)](#image-layers--capabilities)
[![Playwright](https://img.shields.io/badge/Playwright-v1.66.1--noble-6b7280)](version.env)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![中文 README](https://img.shields.io/badge/README-%E4%B8%AD%E6%96%87-blue)](README.md)

[简体中文](README.md) | English · [Version Manifest](version.env) · [Base Image](docker/Dockerfile.base) · [Overlay Template](docker/Dockerfile.full) · [Fontconfig Rules](docker/fontconfig/64-cjk-base.conf) · [CI Workflow](.github/workflows/build-base.yml)

**BrowserBox** is an all-in-one cross-engine browser test runner Docker image for frontend testing, GitHub Actions CI, and AI coding agents. Built on Ubuntu 24.04 LTS, it bundles **Chromium**, **Firefox**, and **WebKit** alongside Node.js, pnpm, and a comprehensive CJK/Latin/Monospace/Emoji font stack—eliminating host distro incompatibilities (such as missing Ubuntu shared libraries for Playwright WebKit on rolling Linux distros) and local-vs-CI font rendering drift.

> **Scope & Compliance Boundary**: This public repository contains only `Dockerfile`s, Fontconfig mapping rules, wrapper scripts, and verification checks. It **does not contain, store, or distribute any proprietary Microsoft or Apple font files**. Derivative images built with [`docker/Dockerfile.full`](docker/Dockerfile.full) using fonts you lawfully own must only be used in local environments or private container registries.

## Image Layers & Capabilities

BrowserBox separates the **public open-source base image** from an optional **private proprietary font overlay**, pinned to [`version.env`](version.env) (`PLAYWRIGHT_VERSION=1.66.1`, `PNPM_VERSION=11.7.0`):

| Aspect | Public Base (`browserbox`) | Private Overlay (`browserbox-full`) |
| :--- | :--- | :--- |
| **Registry** | `ghcr.io/rainafter-labs/browserbox:v1.66.1-noble` | Private registry / local build only |
| **Arch & Base** | `linux/amd64` + `linux/arm64` · `mcr.microsoft.com/playwright:v1.66.1-noble` | Extends matching `browserbox` base |
| **Browser Engines** | Chromium + Firefox + WebKit (1:1 pinned to Playwright) | Same |
| **CJK Fonts** | Noto Sans/Serif CJK (7 weights via `fonts-noto-cjk` / `-extra`), AR PL UKai, AR PL UMing, WenQuanYi Zen Hei & Micro Hei | Overlays lawfully owned Windows/macOS fonts (Microsoft YaHei / UI, SimSun, SimHei, KaiTi, FangSong, DengXian, Hiragino Sans GB, Songti SC, Heiti SC, SF, etc.) |
| **Latin / Mono / Emoji** | Inter, Roboto, Liberation, Carlito, Caladea, DejaVu, JetBrains Mono, Fira Code, Noto Color Emoji | Overlays Segoe UI, Consolas, Arial, Times New Roman, Menlo, Helvetica Neue, SFNSMono, etc. |
| **Locale & Profiles** | `zh_CN.UTF-8` + CJK-first Fontconfig mapping | Runtime `FONT_PROFILE=default\|windows\|macos\|linux` switching |

## Font Mapping & OS Font Profiles

The container entrypoint [`docker/entrypoint.sh`](docker/entrypoint.sh) switches `FONTCONFIG_FILE` via `FONT_PROFILE` without modifying `/etc/fonts`, making it safe for non-root execution and read-only root filesystems:

| `FONT_PROFILE` | Config File | Behavior |
| :--- | :--- | :--- |
| `default` | `/etc/fonts/conf.d/64-cjk-base.conf` | Matches explicit CSS `font-family` declarations first and falls back to metric-compatible open-source CJK/Latin fonts |
| `windows` | [`profile-windows.conf`](docker/fontconfig/profile-windows.conf) | Sets default sans/serif/monospace families to Windows Chinese defaults (`Microsoft YaHei UI` / `SimSun` / `Consolas`, falling back to open-source equivalents when absent) |
| `macos` | [`profile-macos.conf`](docker/fontconfig/profile-macos.conf) | Sets default families to macOS Chinese defaults (prefers standard TrueType `PingFang SC`, otherwise native macOS `Hiragino Sans GB` / `Songti SC` / `Menlo`) |
| `linux` | [`profile-linux.conf`](docker/fontconfig/profile-linux.conf) | Forces pure open-source Linux defaults (`Noto Sans CJK SC` / `Noto Serif CJK SC` / `JetBrains Mono`) |

> **Note on macOS 15 / 26 `PingFangUI.ttc`**: Starting with macOS 15 Sequoia, Apple replaced standard TrueType `glyf` / OpenType `CFF` glyph tables in `PingFangUI.ttc` with a proprietary `hvgl` outline table that Linux FreeType cannot currently parse. If you supply a standard TrueType `PingFang.ttc` from macOS 14 Sonoma or earlier in `.local/fonts/macos/`, [`64-cjk-base.conf`](docker/fontconfig/64-cjk-base.conf) matches it automatically; otherwise `PingFang SC` cleanly maps to native macOS `Hiragino Sans GB`.

## Quick Start

### 1. Build & Self-Verify Images

```bash
# Build the open-source base image and run the 3-engine + font verification suite
./scripts/build.sh base

# Optional: place lawfully owned Windows/macOS fonts into gitignored .local/fonts/
# and build the private full overlay
./scripts/build.sh full
```

Every build automatically runs [`scripts/verify-image.mjs`](scripts/verify-image.mjs) to verify Chromium, Firefox, and WebKit launch/render health, CJK `font-family` matching, and all `FONT_PROFILE` modes.

### 2. Run in Any Frontend Repository or AI Agent Workflow

Symlink [`scripts/browserbox.sh`](scripts/browserbox.sh) onto your `PATH` (for example `~/.local/bin/browserbox`):

```bash
ln -sf "$(pwd)/scripts/browserbox.sh" ~/.local/bin/browserbox
```

Then invoke it from any frontend project root:

```bash
# Uses local browserbox-full when available, otherwise falls back to browserbox base
browserbox -- pnpm run test:e2e

# Test under Windows or macOS default font metrics
browserbox --profile windows -- pnpm run test:e2e
browserbox --profile macos -- pnpm run test:e2e

# Run Vitest Browser Mode or custom Playwright automation scripts
browserbox -- pnpm run test:browser
browserbox -- node scripts/capture-screenshots.mjs
```

[`scripts/browserbox.sh`](scripts/browserbox.sh) and [`docker/entrypoint.sh`](docker/entrypoint.sh) handle common Docker + agent pitfalls out of the box:
- Injects `--init --ipc=host` to avoid `/dev/shm` crashes and zombie processes;
- Drops privileges via `gosu` using `HOST_UID` / `HOST_GID` so mounted workspaces never accumulate `root`-owned artifacts;
- Sets `pnpm_config_verify_deps_before_run=false` so pnpm 11 does not wipe mounted host `node_modules` due to store-path mismatches;
- Exports `PW_ENABLE_WEBKIT=1` so test configs can enable WebKit automatically inside the container.

### 3. GitHub Actions Usage

Using the public base image directly:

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
        # GitHub Actions containers run as root with a non-root /github/home; Firefox requires HOME=/root
        env:
          HOME: /root
        run: pnpm run test:e2e
```

To use a private `browserbox-full` image on your main repository while letting external fork PRs fall back to the public `browserbox` base image, add a lightweight `resolve-runner` job that selects the image based on `${{ secrets.GHCR_READ_TOKEN != '' }}` and pass `${{ secrets.GHCR_READ_TOKEN || github.token }}` to `container.credentials.password`.

## Repository Layout

```text
browserbox/
├── version.env                          # Single source of truth (Playwright / pnpm / image names)
├── docker/
│   ├── Dockerfile.base                  # Public multi-arch open-source base image
│   ├── Dockerfile.full                  # Private proprietary font overlay (reads gitignored .local/fonts/)
│   ├── entrypoint.sh                    # FONT_PROFILE switcher and gosu privilege drop
│   └── fontconfig/
│       ├── 64-cjk-base.conf             # CJK/Latin font priority and metric fallback rules
│       ├── profile-windows.conf         # Windows default font profile
│       ├── profile-macos.conf           # macOS default font profile
│       └── profile-linux.conf           # Pure open-source Linux font profile
├── scripts/
│   ├── build.sh                         # Local build and self-verification script (base / full)
│   ├── browserbox.sh                    # Developer & AI Agent CLI wrapper
│   └── verify-image.mjs                 # 3-engine launch/render and Fontconfig verifier
└── .github/workflows/build-base.yml     # Multi-arch public base CI build, verify, and GHCR publish
```

## License

This repository's scripts, Dockerfiles, and Fontconfig rules are licensed under the [MIT License](LICENSE). Bundled open-source fonts and upstream Playwright / Node.js runtimes remain subject to their respective upstream licenses.
