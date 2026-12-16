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

REM Load local .env if present (environment variables take precedence)
if exist "%~dp0.env" (
    for /f "usebackq eol=# tokens=1,* delims==" %%A in ("%~dp0.env") do (
        if /i "%%~A"=="CF_TOKEN" if not defined CF_TOKEN set "CF_TOKEN=%%~B"
        if /i "%%~A"=="TUNNEL_TOKEN" if not defined TUNNEL_TOKEN set "TUNNEL_TOKEN=%%~B"
        if /i "%%~A"=="HOST" if not defined HOST set "HOST=%%~B"
        if /i "%%~A"=="PORT" if not defined PORT set "PORT=%%~B"
        if /i "%%~A"=="HEADLESS" if not defined HEADLESS set "HEADLESS=%%~B"
    )
)

if not defined TUNNEL_TOKEN if defined CF_TOKEN set "TUNNEL_TOKEN=%CF_TOKEN%"
if not defined TUNNEL_TOKEN (
    echo [ERROR] CF_TOKEN ^(or TUNNEL_TOKEN^) is not set.
    echo         Copy .env.example to .env and fill in CF_TOKEN, or set it in your environment.
    if not defined NO_PAUSE pause
    exit /b 1
)

REM Locate cloudflared executable
set "CF_BIN="
where cloudflared >nul 2>nul
if not errorlevel 1 set "CF_BIN=cloudflared"
if not defined CF_BIN if exist "%~dp0cloudflared.exe" set "CF_BIN=%~dp0cloudflared.exe"
if not defined CF_BIN if exist "%ProgramFiles%\cloudflared\cloudflared.exe" set "CF_BIN=%ProgramFiles%\cloudflared\cloudflared.exe"
if not defined CF_BIN if exist "%ProgramFiles(x86)%\cloudflared\cloudflared.exe" set "CF_BIN=%ProgramFiles(x86)%\cloudflared\cloudflared.exe"
if not defined CF_BIN if exist "%LOCALAPPDATA%\cloudflared\cloudflared.exe" set "CF_BIN=%LOCALAPPDATA%\cloudflared\cloudflared.exe"

if not defined CF_BIN (
    echo [ERROR] cloudflared was not found in PATH or standard directories.
    echo         Install it via: winget install --id Cloudflare.cloudflared
    if not defined NO_PAUSE pause
    exit /b 1
)

set "EXTRA_ARGS="
if defined HOST set "EXTRA_ARGS=%EXTRA_ARGS% --host %HOST%"
if defined PORT set "EXTRA_ARGS=%EXTRA_ARGS% --port %PORT%"
if /i "%HEADLESS%"=="1" set "EXTRA_ARGS=%EXTRA_ARGS% --headless"
if /i "%HEADLESS%"=="true" set "EXTRA_ARGS=%EXTRA_ARGS% --headless"

echo ==================================================
echo   PyPasser Turnstile API + Cloudflare Tunnel
echo ==================================================
echo [INFO] Default endpoint: http://127.0.0.1:5072
echo [INFO] Interactive docs: http://127.0.0.1:5072/docs
echo [INFO] Starting cloudflared tunnel (using TUNNEL_TOKEN)...
echo [INFO] Press Ctrl+C to stop both services.
echo.

start /B "" "%CF_BIN%" tunnel run
"%VENV_PY%" "%~dp0api_service.py" %EXTRA_ARGS% %*
set "EXIT_CODE=%ERRORLEVEL%"

if not "%EXIT_CODE%"=="0" (
    echo.
    echo [ERROR] API service exited with code %EXIT_CODE%.
    if not defined NO_PAUSE pause
)
exit /b %EXIT_CODE%
