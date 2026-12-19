#!/usr/bin/env python3
"""도깨비전: 여명록 v0.2.0 — 웹 빌드 Playwright Chromium(WebGL2) 스크린샷 검수
usage: python3 web_shot_v2.py [A|B]"""
import os, sys, time, threading, http.server, socketserver, functools
ROOT = "/workspace/work/dokkaebi-rpg/build/web"
OUT = "/workspace/work/dokkaebi-rpg/tools/shots_v2"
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
port = 8160 if session == "A" else 8161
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
        click(640, 546, 3.0); shot("02_village_hud")
        click(991, 93, 1.0); shot("03_bamboo_banner")
        click(1180, 145, 0.9); shot("04_preset_b")
        click(1198, 38, 4.2); shot("05_auto_battle_bamboo")
        click(1198, 38, 0.6)
        click(1006, 145, 0.5)   # preset A
        click(896, 38, 0.7); shot("06_test_modal")
        click(846, 334, 0.4)    # TEST: 영단 지급
        click(846, 334, 0.4)    # TEST: 영단 지급 x2
        click(640, 334, 0.4)    # TEST: 돌파석 +10
        click(420, 334, 0.4)    # TEST: 강화석 +30
        shot("06b_test_modal_actions")
        click(420, 517, 0.6)    # TEST 닫기
        click(815, 38, 0.8); shot("07_yeongdan_modal")
        click(895, 183, 0.5); shot("08_yeongdan_reveal")
        time.sleep(1.6); shot("09_yeongdan_result")
        click(937, 616, 0.5)    # 영단 모달 닫기
        click(500, 603, 0.6)    # 물약 자동 % 순환
        shot("10_hud_potion_auto")
        # 보스전(제단)에서 프리셋 B 전환 화면
        click(1207, 93, 4.6); shot("11_altar_boss")
    else:
        click(640, 546, 3.0)
        click(896, 38, 0.7)     # TEST
        click(860, 273, 0.4)    # 영웅 장비 6부위
        click(420, 273, 0.4)    # 전체 외형·탈것 해금
        click(420, 334, 0.4)    # 강화석 +30
        click(640, 334, 0.4)    # 돌파석 +10
        click(420, 395, 0.4)    # 문파 공헌도 +100
        click(420, 517, 0.6)    # 닫기
        click(1072, 38, 0.9); shot("12_menu_deck")
        click(300, 60, 0.8); shot("13_menu_gear")
        click(300, 443, 0.5); shot("14_menu_gear_selected")
        click(351, 356, 0.35); click(351, 356, 0.5); shot("15_menu_gear_enhanced")
        click(764, 60, 0.8); shot("16_menu_guild")
        click(479, 276, 0.6); shot("17_menu_guild_trained")
        click(853, 500, 0.5); shot("18_menu_guild_shop_buy")
        click(1198, 60, 0.6)    # 메뉴 닫기
        # 탈것 장착 후 질주
        click(1072, 38, 0.8); click(532, 60, 0.7)   # 외형 탭
        click(527, 520, 0.6); shot("19_menu_mount_tiger")
        click(1198, 60, 0.6)
        page.keyboard.down("d")
        time.sleep(1.4); shot("20_mounted_run_right")
        page.keyboard.up("d"); time.sleep(0.6)
        page.keyboard.down("a")
        time.sleep(1.2); shot("21_mounted_run_left")
        page.keyboard.up("a"); time.sleep(0.8)
    browser.close()

print("=== console logs ===")
for l in logs[:30]:
    if "deleteVertexArray" in l or "INVALID_OPERATION: delete" in l:
        continue
    print(l)
print("=== shots ===")
print(",".join(shots))
