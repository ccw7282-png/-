#!/usr/bin/env python3
"""도깨비전: 여명록 — 웹 빌드 Playwright Chromium(WebGL2) 스크린샷 검수
소프트웨어 렌더러(SwiftShader)에서 장시간 세션 시 WebGL 컨텍스트가 끊기는 경우가 있어,
세션을 나눠 짧게 캡처한다. usage: python3 web_shot.py [A|B]"""
import os, sys, time, threading, http.server, socketserver, functools
ROOT = "/workspace/work/dokkaebi-rpg/build/web"
OUT = "/workspace/work/dokkaebi-rpg/tools/shots"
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
port = 8150 if session == "A" else 8151
serve(port)
logs, shots = [], []
with sync_playwright() as p:
    args = ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist",
            "--enable-webgl", "--autoplay-policy=no-user-gesture-required"]
    browser = p.chromium.launch(headless=True, args=args)
    page = browser.new_page(viewport={"width": 1280, "height": 720})
    page.on("console", lambda m: logs.append(f"[{m.type}] {m.text[:240]}"))
    page.on("pageerror", lambda e: logs.append(f"[pageerror] {str(e)[:300]}"))
    page.goto(f"http://127.0.0.1:{port}/index.html", wait_until="load")
    page.wait_for_selector("canvas", timeout=30000)
    time.sleep(11)
    def shot(name):
        path = f"{OUT}/{name}.png"
        page.screenshot(path=path)
        shots.append(name)
        print("shot", path, flush=True)
    def click(x, y, wait=0.6):
        page.mouse.click(x, y)
        time.sleep(wait)

    if session == "A":
        shot("01_title")
        click(640, 546, 3.0); shot("02_village_start")
        click(181, 274, 0.8); shot("03_quest_ult_guide")
        click(1134, 450, 0.45); shot("04_ult_fire")
        time.sleep(1.0)
        click(181, 274, 0.8)   # 보상 수령
        click(181, 274, 4.5); shot("05_auto_battle_village")
        time.sleep(1.5); shot("06_auto_battle_village_b")
        click(1244, 376, 1.5); shot("07_camera_rotated")
        click(1244, 314, 1.2)
        click(181, 274, 0.8)   # 보상 수령 → 상자 퀘스트
        click(181, 274, 4.5); shot("08_chest_guide")
        time.sleep(2.0); shot("09_chest_open")
        click(1072, 38, 0.9); shot("10_menu_deck")
        click(371, 60, 0.7); shot("11_menu_gear")
        click(1198, 60, 0.6)
    else:
        click(640, 546, 3.0)
        # 메뉴 나머지 탭 (짧은 세션)
        click(1072, 38, 0.9)
        click(521, 60, 0.7); shot("12_menu_codex")
        click(671, 60, 0.7); shot("13_menu_outfit")
        click(821, 60, 0.7); shot("14_menu_shop")
        click(1198, 60, 0.6)
        # 구역 이동: 대나무숲
        click(991, 93, 2.8); shot("15_bamboo")
        click(1198, 38, 5.0); shot("16_bamboo_auto_battle")
        # 혈월 제단 → 보스
        click(1207, 93, 5.2); shot("17_altar_boss")
        time.sleep(1.8); shot("18_boss_battle")
        time.sleep(3.4); shot("19_boss_telegraph")
        click(896, 38, 0.9); shot("20_test_modal")
        click(805, 336, 0.5)  # 영웅 장비 지급
        click(474, 336, 0.5)  # 부적 5장
        shot("21_test_modal_actions")
        click(805, 522, 0.6)
        time.sleep(0.8); shot("22_final_battle")
    browser.close()

print("=== console logs ===")
for l in logs[:30]:
    if "deleteVertexArray" in l or "INVALID_OPERATION: delete" in l:
        continue
    print(l)
print("=== shots ===")
print(",".join(shots))
