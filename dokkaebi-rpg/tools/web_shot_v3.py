#!/usr/bin/env python3
"""도깨비전: 여명록 v0.3.0 — 웹 빌드 Playwright Chromium(WebGL2) 스크린샷 검수
환경(SwiftShader) 제약상 한 세션 ~60초 안에 끝나도록 A/B/C/D 4개 세션으로 나눠 실행한다.
usage: python3 web_shot_v3.py [A|B|C|D]"""
import os, sys, time, threading, http.server, socketserver, functools
ROOT = "/workspace/work/dokkaebi-rpg/build/web"
OUT = "/workspace/work/dokkaebi-rpg/tools/shots_v3"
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
port = {"A": 8180, "B": 8181, "C": 8182, "D": 8183}.get(session, 8180)
serve(port)
logs, shots = [], []
with sync_playwright() as p:
    args = ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist",
            "--enable-webgl", "--autoplay-policy=no-user-gesture-required"]
    browser = p.chromium.launch(headless=True, args=args)
    page = browser.new_page(viewport={"width": 1280, "height": 720})
    def on_console(m):
        t = f"[{m.type}] {m.text[:240]}"
        logs.append(t)
        if "CONTEXT_LOST" in m.text:
            print("LOG", t, flush=True)
    page.on("console", on_console)
    page.on("pageerror", lambda e: logs.append(f"[pageerror] {str(e)[:300]}"))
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
        shot("01_title")
        click(640, 546, 3.0); shot("02_hud_village")
        click(642, 93, 0.8); shot("03_dungeon_modal")          # 비경 모달
        click(961, 201, 1.7); shot("04_dungeon_flame_start")   # 화염의 비경
        time.sleep(2.3); shot("05_dungeon_flame_battle")
        click(730, 24, 1.0)                                    # 나가기
        click(896, 38, 0.7); shot("06_test_modal")             # TEST 4열
        click(557, 212, 0.3)   # 금전 +100
        click(887, 273, 0.3); click(887, 273, 0.3)  # 제작 도안 4장 x2
        click(392, 334, 0.3)   # 강화석 +30
        click(557, 334, 0.3)   # 돌파석 +10
        click(722, 334, 0.3)   # 영단 지급
        click(722, 212, 0.3)   # 레벨업 +5
        click(722, 273, 0.3)   # 영웅 장비 6부위
        shot("07_test_modal_v3")
        click(557, 395, 0.8); shot("08_offline_modal")         # 오프라인 2시간 시뮬
        click(640, 553, 0.9); shot("09_offline_claimed")
    elif session == "B":
        click(640, 546, 3.0)
        click(896, 38, 0.7)
        click(557, 212, 0.3)   # 금전 +100
        click(887, 273, 0.3); click(887, 273, 0.3)  # 제작 도안 4장 x2
        click(392, 334, 0.3)   # 강화석 +30
        click(557, 334, 0.3)   # 돌파석 +10
        click(722, 334, 0.3)   # 영단 지급
        click(722, 212, 0.3)   # 레벨업 +5
        click(722, 273, 0.3)   # 영웅 장비 6부위
        click(887, 456, 0.7)   # TEST 닫기
        click(1072, 38, 0.8); shot("10_menu_deck_v3")
        click(703, 60, 0.8); shot("11_menu_forge")
        click(383, 320, 0.9); shot("12_menu_forge_crafted")
        click(314, 158, 0.8); shot("13_menu_forge_hero")
        click(792, 60, 0.8); shot("14_menu_market")
        click(628, 205, 0.6); shot("15_menu_market_bought")
        click(1171, 245, 0.6); shot("16_menu_market_sell_gear")
        click(967, 585, 0.6); shot("17_menu_market_selling")
        click(881, 60, 0.7); shot("18_menu_dungeon_tab")
    elif session == "C":
        click(640, 546, 3.0)
        click(760, 93, 4.2); shot("19_sleep_overlay")          # 절전 모드
        click(640, 360, 0.8); shot("20_after_sleep")
        click(642, 93, 0.6); click(961, 337, 2.0); shot("21_dungeon_den")
        time.sleep(2.4); shot("22_dungeon_den_battle")
        click(730, 24, 1.0)
        click(642, 93, 0.6); click(961, 473, 2.0); shot("23_dungeon_tower")
        click(730, 24, 0.8)
    else:
        click(640, 546, 3.0)
        click(896, 38, 0.7)
        click(392, 273, 0.35)  # 전체 외형·탈것 해금
        click(887, 456, 0.6)   # 닫기
        click(1072, 38, 0.8); click(436, 60, 0.7)   # 외형 탭
        click(527, 520, 0.6); shot("24_menu_mount_tiger")
        click(1198, 60, 0.6)
        page.keyboard.down("d")
        time.sleep(1.5); shot("25_mounted_run_right_v3")
        page.keyboard.up("d"); time.sleep(0.5)
        page.keyboard.down("a")
        time.sleep(1.3); shot("26_mounted_run_left_v3")
        page.keyboard.up("a"); time.sleep(0.5)
    browser.close()

print("=== console logs ===")
for l in logs[:30]:
    if "deleteVertexArray" in l or "INVALID_OPERATION: delete" in l:
        continue
    print(l)
print("=== shots ===")
print(",".join(shots))
