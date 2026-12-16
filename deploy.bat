@echo off
setlocal EnableExtensions

cd /d "%~dp0"

set "SKIP_PAUSE=0"
if defined NO_PAUSE set "SKIP_PAUSE=1"
if /i "%~1"=="--no-pause" set "SKIP_PAUSE=1"

echo ==================================================
echo   PyPasser Turnstile API - One-Click Deploy
echo ==================================================
echo.

REM 1. Locate Python >= 3.9
set "PYTHON_CMD="
where py >nul 2>nul
if not errorlevel 1 (
    py -3 -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 9) else 1)" >nul 2>nul
    if not errorlevel 1 set "PYTHON_CMD=py -3"
)

if not defined PYTHON_CMD (
    where python >nul 2>nul
    if not errorlevel 1 (
        python -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 9) else 1)" >nul 2>nul
        if not errorlevel 1 set "PYTHON_CMD=python"
    )
)

if not defined PYTHON_CMD (
    echo [ERROR] Python 3.9+ is required but was not found in PATH.
    echo         Please install Python 3.9 or higher and re-run deploy.bat.
    goto :fail
)

echo [1/5] Using Python:
%PYTHON_CMD% --version

REM 2. Create virtual environment
set "VENV_DIR=%~dp0.venv"
set "VENV_PY=%VENV_DIR%\Scripts\python.exe"
if not exist "%VENV_PY%" (
    echo [2/5] Creating virtual environment at .venv ...
    %PYTHON_CMD% -m venv "%VENV_DIR%"
    if errorlevel 1 (
        echo [ERROR] Failed to create virtual environment.
        goto :fail
    )
) else (
    echo [2/5] Virtual environment already exists at .venv, reusing it.
)

REM 3. Install PyPasser (with vision & speech extras) and API dependencies
echo [3/5] Installing PyPasser and API dependencies ...
"%VENV_PY%" -m pip install --upgrade pip
if errorlevel 1 (
    echo [ERROR] Failed to upgrade pip.
    goto :fail
)

"%VENV_PY%" -m pip install -e ".[vision,speech]" "fastapi>=0.115" "uvicorn>=0.30" "patchright>=1.40" "audioop-lts>=0.2; python_version>='3.13'"
if errorlevel 1 (
    echo [ERROR] Failed to install Python dependencies.
    goto :fail
)

REM 4. Install Patchright Chromium browser
echo [4/5] Installing Patchright Chromium browser ...
"%VENV_PY%" -m patchright install chromium
if errorlevel 1 (
    echo [ERROR] Failed to install Patchright Chromium.
    goto :fail
)

REM 5. Verify API service and speech dependencies import cleanly
echo [5/5] Verifying API service imports ...
"%VENV_PY%" -c "import api_service, vosk, pydub, imageio_ffmpeg"
if errorlevel 1 (
    echo [ERROR] API service import check failed.
    goto :fail
)

echo.
echo ==================================================
echo   Deployment completed successfully!
echo   Run start.bat to launch the API service.
echo ==================================================
if "%SKIP_PAUSE%"=="0" pause
exit /b 0

:fail
echo.
echo [FAILED] Deployment aborted.
if "%SKIP_PAUSE%"=="0" pause
exit /b 1
