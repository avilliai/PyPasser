from __future__ import annotations

import argparse
import asyncio
import html
import json
import uuid
from collections.abc import AsyncIterator, Awaitable, Callable
from contextlib import asynccontextmanager
from typing import Any
from urllib.parse import unquote, urlsplit

from fastapi import FastAPI, HTTPException, Query
from patchright.async_api import async_playwright
from pypasser.antibot import arvancloud, cloudflare
from pypasser.captcha import arcaptcha, geetest, lemin, recaptcha, turnstile
from pypasser.structs import SolverResult

app = FastAPI(title="PyPasser API", version="2.0")

MAX_TASKS = 1000
tasks: dict[str, dict[str, Any]] = {}
browser_semaphore = asyncio.Semaphore(2)
http_semaphore = asyncio.Semaphore(10)
headless = False


def _playwright_proxy(proxy: str | None) -> dict[str, str] | None:
    if not proxy:
        return None
    parts = urlsplit(proxy)
    if not parts.scheme or not parts.hostname:
        return {"server": proxy}
    host = f"[{parts.hostname}]" if ":" in parts.hostname else parts.hostname
    server = f"{parts.scheme}://{host}" + (f":{parts.port}" if parts.port else "")
    cfg: dict[str, str] = {"server": server}
    if parts.username is not None:
        cfg["username"] = unquote(parts.username)
    if parts.password is not None:
        cfg["password"] = unquote(parts.password)
    return cfg


def _route_pattern(url: str) -> str:
    parts = urlsplit(url)
    return url if parts.path not in ("", "/") else f"{parts.scheme}://{parts.netloc}/**"


def turnstile_widget_html(sitekey: str, action: str | None, cdata: str | None) -> str:
    attrs = [f'data-sitekey="{html.escape(sitekey, quote=True)}"']
    if action:
        attrs.append(f'data-action="{html.escape(action, quote=True)}"')
    if cdata:
        attrs.append(f'data-cdata="{html.escape(cdata, quote=True)}"')
    return (
        "<!doctype html><html><head><meta charset=\"utf-8\"><style>"
        "body{background:#18181b;display:grid;place-items:center;min-height:100vh;margin:0}"
        f"</style></head><body><div class=\"cf-turnstile\" {' '.join(attrs)}></div>"
        "<script src=\"https://challenges.cloudflare.com/turnstile/v0/api.js\" async defer></script>"
        "</body></html>"
    )


def recaptcha_v2_widget_html(sitekey: str) -> str:
    escaped = html.escape(sitekey, quote=True)
    return (
        "<!doctype html><html><head><meta charset=\"utf-8\"><style>"
        "body{background:#18181b;display:grid;place-items:center;min-height:100vh;margin:0}"
        f"</style></head><body><div class=\"g-recaptcha\" data-sitekey=\"{escaped}\"></div>"
        "<script src=\"https://www.google.com/recaptcha/api.js\" async defer></script>"
        "</body></html>"
    )


@asynccontextmanager
async def open_browser_page(proxy: str | None = None) -> AsyncIterator[Any]:
    launch_kwargs: dict[str, Any] = {"headless": headless}
    pw_proxy = _playwright_proxy(proxy)
    if pw_proxy:
        launch_kwargs["proxy"] = pw_proxy

    async with async_playwright() as pw:
        browser = await pw.chromium.launch(**launch_kwargs)
        context = await browser.new_context()
        try:
            page = await context.new_page()
            yield page
        finally:
            await context.close()
            await browser.close()


def _register_task() -> str:
    if len(tasks) >= MAX_TASKS:
        for old_id in list(tasks.keys()):
            if tasks[old_id].get("status") != "processing":
                tasks.pop(old_id, None)
                if len(tasks) < MAX_TASKS:
                    break
    task_id = str(uuid.uuid4())
    tasks[task_id] = {"status": "processing"}
    return task_id


def _format_solution(result: SolverResult, *, parse_json_token: bool = False) -> dict[str, Any]:
    solution: dict[str, Any] = {}
    token = result.response_token
    if isinstance(token, dict):
        if "pv_token" in token:
            solution["token"] = token["pv_token"]
        solution.update(token)
    elif token is not None:
        solution["token"] = token
        if parse_json_token:
            try:
                solution["seccode"] = json.loads(token)
            except json.JSONDecodeError:
                pass
    if result.cookies is not None:
        solution["cookies"] = result.cookies
    if result.user_agent is not None:
        solution["user_agent"] = result.user_agent
    return solution


