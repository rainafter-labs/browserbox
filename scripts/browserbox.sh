#!/usr/bin/env bash
set -euo pipefail

# BrowserBox 统一调用封装（面向任意前端项目测试、CI 调试与 AI Agent）
# 用法：
#   browserbox [--profile default|windows|macos|linux] [--image <ref>] [--workdir <dir>] [--] <cmd...>
# 示例：
#   browserbox -- pnpm run test:e2e
#   browserbox --profile windows -- pnpm exec playwright test tests/e2e/cross-browser-layout.spec.ts

SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
# shellcheck source=../version.env
source "${ROOT_DIR}/version.env"

TAG="v${PLAYWRIGHT_VERSION}-noble"
DEFAULT_FULL="${IMAGE_REGISTRY}/${FULL_IMAGE_NAME}:${TAG}"
DEFAULT_BASE="${IMAGE_REGISTRY}/${BASE_IMAGE_NAME}:${TAG}"

PROFILE="${FONT_PROFILE:-default}"
WORKDIR="${PWD}"
IMAGE="${BROWSERBOX_IMAGE:-}"
EXTRA_DOCKER_ARGS=()

while [ $# -gt 0 ]; do
  case "$1" in
    --profile)
      PROFILE="$2"
      shift 2
      ;;
    --workdir)
      WORKDIR="$(cd "$2" && pwd)"
      shift 2
      ;;
    --image)
      IMAGE="$2"
      shift 2
      ;;
    --network)
      EXTRA_DOCKER_ARGS+=(--network "$2")
      shift 2
      ;;
    --)
      shift
      break
      ;;
    -h|--help)
      sed -n '3,10p' "${BASH_SOURCE[0]}"
      exit 0
      ;;
    *)
      break
      ;;
  esac
done

if [ $# -eq 0 ]; then
  echo "[browserbox] 请提供要在容器内执行的命令，例如：browserbox -- pnpm run test:e2e" >&2
  exit 2
fi

if [ -z "${IMAGE}" ]; then
  if docker image inspect "${DEFAULT_FULL}" >/dev/null 2>&1; then
    IMAGE="${DEFAULT_FULL}"
  else
    IMAGE="${DEFAULT_BASE}"
  fi
fi

exec docker run --rm --init --ipc=host \
  "${EXTRA_DOCKER_ARGS[@]}" \
  -e "HOST_UID=$(id -u)" \
  -e "HOST_GID=$(id -g)" \
  -e "FONT_PROFILE=${PROFILE}" \
  -e "PW_ENABLE_WEBKIT=${PW_ENABLE_WEBKIT:-1}" \
  -e "pnpm_config_verify_deps_before_run=false" \
  -e "CI=${CI:-}" \
  -v "${WORKDIR}:/work" \
  -w /work \
  "${IMAGE}" \
  "$@"
