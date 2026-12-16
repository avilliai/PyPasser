@echo off
setlocal EnableExtensions

cd /d "%~dp0"

set "VENV_PY=%~dp0.venv\Scripts\python.exe"
if not exist "%VENV_PY%" (
    echo [ERROR] Virtual environment not found ^(.venv^).
    echo         Please run deploy.bat first.
    if not defined NO_PAUSE pause
    exit /b 1
)

set "EXTRA_ARGS="
if defined HOST set "EXTRA_ARGS=%EXTRA_ARGS% --host %HOST%"
if defined PORT set "EXTRA_ARGS=%EXTRA_ARGS% --port %PORT%"
if /i "%HEADLESS%"=="1" set "EXTRA_ARGS=%EXTRA_ARGS% --headless"
if /i "%HEADLESS%"=="true" set "EXTRA_ARGS=%EXTRA_ARGS% --headless"

echo ==================================================
echo   PyPasser Turnstile API - Starting Service
echo ==================================================
echo [INFO] Default endpoint: http://127.0.0.1:5072
echo [INFO] Interactive docs: http://127.0.0.1:5072/docs
echo [INFO] Press Ctrl+C to stop.
echo.

"%VENV_PY%" "%~dp0api_service.py" %EXTRA_ARGS% %*
set "EXIT_CODE=%ERRORLEVEL%"

if not "%EXIT_CODE%"=="0" (
    echo.
    echo [ERROR] API service exited with code %EXIT_CODE%.
    if not defined NO_PAUSE pause
)
exit /b %EXIT_CODE%