async def _run_solver_task(
    task_id: str,
    semaphore: asyncio.Semaphore,
    solver_name: str,
    runner: Callable[[], Awaitable[SolverResult]],
    *,
    require_cookies: bool = False,
    parse_json_token: bool = False,
) -> None:
    async with semaphore:
        try:
            result = await runner()
            has_payload = bool(result.cookies) if require_cookies else bool(result.response_token)
            if result.is_solved and has_payload:
                tasks[task_id] = {
                    "errorId": 0,
                    "status": "ready",
                    "solution": _format_solution(result, parse_json_token=parse_json_token),
                }
            else:
                tasks[task_id] = {
                    "errorId": 1,
                    "status": "failed",
                    "errorDescription": f"PyPasser could not solve {solver_name}",
                }
        except Exception as exc:
            tasks[task_id] = {
                "errorId": 1,
                "status": "failed",
                "errorDescription": f"{type(exc).__name__}: {exc}",
            }


def _enqueue(
    semaphore: asyncio.Semaphore,
    solver_name: str,
    runner: Callable[[], Awaitable[SolverResult]],
    *,
    require_cookies: bool = False,
    parse_json_token: bool = False,
) -> dict[str, Any]:
    task_id = _register_task()
    asyncio.create_task(
        _run_solver_task(
            task_id,
            semaphore,
            solver_name,
            runner,
            require_cookies=require_cookies,
            parse_json_token=parse_json_token,
        )
    )
    return {"errorId": 0, "taskId": task_id}


@app.get("/")
async def root() -> dict[str, Any]:
    return {
        "service": "PyPasser API",
        "status": "ok",
        "headless": headless,
        "endpoints": [
            "/turnstile",
            "/recaptcha/v3",
            "/recaptcha/v2",
            "/geetest/v4",
            "/lemin",
            "/arcaptcha",
            "/antibot/cloudflare",
            "/antibot/arvancloud",
            "/result",
        ],
    }


@app.get("/turnstile")
async def create_turnstile(
    url: str,
    sitekey: str,
    action: str | None = None,
    cdata: str | None = None,
    proxy: str | None = None,
    attempts: int = Query(5, ge=1, le=20),
    timeout: float = Query(90.0, gt=0, le=300),
) -> dict[str, Any]:
    async def runner() -> SolverResult:
        async with open_browser_page(proxy=proxy) as page:
            await page.route(
                _route_pattern(url),
                lambda route: route.fulfill(
                    status=200,
                    body=turnstile_widget_html(sitekey, action, cdata),
                    content_type="text/html",
                ),
            )
            await page.goto(url, wait_until="domcontentloaded", timeout=30000)
            return await turnstile.asolve(
                page, backend="patchright", attempts=attempts, timeout=timeout
            )

    return _enqueue(browser_semaphore, "Turnstile", runner)


@app.get("/recaptcha/v3")
async def create_recaptcha_v3(
    anchor_url: str | None = None,
    url: str | None = None,
    proxy: str | None = None,
    timeout: float = Query(20.0, gt=0, le=300),
) -> dict[str, Any]:
    if not anchor_url and not url:
        raise HTTPException(
            status_code=422,
            detail="Provide either anchor_url (HTTP mode) or url (page mode).",
        )
    if anchor_url and url:
        raise HTTPException(
            status_code=422,
            detail="Provide either anchor_url or url, not both.",
        )

    if anchor_url:
        async def http_runner() -> SolverResult:
            return await recaptcha.v3.asolve(
                anchor_url=anchor_url, proxy=proxy, timeout=timeout
            )

        return _enqueue(http_semaphore, "reCAPTCHA V3", http_runner)

    assert url is not None

    async def page_runner() -> SolverResult:
        async with open_browser_page(proxy=proxy) as page:
            await page.goto(url, wait_until="domcontentloaded", timeout=30000)
            return await recaptcha.v3.asolve(page=page, timeout=timeout)

    return _enqueue(browser_semaphore, "reCAPTCHA V3", page_runner)


