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

# Load local .env if present (without overriding existing environment variables)
if [[ -f "$SCRIPT_DIR/.env" ]]; then
  while IFS='=' read -r key value || [[ -n "$key" ]]; do
    [[ -z "$key" || "$key" =~ ^[[:space:]]*# ]] && continue
    key="${key#"${key%%[![:space:]]*}"}"
    key="${key%"${key##*[![:space:]]}"}"
    value="${value%$'\r'}"
    value="${value#\"}"
    value="${value%\"}"
    value="${value#\'}"
    value="${value%\'}"
    case "$key" in
      CF_TOKEN|TUNNEL_TOKEN|HOST|PORT|HEADLESS)
        if [[ -z "${!key:-}" && -n "$value" ]]; then
          export "$key=$value"
        fi
        ;;
    esac
  done < "$SCRIPT_DIR/.env"
fi

if [[ -z "${TUNNEL_TOKEN:-}" && -n "${CF_TOKEN:-}" ]]; then
  export TUNNEL_TOKEN="$CF_TOKEN"
fi

if [[ -z "${TUNNEL_TOKEN:-}" ]]; then
  echo "[ERROR] CF_TOKEN (or TUNNEL_TOKEN) is not set." >&2
  echo "        Copy .env.example to .env and fill in CF_TOKEN, or export it in your environment." >&2
  exit 1
fi

if ! command -v cloudflared >/dev/null 2>&1; then
  echo "[ERROR] cloudflared was not found in PATH." >&2
  echo "        Install cloudflared first: https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/downloads/" >&2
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
echo "  PyPasser Turnstile API + Cloudflare Tunnel"
echo "=================================================="
echo "[INFO] Default endpoint: http://127.0.0.1:5072"
echo "[INFO] Interactive docs: http://127.0.0.1:5072/docs"
echo "[INFO] Starting cloudflared tunnel (using TUNNEL_TOKEN)..."
echo "[INFO] Press Ctrl+C to stop both services."
echo

cloudflared tunnel run &
CF_PID=$!

cleanup() {
  if kill -0 "$CF_PID" 2>/dev/null; then
    kill "$CF_PID" 2>/dev/null || true
    wait "$CF_PID" 2>/dev/null || true
  fi
}
trap cleanup EXIT INT TERM

"$VENV_PY" "$SCRIPT_DIR/api_service.py" ${ARGS[@]+"${ARGS[@]}"} "$@"
