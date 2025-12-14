#!/usr/bin/env bash
set -euo pipefail

# Build and run Pulse Guardian in WSL using the CMake presets created for WSL.
# Usage: ./scripts/wsl/build_and_run.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="${SCRIPT_DIR}/../.."
cd "${PROJECT_ROOT}"

echo "[pg] Configuring (preset: wsl-release)..."
cmake --preset wsl-release

echo "[pg] Building (preset: wsl-release)..."
cmake --build --preset wsl-release

BINARY="${PROJECT_ROOT}/build/wsl/release/pulse_guardian"
if [ ! -x "${BINARY}" ]; then
  echo "[pg] Error: binary not found or not executable: ${BINARY}" >&2
  exit 2
fi

echo "[pg] Running pulse_guardian (press Ctrl-C to stop)..."
"${BINARY}"

echo "[pg] Exited."