@app.get("/recaptcha/v2")
async def create_recaptcha_v2(
    url: str,
    sitekey: str | None = None,
    proxy: str | None = None,
    play: bool = True,
    attempts: int = Query(3, ge=1, le=20),
    timeout: float = Query(10.0, gt=0, le=120),
) -> dict[str, Any]:
    async def runner() -> SolverResult:
        async with open_browser_page(proxy=proxy) as page:
            if sitekey:
                await page.route(
                    _route_pattern(url),
                    lambda route: route.fulfill(
                        status=200,
                        body=recaptcha_v2_widget_html(sitekey),
                        content_type="text/html",
                    ),
                )
            await page.goto(url, wait_until="domcontentloaded", timeout=30000)
            return await recaptcha.v2.asolve(
                page, backend="patchright", play=play, attempts=attempts, timeout=timeout
            )

    return _enqueue(browser_semaphore, "reCAPTCHA V2", runner)


@app.get("/geetest/v4")
async def create_geetest_v4(
    captcha_id: str,
    risk_type: str = "auto",
    proxy: str | None = None,
    timeout: float = Query(20.0, gt=0, le=300),
    lang: str = "en",
    attempts: int = Query(3, ge=1, le=20),
) -> dict[str, Any]:
    async def runner() -> SolverResult:
        return await geetest.v4.asolve(
            captcha_id,
            risk_type=risk_type,
            proxy=proxy,
            timeout=timeout,
            lang=lang,
            attempts=attempts,
        )

    return _enqueue(http_semaphore, "GeeTest V4", runner, parse_json_token=True)


@app.get("/lemin")
async def create_lemin(
    captcha_id: str,
    domain: str,
    proxy: str | None = None,
    timeout: float = Query(20.0, gt=0, le=300),
    attempts: int = Query(3, ge=1, le=20),
    jitter: float = Query(3.0, ge=0.0, le=50.0),
) -> dict[str, Any]:
    async def runner() -> SolverResult:
        return await lemin.asolve(
            captcha_id,
            domain=domain,
            proxy=proxy,
            timeout=timeout,
            attempts=attempts,
            jitter=jitter,
        )

    return _enqueue(http_semaphore, "Lemin Cropped", runner)


@app.get("/arcaptcha")
async def create_arcaptcha(
    site_key: str,
    domain: str,
    proxy: str | None = None,
    timeout: float = Query(20.0, gt=0, le=300),
    lang: str = "fa",
    attempts: int = Query(3, ge=1, le=20),
) -> dict[str, Any]:
    async def runner() -> SolverResult:
        return await arcaptcha.asolve(
            site_key,
            domain=domain,
            proxy=proxy,
            timeout=timeout,
            lang=lang,
            attempts=attempts,
        )

    return _enqueue(http_semaphore, "ARCaptcha", runner)


@app.get("/antibot/cloudflare")
async def create_cloudflare_antibot(
    url: str,
    proxy: str | None = None,
    attempts: int = Query(3, ge=1, le=20),
    timeout: float = Query(60.0, gt=0, le=300),
) -> dict[str, Any]:
    async def runner() -> SolverResult:
        async with open_browser_page(proxy=proxy) as page:
            await page.goto(url, wait_until="domcontentloaded", timeout=30000)
            return await cloudflare.asolve(
                page, backend="patchright", attempts=attempts, timeout=timeout
            )

    return _enqueue(
        browser_semaphore, "Cloudflare Interstitial", runner, require_cookies=True
    )


@app.get("/antibot/arvancloud")
async def create_arvancloud_antibot(
    url: str,
    proxy: str | None = None,
    timeout: float = Query(30.0, gt=0, le=300),
    attempts: int = Query(3, ge=1, le=20),
) -> dict[str, Any]:
    async def runner() -> SolverResult:
        return await arvancloud.asolve(
            url, proxy=proxy, timeout=timeout, attempts=attempts
        )

    return _enqueue(
        http_semaphore, "ArvanCloud Interstitial", runner, require_cookies=True
    )


@app.get("/result")
async def result(id: str = Query(...)) -> dict[str, Any]:
    return tasks.get(id, {"errorId": 1, "errorDescription": "Invalid task ID"})


if __name__ == "__main__":
    import uvicorn

    parser = argparse.ArgumentParser(description="PyPasser HTTP API Server")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=5072)
    parser.add_argument("--headless", action="store_true")
    parser.add_argument("--browser-concurrency", type=int, default=2)
    parser.add_argument("--http-concurrency", type=int, default=10)
    args = parser.parse_args()

    headless = args.headless
    browser_semaphore = asyncio.Semaphore(max(1, args.browser_concurrency))
    http_semaphore = asyncio.Semaphore(max(1, args.http_concurrency))
    uvicorn.run(app, host=args.host, port=args.port)
