#!/usr/bin/env bash
set -euo pipefail

# 挂载宿主机 node_modules 进入容器时避免 pnpm 11 因 storeDir 路径差异误触发清空重装
export pnpm_config_verify_deps_before_run="${pnpm_config_verify_deps_before_run:-false}"

# 支持通过 FONT_PROFILE 切换系统默认字体映射（无需写 /etc/fonts，非 root 与只读根文件系统均可用）
PROFILE="${FONT_PROFILE:-default}"
case "$PROFILE" in
  windows|macos|linux)
    export FONTCONFIG_FILE="/etc/browserbox/fontconfig/profile-${PROFILE}.conf"
    ;;
  default|"")
    ;;
  *)
    echo "[browserbox] 未知 FONT_PROFILE: ${PROFILE}（可选：default | windows | macos | linux）" >&2
    exit 2
    ;;
esac

# 当宿主机通过 HOST_UID / HOST_GID 传入普通用户身份时，使用 gosu 降权执行，避免在挂载工作目录留下 root 属主文件
if [ "$(id -u)" -eq 0 ] && [ -n "${HOST_UID:-}" ] && [ "${HOST_UID}" != "0" ]; then
  TARGET_UID="${HOST_UID}"
  TARGET_GID="${HOST_GID:-${HOST_UID}}"
  export HOME="${BROWSERBOX_HOME:-/tmp/browserbox-home}"
  mkdir -p "${HOME}" /tmp/.cache
  chown "${TARGET_UID}:${TARGET_GID}" "${HOME}" /tmp/.cache 2>/dev/null || true
  exec gosu "${TARGET_UID}:${TARGET_GID}" "$@"
fi

exec "$@"
