#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../version.env
source "${ROOT_DIR}/version.env"

TARGET="${1:-base}"
TAG="v${PLAYWRIGHT_VERSION}-noble"
BASE_REF="${IMAGE_REGISTRY}/${BASE_IMAGE_NAME}:${TAG}"
FULL_REF="${IMAGE_REGISTRY}/${FULL_IMAGE_NAME}:${TAG}"

case "${TARGET}" in
  base)
    echo "[build] 构建开源基础镜像: ${BASE_REF}"
    docker build \
      -f "${ROOT_DIR}/docker/Dockerfile.base" \
      --build-arg "PLAYWRIGHT_VERSION=${PLAYWRIGHT_VERSION}" \
      --build-arg "PNPM_VERSION=${PNPM_VERSION}" \
      -t "${BASE_REF}" \
      -t "${IMAGE_REGISTRY}/${BASE_IMAGE_NAME}:latest" \
      "${ROOT_DIR}"
    ;;
  full)
    if [ ! -d "${ROOT_DIR}/.local/fonts" ] || [ -z "$(find "${ROOT_DIR}/.local/fonts" -type f \( -iname '*.ttf' -o -iname '*.ttc' -o -iname '*.otf' \) -print -quit)" ]; then
      echo "[build] 错误：未在 ${ROOT_DIR}/.local/fonts/ 发现任何专有字体文件（.ttf/.ttc/.otf）。" >&2
      echo "[build] 请先将本地合法拥有的 Windows/macOS 字体放入 .local/fonts/ 后再构建 full 镜像。" >&2
      exit 1
    fi
    echo "[build] 构建私有全字体镜像: ${FULL_REF} (基于 ${BASE_REF})"
    docker build \
      -f "${ROOT_DIR}/docker/Dockerfile.full" \
      --build-arg "BASE_IMAGE=${BASE_REF}" \
      -t "${FULL_REF}" \
      -t "${IMAGE_REGISTRY}/${FULL_IMAGE_NAME}:latest" \
      "${ROOT_DIR}"
    ;;
  all)
    "$0" base
    "$0" full
    ;;
  *)
    echo "用法: $0 [base|full|all]" >&2
    exit 2
    ;;
esac
