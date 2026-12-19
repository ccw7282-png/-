#!/usr/bin/env python3
"""웹 빌드를 로컬 서버로 띄워 Playwright Chromium 으로 실제 화면 스크린샷을 찍는다 (레이아웃 검증용)."""
import os, sys, time, threading, http.server, socketserver, functools, json
ROOT = "/workspace/work/murim-rpg/build/web"
OUT = "/workspace/work/murim-rpg/tools/shots"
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

port = 8137
serve(port)
logs = []
with sync_playwright() as p:
    args = ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist", "--enable-webgl", "--autoplay-policy=no-user-gesture-required"]
    try:
        browser = p.chromium.launch(headless=True, args=args)
    except Exception as e:
        print("launch fallback:", e)
        browser = p.chromium.launch(headless=True)
    page = browser.new_page(viewport={"width": 1280, "height": 720})
    page.on("console", lambda m: logs.append(f"[{m.type}] {m.text[:200]}"))
    page.on("pageerror", lambda e: logs.append(f"[pageerror] {str(e)[:300]}"))
    page.goto(f"http://127.0.0.1:{port}/index.html", wait_until="load")
    page.wait_for_selector("canvas", timeout=20000)
    time.sleep(9)
    def shot(name):
        path = f"{OUT}/{name}.png"
        page.screenshot(path=path)
        print("shot", path)
    shot("01_title")
    # 타이틀 → 무림 입문 (button center 640, 720-210+33)
    page.mouse.click(640, 543); time.sleep(1.5); shot("02_class_select")
    # 첫 카드(무사) 선택
    page.mouse.click(266, 350); time.sleep(1.0); shot("03_class_selected")
    # 시작 버튼 (640, 673)
    page.mouse.click(640, 673); time.sleep(2.5); shot("04_game_start")
    # AUTO 켜기 (1191, 42)
    page.mouse.click(1191, 42); time.sleep(5.0); shot("05_auto_battle")
    page.mouse.click(1191, 42)  # AUTO 끄기
    time.sleep(0.5)
    # 기본 공격 버튼 (1168, 608) 연타 + 스킬
    for _ in range(4):
        page.mouse.click(1168, 608); time.sleep(0.25)
    page.mouse.click(1024, 604); time.sleep(0.6); shot("06_skill_slash")
    # 가방 (1056, 42)
    page.mouse.click(1056, 42); time.sleep(1.5); shot("07_inventory")
    # 첫 행 장착
    page.mouse.click(700, 196); time.sleep(0.8); shot("08_inventory_equipped")
    # 닫기 (773, 636)
    page.mouse.click(773, 636); time.sleep(1.0); shot("09_back_game")
    # 조이스틱 드래그 테스트
    page.mouse.move(150, 568); page.mouse.down(); page.mouse.move(210, 540, steps=5); time.sleep(0.9); shot("10_joystick"); page.mouse.up()
    browser.close()

print("=== console logs ===")
for l in logs[:40]:
    print(l)
