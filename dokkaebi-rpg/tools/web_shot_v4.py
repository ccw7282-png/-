#!/usr/bin/env python3
"""도깨비전: 여명록 v0.4.0 — 웹 빌드 Playwright Chromium(WebGL2) 스크린샷 검수
환경(SwiftShader) 제약상 한 세션 ~60초 안에 끝나도록 A/B/C/D 4개 세션으로 나눠 실행한다.
usage: python3 web_shot_v4.py [A|B|C|D]"""
import os, sys, time, threading, http.server, socketserver, functools
ROOT = "/workspace/work/dokkaebi-rpg/build/web"
OUT = "/workspace/work/dokkaebi-rpg/tools/shots_v4"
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
port = {"A": 8190, "B": 8191, "C": 8192, "D": 8193}.get(session, 8190)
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
    # TEST modal 공통 지급 (v0.4: 4열 24버튼, rows 166/227/288/349/410/471, cols 385/555/725/895)
    def test_gifts(extra=True, skills=True):
        click(896, 38, 0.7)
        click(385, 166, 0.3)   # 엽전 +10,000
        click(555, 166, 0.3)   # 금전 +100
        click(725, 166, 0.3)   # 레벨업 +5
        if skills:
            click(895, 166, 0.3)   # 전체 도술 해금
        click(725, 227, 0.3)   # 영웅 장비 6부위
        click(895, 227, 0.3)   # 제작 도안 4장
        click(385, 288, 0.3)   # 강화석 +30
        click(555, 288, 0.3)   # 돌파석 +10
        click(725, 288, 0.3)   # 영단 지급
        click(895, 288, 0.3)   # 문파 공헌도 +100
        click(895, 288, 0.3)   # 공헌도 한 번 더
        if extra:
            click(895, 410, 0.3)   # 도술 조각 +30
            click(895, 410, 0.3)
            click(385, 471, 0.3)   # 기운석 +20
            click(385, 471, 0.3)
            click(555, 471, 0.3)   # 무용의 증표 +10
            click(555, 471, 0.3)

    if session == "A":
        shot("01_title")
        click(640, 546, 3.0); shot("02_hud_village")
        test_gifts(True)
        shot("03_test_modal_v4")
        click(895, 471, 0.6)   # TEST 닫기
        click(608, 93, 0.9); shot("04_arena_modal")          # HUD [전장]
        click(961, 264, 1.8); shot("05_arena_defense_start")  # 결계지 수호전 입장
        time.sleep(3.4); shot("06_arena_defense_battle")
        time.sleep(2.4); shot("07_arena_defense_wave2")
        click(730, 24, 0.9)                                   # 나가기
    elif session == "B":
        click(640, 546, 3.0)
        test_gifts(True)
        click(895, 471, 0.6)
        click(608, 93, 0.9); click(961, 434, 1.5); shot("08_arena_relic_start")   # 유물 쟁탈전 입장
        time.sleep(1.3); shot("09_arena_relic_carry")
        time.sleep(2.8); shot("10_arena_relic_battle")
        click(730, 24, 0.9)                                   # 나가기
        click(1072, 38, 0.8); click(777, 61, 0.8); shot("11_menu_skill_tab")       # 도술 탭
        click(375, 217, 0.55); click(764, 217, 0.55); shot("12_menu_skill_breakthrough")  # 돌파 2회
        click(1035, 356, 0.6); shot("13_menu_skill_awaken")     # 도술 각성
        click(847, 61, 0.8); shot("14_menu_gi_tab")             # 기운 탭
        click(508, 235, 0.45); click(508, 335, 0.45); click(508, 535, 0.45)
        click(1150, 220, 0.6); shot("15_menu_gi_inner")         # 기운 노드 해금 + 내면의 길 감정
        click(1030, 220, 0.5)                                   # 잠금
        click(783, 644, 0.7); shot("16_menu_gi_reroll")         # 잠금 제외 전체 리롤
    elif session == "C":
        click(640, 546, 3.0)
        test_gifts(True, False)
        click(895, 471, 0.6)
        click(1072, 38, 0.8); click(497, 61, 0.8); shot("17_menu_guild_v4")        # 문파 탭
        click(1148, 393, 0.7); shot("18_menu_guild_skill_shop")                    # 특수 도술 페이지
        click(767, 514, 0.8); shot("19_menu_guild_skill_unlocked")                 # 특수 도술 해금
        click(1020, 393, 0.6); click(855, 450, 0.6); shot("20_menu_guild_exchange")  # 재료 교환
        click(707, 61, 0.8); shot("21_menu_dungeon_v4")                            # 비경 탭 (3종+칩)
        click(329, 155, 0.7); shot("22_menu_arena_tab")                            # 문파 전장 2종
        click(1131, 513, 1.8); shot("23_arena_relic_from_menu")                    # 유물 쟁탈전 (메뉴 입장)
        time.sleep(2.6); shot("24_arena_relic_combat")
        click(730, 24, 0.9)
    else:
        click(640, 546, 3.0)
        test_gifts(False)
        click(895, 471, 0.6)
        click(488, 93, 0.8); shot("25_dungeon_modal_v4")                            # HUD [비경] 모달
        click(100, 650, 0.7)                                                        # 닫기(바깥)
        time.sleep(2.2); shot("26_field_battle_v4")
        click(1072, 38, 0.8); click(57, 61, 0.7); shot("27_menu_deck_v4")          # 스킬 덱 탭
        click(1198, 60, 0.6)
        click(728, 93, 0.8); shot("28_sleep_v4")                                    # 절전
        click(640, 360, 0.7)
        click(608, 93, 0.8); shot("29_arena_modal_v4")
        click(1003, 574, 0.6)                                                       # 닫기
    browser.close()

print("=== console logs ===")
for l in logs[:30]:
    if "deleteVertexArray" in l or "INVALID_OPERATION: delete" in l:
        continue
    print(l)
print("=== shots ===")
print(",".join(shots))
