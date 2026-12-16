<p align="center">
  <h1 align="center">PyPasser</h1>
  <p align="center">
    Free, open-source CAPTCHA solver for Python (no paid APIs) — solve reCAPTCHA (V2, V3), GeeTest V4, Lemin, Cloudflare Turnstile, ARCaptcha, and anti-bot walls via pure HTTP requests and browser automation.
  </p>
  <p align="center">
    <a href="https://pypi.org/project/PyPasser/"><img src="https://img.shields.io/pypi/v/PyPasser?color=blue" alt="PyPI"></a>
    <img alt="Python Version from PEP 621 TOML" src="https://img.shields.io/python/required-version-toml?tomlFilePath=https%3A%2F%2Fraw.githubusercontent.com%2FxHossein%2FPyPasser%2Frefs%2Fheads%2Fmaster%2Fpyproject.toml">
    <img alt="PyPI Downloads" src="https://img.shields.io/pypi/dm/pypasser">
    <a href="https://github.com/xHossein/PyPasser/blob/master/LICENSE"><img src="https://img.shields.io/github/license/xHossein/PyPasser" alt="License"></a>
    <a href="https://xhossein.github.io/PyPasser/"><img src="https://img.shields.io/badge/docs-GitHub_Pages-blue.svg" alt="Documentation"></a>
  </p>
</p>

---

<p align="center"><img src="docs/assets/banner.png" alt="PyPasser"></p>

**PyPasser** is a free, open-source Python library for bypassing and solving CAPTCHAs and clearing anti-bot interstitial challenges.

