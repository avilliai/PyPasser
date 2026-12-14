import argparse
import asyncio
import html
import uuid
from urllib.parse import urlsplit

from fastapi import FastAPI, Query
from patchright.async_api import async_playwright
from pydantic import BaseModel
from pypasser.captcha import turnstile

app = FastAPI(title="PyPasser Turnstile API", version="1.0")
tasks: dict[str, dict] = {}
semaphore = asyncio.Semaphore(2)
headless = False


def widget_html(sitekey: str, action: str | None, cdata: str | None) -> str:
    attrs = [f'data-sitekey="{html.escape(sitekey, quote=True)}"']
    if action:
        attrs.append(f'data-action="{html.escape(action, quote=True)}"')
    if cdata:
        attrs.append(f'data-cdata="{html.escape(cdata, quote=True)}"')
    return f'''<!doctype html><html><head><meta charset="utf-8"><style>
    body{{background:#18181b;display:grid;place-items:center;min-height:100vh;margin:0}}
    </style></head><body><div class="cf-turnstile" {' '.join(attrs)}></div>
    <script src="https://challenges.cloudflare.com/turnstile/v0/api.js" async defer></script></body></html>'''


async def run_task(task_id: str, url: str, sitekey: str, action: str | None, cdata: str | None):
    async with semaphore:
        try:
            async with async_playwright() as pw:
                browser = await pw.chromium.launch(headless=headless)
                context = await browser.new_context()
                page = await context.new_page()
                parts = urlsplit(url)
                pattern = url if parts.path not in ("", "/") else f"{parts.scheme}://{parts.netloc}/**"
                await page.route(pattern, lambda route: route.fulfill(status=200, body=widget_html(sitekey, action, cdata), content_type="text/html"))
                await page.goto(url, wait_until="domcontentloaded", timeout=30000)
                result = await turnstile.asolve(page, backend="patchright", attempts=5, timeout=90)
                await context.close()
                await browser.close()
            if result.is_solved and result.response_token:
                tasks[task_id] = {"errorId": 0, "status": "ready", "solution": {"token": result.response_token}}
            else:
                tasks[task_id] = {"errorId": 1, "status": "failed", "errorDescription": "PyPasser could not solve Turnstile"}
        except Exception as exc:
            tasks[task_id] = {"errorId": 1, "status": "failed", "errorDescription": f"{type(exc).__name__}: {exc}"}


@app.get("/")
async def root():
    return {"service": "PyPasser Turnstile API", "status": "ok", "headless": headless}


@app.get("/turnstile")
async def create_turnstile(url: str, sitekey: str, action: str | None = None, cdata: str | None = None):
    task_id = str(uuid.uuid4())
    tasks[task_id] = {"status": "processing"}
    asyncio.create_task(run_task(task_id, url, sitekey, action, cdata))
    return {"errorId": 0, "taskId": task_id}


@app.get("/result")
async def result(id: str = Query(...)):
    return tasks.get(id, {"errorId": 1, "errorDescription": "Invalid task ID"})


if __name__ == "__main__":
    import uvicorn
    parser = argparse.ArgumentParser()
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=5073)
    parser.add_argument("--headless", action="store_true")
    args = parser.parse_args()
    headless = args.headless
    uvicorn.run(app, host=args.host, port=args.port)
