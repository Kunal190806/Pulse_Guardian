#!/usr/bin/env bash
set -euo pipefail

# Cross-build Pulse Guardian for Raspberry Pi using the included CMake toolchain.
# Usage: ./scripts/cross/build_rpi.sh [armhf|aarch64] [optional: /path/to/sysroot] [--validate-sysroot]
#
# Examples:
#   ./scripts/cross/build_rpi.sh armhf
#   ./scripts/cross/build_rpi.sh armhf /path/to/sysroot
#   ./scripts/cross/build_rpi.sh armhf /path/to/sysroot --validate-sysroot

ARCH=${1:-armhf}
SYSROOT=${2:-}
VALIDATE_SYSROOT=0

# Simple arg handling to support --validate-sysroot in either position 2 or 3
for arg in "$@"; do
  if [ "$arg" = "--validate-sysroot" ]; then
    VALIDATE_SYSROOT=1
  fi
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="${SCRIPT_DIR}/../.."
cd "${PROJECT_ROOT}"

if [ ${VALIDATE_SYSROOT} -eq 1 ]; then
  if [ -z "${SYSROOT}" ]; then
    echo "[pg] ERROR: --validate-sysroot specified but no sysroot path provided" >&2
    echo "[pg] Usage: ./scripts/cross/build_rpi.sh [arch] [sysroot] [--validate-sysroot]" >&2
    exit 2
  fi
  if [ ! -x "${SCRIPT_DIR}/sysroot_helper.sh" ]; then
    echo "[pg] Making sysroot helper executable"
    chmod +x "${SCRIPT_DIR}/sysroot_helper.sh" || true
  fi
  echo "[pg] Validating provided sysroot: ${SYSROOT}"
  if ! "${SCRIPT_DIR}/sysroot_helper.sh" validate "${SYSROOT}"; then
    echo "[pg] Sysroot validation failed. Aborting." >&2
    exit 3
  fi
  echo "[pg] Sysroot validation passed. Continuing with cross-build."
fi

BUILD_DIR="${PROJECT_ROOT}/build/rpi/${ARCH}"
mkdir -p "${BUILD_DIR}"

CMAKE_CMD=(cmake -S . -B "${BUILD_DIR}" -DCMAKE_TOOLCHAIN_FILE=cmake/toolchains/rpi_toolchain.cmake -DRPI_ARCH=${ARCH})
if [ -n "${SYSROOT}" ]; then
  CMAKE_CMD+=( -DRPI_SYSROOT="${SYSROOT}" )
fi

echo "[pg] Running: ${CMAKE_CMD[*]}"
"${CMAKE_CMD[@]}"

echo "[pg] Building..."
cmake --build "${BUILD_DIR}" -j$(nproc)

echo "[pg] Cross-build complete: ${BUILD_DIR}/pulse_guardian"
