#!/usr/bin/env python3
"""도깨비전: 여명록 v0.4.1 — 신규 K-판타지 BGM 교체 웹 빌드 Playwright(WebGL2) 검수
타이틀 → 인게임 진입 → HUD BGM 토글 ON/OFF 전환을 캡처하고 콘솔 오디오/리소스 오류 0건을 확인한다.
usage: python3 web_shot_v5.py [A|B]"""
import os, sys, time, threading, http.server, socketserver, functools
ROOT = "/workspace/work/dokkaebi-rpg/build/web"
OUT = "/workspace/work/dokkaebi-rpg/tools/shots_v5"
os.makedirs(OUT, exist_ok=True)

class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass

def serve(port):
    handler = functools.partial(Quiet, directory=ROOT)
    socketserver.TCPServer.allow_reuse_address = True
    httpd = socketserver.TCPServer(("127.0.0.1", port), handler)
    threading.Thread(target=httpd.serve_forever, daemon=True).start()
    return httpd

from playwright.sync_api import sync_playwright
session = sys.argv[1] if len(sys.argv) > 1 else "A"
port = {"A": 8194, "B": 8195}.get(session, 8194)
serve(port)
logs, shots, failed = [], [], []
with sync_playwright() as p:
    args = ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist",
            "--enable-webgl", "--autoplay-policy=no-user-gesture-required"]
    browser = p.chromium.launch(headless=True, args=args)
    page = browser.new_page(viewport={"width": 1280, "height": 720})
    def on_console(m):
        t = f"[{m.type}] {m.text[:300]}"
        logs.append(t)
        if "CONTEXT_LOST" in m.text:
            print("LOG", t, flush=True)
    page.on("console", on_console)
    page.on("pageerror", lambda e: logs.append(f"[pageerror] {str(e)[:300]}"))
    page.on("requestfailed", lambda r: failed.append(f"{r.url} :: {r.failure}"))
    page.goto(f"http://127.0.0.1:{port}/index.html", wait_until="load")
    page.wait_for_selector("canvas", timeout=30000)
    time.sleep(10)
    def shot(name):
        path = f"{OUT}/{name}.png"
        page.screenshot(path=path)
        shots.append(name)
        print("shot", name, flush=True)
    def click(x, y, wait=0.55):
        page.mouse.click(x, y)
        time.sleep(wait)
    if session == "A":
        shot("01_title_v041")
        click(640, 546, 3.0); shot("02_hud_village_bgm_on")
        click(810, 93, 0.9); shot("03_hud_bgm_off_toast")
        time.sleep(1.6); shot("04_hud_bgm_off")
        click(810, 93, 0.9); shot("05_hud_bgm_on_again")
        click(1072, 38, 0.8); shot("06_menu_header_v041")
        click(1198, 60, 0.6)
        time.sleep(1.2); shot("07_field_after_menu")
    else:
        click(640, 546, 3.0)
        click(810, 93, 0.8)   # OFF
        click(1072, 38, 0.8); shot("08_menu_bgm_off")
        click(1198, 60, 0.6)
        click(810, 93, 0.8)   # ON
        click(608, 93, 0.8); shot("09_arena_modal_v041")
        click(1003, 574, 0.6)
        time.sleep(1.5); shot("10_hud_bgm_on_final")
    browser.close()

print("=== console logs ===")
bad = []
for l in logs[:60]:
    if "deleteVertexArray" in l or "INVALID_OPERATION: delete" in l:
        continue
    print(l)
for l in logs:
    low = l.lower()
    if l.startswith("[error]") or l.startswith("[pageerror]") or "failed" in low or "audio" in low or "ogg" in low or "mp3" in low or "resource" in low:
        if "deleteVertexArray" in l or "INVALID_OPERATION: delete" in l or "CONTEXT_LOST" in l:
            continue
        bad.append(l)
print("=== failed requests ===")
for f in failed:
    print(f)
print("=== audio/resource/error count ===", len(bad) + len(failed))
for b in bad:
    print("BAD", b)
print("=== shots ===")
print(",".join(shots))
