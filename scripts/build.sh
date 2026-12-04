#!/usr/bin/env bash
set -euo pipefail
PKG_ROOT="${RBNX_PACKAGE_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
PYTHON="${D1_ARM_PYTHON:-$HOME/d1_edu_deploy/venv-py310/bin/python}"
RBNX="${RBNX_BIN:-$HOME/.cargo/bin/rbnx}"
[[ -x "$PYTHON" && -x "$RBNX" ]] || { echo "Set D1_ARM_PYTHON and RBNX_BIN to installed executables" >&2; exit 1; }
export PATH="$(dirname "$PYTHON"):$(dirname "$RBNX"):$PATH"
export PYTHONPATH="$($RBNX path robonix-api):$PKG_ROOT:${PYTHONPATH:-}"
cd "$PKG_ROOT"
"$RBNX" validate "$PKG_ROOT"
FLAGS=()
[[ "${RBNX_BUILD_CLEAN:-}" == "1" ]] && FLAGS+=(--clean)
"$RBNX" codegen -p "$PKG_ROOT" --python "$PYTHON" "${FLAGS[@]}"
"$PYTHON" -m compileall -q d1_arm