Its main feature is solving **pure HTTP challenges** — such as reCAPTCHA V3, GeeTest V4, and Lemin Cropped — without launching a browser or running a JavaScript engine. For challenges that require a browser (reCAPTCHA V2, Cloudflare Turnstile, anti-bot walls), it drives stealth automation engines like [Patchright](https://github.com/Kaliiiiiiiiii-Vinyzu/patchright) or Playwright and extracts tokens and clearance cookies for subsequent HTTP replay.

> 📖 **Full Documentation & API Guides**: **[https://xhossein.github.io/PyPasser/](https://xhossein.github.io/PyPasser/)**

---

## Supported Solvers

| Target | Method | Browser Needed? | Documentation |
|---|---|:---:|---|
| **reCAPTCHA V3** | Pure HTTP anchor token forge | **No** | [reCAPTCHA V3 Guide](https://xhossein.github.io/PyPasser/solvers/recaptcha-v3/) |
| **reCAPTCHA V2** | Checkbox + offline Vosk audio transcription | Yes | [reCAPTCHA V2 Guide](https://xhossein.github.io/PyPasser/solvers/recaptcha-v2/) |
| **GeeTest V4** | Pure HTTP wire protocol (all 8 risk types + voice fallback) | **No** | [GeeTest V4 Guide](https://xhossein.github.io/PyPasser/solvers/geetest-v4/) |
| **Lemin Cropped** | Pure HTTP + local Computer Vision contour match | **No** | [Lemin Cropped Guide](https://xhossein.github.io/PyPasser/solvers/lemin-cropped/) |
| **Cloudflare Turnstile** | Embedded & managed challenge automation | Yes | [Turnstile Guide](https://xhossein.github.io/PyPasser/solvers/turnstile/) |
| **ARCaptcha** | Pure HTTP puzzle CV + Persian Vosk voice fallback | **No** | [ARCaptcha Guide](https://xhossein.github.io/PyPasser/solvers/arcaptcha/) |
| **Cloudflare Interstitial** | "Just a moment..." wall clearance → `cf_clearance` cookie | Yes | [Cloudflare Interstitial Guide](https://xhossein.github.io/PyPasser/antibots/cloudflare/) |
| **ArvanCloud Interstitial** | Pure HTTP JSFuck decoder → `__arcsjs` cookies | **No** | [ArvanCloud Interstitial Guide](https://xhossein.github.io/PyPasser/antibots/arvancloud/) |

---

## Installation

```bash
pip install PyPasser
```

Install capability extras depending on the solvers you use:

```bash
pip install "PyPasser[stealth,speech]"        # Browser solves + audio (V2, Turnstile)
pip install "PyPasser[stealth,speech,vision]" # + ARCaptcha, GeeTest, Lemin
pip install "PyPasser[all]"                   # Everything bundled
```

If using browser automation, install the recommended stealth browser engine:

```bash
patchright install chromium
```

👉 See [Installation Guide](https://xhossein.github.io/PyPasser/getting-started/installation/) for speech models and browser setup.

---

## Turnstile HTTP API Service (`api_service.py`)

本仓库内置了基于 FastAPI 的 Cloudflare Turnstile HTTP API 服务（[api_service.py](api_service.py)），支持一键部署与一键启动，默认监听 `http://127.0.0.1:5072`（并发上限为 2，交互式文档位于 `/docs`）。

### 1. 一键部署

脚本会自动检测 Python 3.9+、创建 `.venv` 虚拟环境、安装 `PyPasser[vision]` 与 API 依赖（`fastapi`、`uvicorn`、`patchright`）并下载 Patchright Chromium 浏览器：

**Windows：**

```powershell
# 双击运行 deploy.bat，或在终端执行：
.\deploy.bat
```

**Linux / macOS：**

```bash
chmod +x deploy.sh start.sh
./deploy.sh
```

> Linux 服务器如缺少 Chromium 系统共享库且脚本未自动使用 sudo 安装，请手动执行：
> `sudo .venv/bin/python -m patchright install-deps chromium`

### 2. 一键启动

**Windows：**

```powershell
# 默认启动（127.0.0.1:5072，有头模式）
.\start.bat

# 自定义监听地址、端口与无头模式
.\start.bat --host 0.0.0.0 --port 5072 --headless
```

**Linux / macOS：**

```bash
# 默认启动（127.0.0.1:5072，有头模式）
./start.sh

# 自定义监听地址、端口与无头模式
./start.sh --host 0.0.0.0 --port 5072 --headless

# 也支持通过环境变量传参
HOST=0.0.0.0 PORT=8000 HEADLESS=1 ./start.sh
```

| 参数 | 环境变量 | 默认值 | 说明 |
|---|---|---|---|
| `--host` | `HOST` | `127.0.0.1` | 服务监听地址（对外访问可设为 `0.0.0.0`） |
| `--port` | `PORT` | `5072` | 服务监听端口 |
| `--headless` | `HEADLESS=1` / `true` | `false` | 启用浏览器无头模式（Linux 无桌面环境建议开启或配合 `xvfb-run`） |

#### 配合 Cloudflare Tunnel 启动（不写入明文 Token）

如需同时启动本地 API 服务与 Cloudflare Tunnel，可将 [.env.example](.env.example) 复制为本地 `.env`（已被 `.gitignore` 忽略），填入自己的 `CF_TOKEN` 后运行：

```powershell
# Windows
copy .env.example .env
# 编辑 .env 填入 CF_TOKEN 后启动：
.\start-tunnel.bat
```

```bash
# Linux / macOS
cp .env.example .env
# 编辑 .env 填入 CF_TOKEN 后启动：
chmod +x start-tunnel.sh
./start-tunnel.sh
```

### 3. API 接口说明

#### ① 健康检查：`GET /`

查询服务运行状态及当前无头模式配置。

```json
{
  "service": "PyPasser Turnstile API",
  "status": "ok",
  "headless": false
}
```

#### ② 创建任务：`GET /turnstile`

提交一个异步 Turnstile 任务，立即返回 `taskId`。

| Query 参数 | 类型 | 必填 | 说明 |
|---|---|:---:|---|
| `url` | `string` | 是 | 目标页面的完整 URL（例如 `https://example.com/login`） |
| `sitekey` | `string` | 是 | 页面上的 Turnstile `data-sitekey` |
| `action` | `string` | 否 | 可选的 Turnstile `data-action` |
| `cdata` | `string` | 否 | 可选的 Turnstile `data-cdata` |

返回示例：

```json
{
  "errorId": 0,
  "taskId": "550e8400-e29b-41d4-a716-446655440000"
}
```

#### ③ 查询结果：`GET /result`

根据 `taskId` 轮询任务执行状态与结果。

| Query 参数 | 类型 | 必填 | 说明 |
|---|---|:---:|---|
| `id` | `string` | 是 | `/turnstile` 返回的 `taskId` |

返回示例：

- **处理中**：
  ```json
  {
    "status": "processing"
  }
  ```
- **成功**：
  ```json
  {
    "errorId": 0,
    "status": "ready",
    "solution": {
      "token": "<turnstile-response-token>"
    }
  }
  ```
- **失败**：
  ```json
  {
    "errorId": 1,
    "status": "failed",
    "errorDescription": "PyPasser could not solve Turnstile"
  }
  ```
- **无效 Task ID**：
  ```json
  {
    "errorId": 1,
    "errorDescription": "Invalid task ID"
  }
  ```

### 4. API 调用示例

#### cURL

```bash
# 1. 健康检查
curl "http://127.0.0.1:5072/"

# 2. 创建任务（注意对 url 等参数进行 URL 编码）
curl -G "http://127.0.0.1:5072/turnstile" \
  --data-urlencode "url=https://example.com/login" \
  --data-urlencode "sitekey=0x4AAAAAAAxxxxxxxxxxxxxx"

# 3. 轮询结果（将 <TASK_ID> 替换为上一步返回的 taskId）
curl "http://127.0.0.1:5072/result?id=<TASK_ID>"
```

#### Python (`httpx`)

```python
import time
import httpx

API_BASE = "http://127.0.0.1:5072"


def get_turnstile_token(
    url: str,
    sitekey: str,
    action: str | None = None,
    cdata: str | None = None,
    poll_interval: float = 1.5,
    timeout: float = 120.0,
) -> str:
    params = {"url": url, "sitekey": sitekey}
    if action:
        params["action"] = action
    if cdata:
        params["cdata"] = cdata

    with httpx.Client(timeout=30.0) as client:
        # 1. 提交任务
        create_resp = client.get(f"{API_BASE}/turnstile", params=params).json()
        if create_resp.get("errorId") != 0:
            raise RuntimeError(f"Create task failed: {create_resp}")
        task_id = create_resp["taskId"]

        # 2. 轮询任务结果
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            res = client.get(f"{API_BASE}/result", params={"id": task_id}).json()
            status = res.get("status")
            if status == "ready":
                return res["solution"]["token"]
            if status == "failed" or res.get("errorId") == 1:
                raise RuntimeError(res.get("errorDescription", "Task failed"))
            time.sleep(poll_interval)

    raise TimeoutError(f"Timed out waiting for task {task_id}")


if __name__ == "__main__":
    token = get_turnstile_token(
        url="https://example.com/login",
        sitekey="0x4AAAAAAAxxxxxxxxxxxxxx",
    )
    print("Token:", token)
```

---

## Quick Examples

### 1. Pure HTTP Solving (No Browser)

```python
from pypasser.captcha import lemin, geetest, recaptcha

# Lemin Cropped jigsaw puzzle
result = lemin.solve(
    captcha_id="CROPPED_3dfdd5c_d1872b526b794d83ba3b365eb15a200b",
    domain="https://2captcha.com",
)
if result.is_solved:
    print("Lemin pv_token:", result.response_token["pv_token"])

# GeeTest V4 (Auto-detects risk type: slide, ai, match, voice, etc.)
gt_result = geetest.v4.solve("54088bb07d2df3c46b79f80300b0abbe", risk_type="auto")
if gt_result.is_solved:
    print("GeeTest seccode:", gt_result.response_token)

# reCAPTCHA V3
v3_result = recaptcha.v3.solve("https://www.google.com/recaptcha/api2/anchor?ar=1&k=...")
if v3_result.is_solved:
    print("V3 token:", v3_result.response_token)
```

### 2. Browser Automation (Turnstile & V2)

```python
from patchright.sync_api import sync_playwright
from pypasser.captcha import turnstile

with sync_playwright() as pw:
    page = pw.chromium.launch(headless=False).new_page()
    page.goto("https://example.com/with-turnstile")
    result = turnstile.solve(page)
    print("Turnstile token:", result.response_token)
```

### 3. Anti-Bot Clearance & HTTP Cookie Replay

```python
import httpx
from patchright.sync_api import sync_playwright
from pypasser.antibot import cloudflare

url = "https://protected-site.com"

# 1. Clear wall in browser
with sync_playwright() as pw:
    page = pw.chromium.launch(headless=False).new_page()
    page.goto(url)
    result = cloudflare.solve(page, timeout=60)

# 2. Replay cookies over plain HTTP (no browser)
headers = {"User-Agent": result.user_agent}
with httpx.Client(cookies=result.cookies, headers=headers) as client:
    response = client.get(url)
    print("Status:", response.status_code)
```

👉 See [Quickstart Guide](https://xhossein.github.io/PyPasser/getting-started/quickstart/) for async examples and Playwright injection.

---

## Live Benchmark

All solvers are continuously verified against live production endpoints:

```text
+-----------------------------------------+------------+---------------------------+--------+-----------+
| target                                  | browser    | strategy                  | result | bypass    |
+-----------------------------------------+------------+---------------------------+--------+-----------+
| reCAPTCHA V2 (all variants)             | patchright | v2                        | PASS   | 4.1s–7.6s |
| reCAPTCHA V3 & Enterprise               | (HTTP Req) | v3                        | PASS   |      1.2s |
| Cloudflare Turnstile                    | patchright | turnstile                 | PASS   |      5.6s |
| Cloudflare interstitial (steamdb.info)  | patchright | CF interstitial (antibot) | PASS   |      8.9s |
| ArvanCloud interstitial (esale.ikco.ir) | (HTTP Req) | AC interstitial (antibot) | PASS   |      1.4s |
| ARCaptcha (puzzle, hidden, voice)       | (HTTP Req) | arcaptcha                 | PASS   | 0.6s–7.6s |
| GeeTest V4 (all 8 risk types + auto)    | (HTTP Req) | geetest                   | PASS   | 1.1s–5.1s |
| Lemin cropped (2captcha demo)           | (HTTP Req) | lemin                     | PASS   |      3.7s |
+-----------------------------------------+------------+---------------------------+--------+-----------+
```

Run benchmarks locally:

```bash
python benchmark/run.py
python benchmark/run_async.py
```

👉 See full benchmark details and CLI flags in the [Benchmark Documentation](https://xhossein.github.io/PyPasser/benchmark/).

---

## Documentation Links

- 📚 **[Documentation Home](https://xhossein.github.io/PyPasser/)**
- 🚀 **[Getting Started & Installation](https://xhossein.github.io/PyPasser/getting-started/installation/)**
- 🛡️ **[CAPTCHA Solvers Guide](https://xhossein.github.io/PyPasser/solvers/)**
- 🧱 **[Anti-Bot Interstitials & Replay](https://xhossein.github.io/PyPasser/antibots/)**
- 📊 **[Live Benchmarks](https://xhossein.github.io/PyPasser/benchmark/)**
- ⚙️ **[API Reference (`SolverResult` & Exceptions)](https://xhossein.github.io/PyPasser/api/structs/)**

---

## License

[MIT](LICENSE) © [xHossein](https://github.com/xHossein)

---

## Disclaimer

**This project is intended strictly for educational, research, and authorized testing purposes. The authors and contributors assume no liability for misuse, damages, or violations of third-party Terms of Service. Users are solely responsible for ensuring compliance with all applicable laws and website policies.**
