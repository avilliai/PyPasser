#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

VENV_PY="$SCRIPT_DIR/.venv/bin/python"
if [[ ! -x "$VENV_PY" ]]; then
  echo "[ERROR] Virtual environment not found (.venv)." >&2
  echo "        Please run ./deploy.sh first." >&2
  exit 1
fi

ARGS=()
IS_HEADLESS=0

if [[ -n "${HOST:-}" ]]; then
  ARGS+=(--host "$HOST")
fi
if [[ -n "${PORT:-}" ]]; then
  ARGS+=(--port "$PORT")
fi
if [[ "${HEADLESS:-0}" == "1" || "${HEADLESS:-}" == "true" || "${HEADLESS:-}" == "TRUE" ]]; then
  ARGS+=(--headless)
  IS_HEADLESS=1
fi

for arg in "$@"; do
  if [[ "$arg" == "--headless" ]]; then
    IS_HEADLESS=1
    break
  fi
done

if [[ "$(uname -s)" == "Linux" && -z "${DISPLAY:-}" && "$IS_HEADLESS" -eq 0 ]]; then
  echo "[WARN] No DISPLAY detected on Linux. Consider passing --headless, setting HEADLESS=1, or running with xvfb-run." >&2
fi

echo "=================================================="
echo "  PyPasser Turnstile API - Starting Service"
echo "=================================================="
echo "[INFO] Default endpoint: http://127.0.0.1:5072"
echo "[INFO] Interactive docs: http://127.0.0.1:5072/docs"
echo "[INFO] Press Ctrl+C to stop."
echo

exec "$VENV_PY" "$SCRIPT_DIR/api_service.py" ${ARGS[@]+"${ARGS[@]}"} "$@"
