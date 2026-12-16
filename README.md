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

## HTTP API Service (`api_service.py`)

本仓库内置了基于 FastAPI 的完整 PyPasser HTTP API 服务（[api_service.py](api_service.py)），涵盖 PyPasser 全部 8 种验证码与反爬验证能力，支持一键部署与一键启动，默认监听 `http://127.0.0.1:5072`（浏览器任务默认并发 2、纯 HTTP 任务默认并发 10，交互式文档位于 `/docs`）。

### 1. 一键部署

脚本会自动检测 Python 3.9+、创建 `.venv` 虚拟环境、安装 `PyPasser[vision,speech]` 与 API 依赖（`fastapi`、`uvicorn`、`patchright`，Python 3.13+ 自动补齐 `audioop-lts`）并下载 Patchright Chromium 浏览器：

**Windows：**

```powershell
# 双击运行 deploy.bat，或在终端执行：
.\deploy.bat
```

**Linux / macOS：**

```bash
chmod +x deploy.sh start.sh start-tunnel.sh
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
| `--browser-concurrency` | — | `2` | 浏览器类任务最大并发数（Turnstile / reCAPTCHA V2 / Cloudflare 5 秒盾） |
| `--http-concurrency` | — | `10` | 纯 HTTP 类任务最大并发数（reCAPTCHA V3 / GeeTest V4 / Lemin / ARCaptcha / ArvanCloud） |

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

### 3. API 接口总览

所有任务接口采用统一的**异步提交 + 轮询**模式：调用任务接口立即返回 `{"errorId": 0, "taskId": "..."}`，再用 `GET /result?id=<taskId>` 轮询结果。

| 端点 | 类型 | 必填 Query 参数 | 可选 Query 参数 | `solution` 返回字段 |
|---|---|---|---|---|
| `GET /` | 健康检查 | — | — | 返回 `service`、`status`、`headless`、`endpoints` |
| `GET /turnstile` | 浏览器 | `url`, `sitekey` | `action`, `cdata`, `proxy`, `attempts`(5), `timeout`(90) | `token`（如有还含 `cookies`, `user_agent`） |
| `GET /recaptcha/v3` | 纯 HTTP / 浏览器 | `anchor_url` 或 `url`（二选一） | `proxy`, `timeout`(20) | `token` |
| `GET /recaptcha/v2` | 浏览器 + 语音 | `url` | `sitekey`, `proxy`, `play`(true), `attempts`(3), `timeout`(10) | `token` |
| `GET /geetest/v4` | 纯 HTTP（语音回退） | `captcha_id` | `risk_type`("auto"), `proxy`, `timeout`(20), `lang`("en"), `attempts`(3) | `token`（JSON 字符串）, `seccode`（解析后的对象） |
| `GET /lemin` | 纯 HTTP + CV | `captcha_id`, `domain` | `proxy`, `timeout`(20), `attempts`(3), `jitter`(3.0) | `token`（同 `pv_token`）, `pv_token`, `answer`, `challenge_id` |
| `GET /arcaptcha` | 纯 HTTP + CV / 语音 | `site_key`, `domain` | `proxy`, `timeout`(20), `lang`("fa"), `attempts`(3) | `token` |
| `GET /antibot/cloudflare` | 浏览器 | `url` | `proxy`, `attempts`(3), `timeout`(60) | `cookies`（含 `cf_clearance`）, `user_agent` |
| `GET /antibot/arvancloud` | 纯 HTTP | `url` | `proxy`, `timeout`(30), `attempts`(3) | `cookies`（含 `__arcsjs`）, `user_agent` |
| `GET /result` | 结果轮询 | `id`（`taskId`） | — | 见下方状态说明 |

> **说明**：
> - `GET /recaptcha/v2`：传 `sitekey` 时会自动拦截 `url` 并渲染干净的 `g-recaptcha` 组件；不传 `sitekey` 时直接访问目标 `url` 识别页面里的组件。
> - `GET /antibot/cloudflare`：建议在**有头模式**（不加 `--headless`）下运行，并将返回的 `cookies` 与 `user_agent` 配对用于后续 HTTP 请求。
> - 首次触发离线语音识别（如 reCAPTCHA V2 / GeeTest 语音 / ARCaptcha 语音）时，Vosk 会自动下载对应语言模型并缓存到本地。

#### 轮询接口：`GET /result?id=<taskId>`

- **处理中**：
  ```json
  {
    "status": "processing"
  }
  ```
- **成功（Token 类示例）**：
  ```json
  {
    "errorId": 0,
    "status": "ready",
    "solution": {
      "token": "<response-token>"
    }
  }
  ```
- **成功（Cookie 类示例，如 `/antibot/cloudflare`、`/antibot/arvancloud`）**：
  ```json
  {
    "errorId": 0,
    "status": "ready",
    "solution": {
      "cookies": {
        "cf_clearance": "..."
      },
      "user_agent": "Mozilla/5.0 ..."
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
API_BASE="http://127.0.0.1:5072"

# 1. 健康检查
curl -s "$API_BASE/"

# 2. Cloudflare Turnstile
curl -sG "$API_BASE/turnstile" \
  --data-urlencode "url=https://example.com/login" \
  --data-urlencode "sitekey=0x4AAAAAAAxxxxxxxxxxxxxx"

# 3. reCAPTCHA V3（纯 HTTP 模式）
curl -sG "$API_BASE/recaptcha/v3" \
  --data-urlencode "anchor_url=https://www.google.com/recaptcha/api2/anchor?ar=1&k=..."

# 4. GeeTest V4
curl -sG "$API_BASE/geetest/v4" \
  --data-urlencode "captcha_id=54088bb07d2df3c46b79f80300b0abbe" \
  --data-urlencode "risk_type=auto"

# 5. Lemin Cropped
curl -sG "$API_BASE/lemin" \
  --data-urlencode "captcha_id=CROPPED_xxx" \
  --data-urlencode "domain=https://example.com"

# 6. Cloudflare 5 秒盾（返回 cookies + user_agent）
curl -sG "$API_BASE/antibot/cloudflare" \
  --data-urlencode "url=https://protected-site.com"

# 7. 轮询任意任务结果（替换 <TASK_ID>）
curl -s "$API_BASE/result?id=<TASK_ID>"
```

#### Python (`httpx` 通用轮询函数)

```python
import time
import httpx

API_BASE = "http://127.0.0.1:5072"


def call_pypasser_api(
    endpoint: str,
    params: dict,
    poll_interval: float = 1.5,
    timeout: float = 120.0,
) -> dict:
    with httpx.Client(timeout=30.0) as client:
        # 1. 提交任务
        create_resp = client.get(f"{API_BASE}{endpoint}", params=params).json()
        if create_resp.get("errorId") != 0:
            raise RuntimeError(f"Create task failed: {create_resp}")
        task_id = create_resp["taskId"]

        # 2. 轮询任务结果
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            res = client.get(f"{API_BASE}/result", params={"id": task_id}).json()
            status = res.get("status")
            if status == "ready":
                return res["solution"]
            if status == "failed" or res.get("errorId") == 1:
                raise RuntimeError(res.get("errorDescription", "Task failed"))
            time.sleep(poll_interval)

    raise TimeoutError(f"Timed out waiting for task {task_id}")


if __name__ == "__main__":
    # Turnstile
    ts = call_pypasser_api(
        "/turnstile",
        {"url": "https://example.com/login", "sitekey": "0x4AAAAAAAxxxxxxxxxxxxxx"},
    )
    print("Turnstile token:", ts["token"])

    # GeeTest V4
    gt = call_pypasser_api("/geetest/v4", {"captcha_id": "54088bb07d2df3c46b79f80300b0abbe"})
    print("GeeTest seccode:", gt["seccode"])

    # Cloudflare Interstitial
    cf = call_pypasser_api("/antibot/cloudflare", {"url": "https://protected-site.com"})
    print("CF cookies:", cf["cookies"], "UA:", cf["user_agent"])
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
