#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "=================================================="
echo "  PyPasser Turnstile API - One-Click Deploy"
echo "=================================================="
echo

# 1. Locate Python >= 3.9
PYTHON_CMD=""
for candidate in python3 python; do
  if command -v "$candidate" >/dev/null 2>&1; then
    if "$candidate" -c 'import sys; raise SystemExit(0 if sys.version_info >= (3, 9) else 1)' >/dev/null 2>&1; then
      PYTHON_CMD="$candidate"
      break
    fi
  fi
done

if [[ -z "$PYTHON_CMD" ]]; then
  echo "[ERROR] Python 3.9+ is required but was not found in PATH." >&2
  exit 1
fi

echo "[1/5] Using Python: $("$PYTHON_CMD" --version)"

# 2. Create virtual environment
VENV_DIR="$SCRIPT_DIR/.venv"
VENV_PY="$VENV_DIR/bin/python"
if [[ ! -x "$VENV_PY" ]]; then
  echo "[2/5] Creating virtual environment at .venv ..."
  if ! "$PYTHON_CMD" -m venv "$VENV_DIR"; then
    echo "[ERROR] Failed to create virtual environment." >&2
    echo "        On Debian/Ubuntu, try: sudo apt-get update && sudo apt-get install -y python3-venv" >&2
    exit 1
  fi
else
  echo "[2/5] Virtual environment already exists at .venv, reusing it."
fi

# 3. Install PyPasser (with vision & speech extras) and API dependencies
echo "[3/5] Installing PyPasser and API dependencies ..."
"$VENV_PY" -m pip install --upgrade pip
"$VENV_PY" -m pip install -e ".[vision,speech]" "fastapi>=0.115" "uvicorn>=0.30" "patchright>=1.40" "audioop-lts>=0.2; python_version>='3.13'"

# 4. Install Patchright Chromium browser (and Linux system deps if permitted)
echo "[4/5] Installing Patchright Chromium browser ..."
"$VENV_PY" -m patchright install chromium

if [[ "$(uname -s)" == "Linux" ]]; then
  if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
    echo "[INFO] Installing Chromium Linux system dependencies..."
    "$VENV_PY" -m patchright install-deps chromium
  elif command -v sudo >/dev/null 2>&1 && sudo -n true 2>/dev/null; then
    echo "[INFO] Installing Chromium Linux system dependencies with sudo..."
    sudo "$VENV_PY" -m patchright install-deps chromium
  else
    echo "[WARN] Skipped installing Linux system libraries (requires root/sudo)."
    echo "       If Chromium fails to start, run: sudo .venv/bin/python -m patchright install-deps chromium"
  fi
fi

# 5. Verify API service and speech dependencies import cleanly
echo "[5/5] Verifying API service imports ..."
"$VENV_PY" -c "import api_service, vosk, pydub, imageio_ffmpeg"

echo
echo "=================================================="
echo "  Deployment completed successfully!"
echo "  Run ./start.sh to launch the API service."
echo "=================================================="
