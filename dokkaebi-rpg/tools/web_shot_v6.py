#!/usr/bin/env python3
"""도깨비전: 여명록 v0.5.0 — 웹 빌드 Playwright(WebGL2) 검수
월드맵 8구역 · 8명 NPC 컨텍스트 · 스팟 몰이사냥 · 좌측 드랍 미니 로그 · 성장 로드맵 · 금전 상점 · 신규 구역
usage: python3 web_shot_v6.py [A|B|C]"""
import os, sys, time, threading, http.server, socketserver, functools
ROOT = "/workspace/work/dokkaebi-rpg/build/web"
OUT = "/workspace/work/dokkaebi-rpg/tools/shots_v6"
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
port = {"A": 8201, "B": 8202, "C": 8203}.get(session, 8201)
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
    time.sleep(9)
    def shot(name):
        path = f"{OUT}/{name}.png"
        page.screenshot(path=path)
        shots.append(name)
        print("shot", name, flush=True)
    def click(x, y, wait=0.55):
        page.mouse.click(x, y)
        time.sleep(wait)
    # 월드맵 모달: 패널 (80,40,1120,640), 카드 2열×4행 cw=533 ch=114, 행 시작 y=124+row*122, 이동버튼 카드 우하단
    def wm_card_btn(idx):
        col, row = idx % 2, idx // 2
        cx = 100.0 + col * (533.0 + 14.0)
        cy = 124.0 + row * 122.0
        return (cx + 533.0 - 66.0, cy + 114.0 - 25.0)
    def worldmap_to(idx):
        click(1048, 93, 0.7)          # HUD [월드맵]
        bx, by = wm_card_btn(idx)
        click(bx, by, 2.6)

    if session == "A":
        shot("01_title_v050")
        click(640, 546, 3.6); shot("02_hud_village_v050")
        click(1048, 93, 0.9); shot("03_worldmap_modal")
        bx, by = wm_card_btn(6)       # 망령의 폐허
        click(bx, by, 3.0); shot("04_ruins_field_spots")
        click(1198, 38, 0.4)          # AUTO
        time.sleep(4.2); shot("05_ruins_auto_battle_toastlog")
        time.sleep(2.2); shot("06_ruins_auto_battle_toastlog2")
        click(1198, 38, 0.4)          # AUTO off
        click(1072, 38, 0.8); click(825, 61, 0.9); shot("07_roadmap_tab")
        click(1198, 60, 0.7)          # 닫기
        worldmap_to(0)                # 한옥 마을 (비경지기 미누 바로 옆)
        time.sleep(0.6); shot("08_village_npc_context_keeper")
        click(640, 659, 1.0); shot("09_npc_keeper_dungeon_tab")
        click(1198, 60, 0.6)
    elif session == "B":
        click(640, 546, 3.4)
        click(896, 38, 0.8)           # TEST
        click(895, 166, 0.6)          # Lv.99 즉시 달성
        click(385, 227, 0.4)          # 전체 도술 해금
        click(895, 227, 0.4)          # 영웅 장비 6부위
        shot("10_test_modal_v050")
        click(385, 532, 0.6)          # 닫기
        worldmap_to(1)                # 푸른 대숲
        shot("11_bamboo_spots_field")
        click(1198, 38, 0.4)
        time.sleep(4.6); shot("12_bamboo_auto_battle")
        time.sleep(1.8); shot("13_bamboo_auto_battle2")
        click(1198, 38, 0.3)
        worldmap_to(7)                # 귀문관 고갯마루
        time.sleep(3.2); shot("14_pass_field_boss_bar")
        time.sleep(2.6); shot("15_pass_auto_battle")
        click(1198, 38, 0.3)
        worldmap_to(4)                # 황무지 옛터
        shot("16_waste_field")
        worldmap_to(5)                # 독기 동굴
        shot("17_cave_field")
    else:
        click(640, 546, 3.6)
        click(1048, 93, 0.9); shot("18_village_worldmap_current")
        click(1263, 90, 0.6)          # 닫기(바깥 클릭)
        # 마을 NPC 8명 (비경지기 미누 바로 앞) → 대화 → 닫기
        shot("19_village_npc_keeper")
        click(640, 659, 1.0); shot("20_npc_keeper_tab")
        click(1198, 60, 0.6)
        # 북쪽 기와집 거리·광장으로 이동 (W 4.4초)
        page.keyboard.down("w"); time.sleep(4.4); page.keyboard.up("w")
        time.sleep(0.4); shot("21_village_plaza_north")
        click(1072, 38, 0.8); click(391, 61, 0.8); shot("22_menu_shop_yeopjeon")
        click(500, 124, 0.8); shot("23_menu_shop_gold_geumok")
        click(1198, 60, 0.6)
        click(1072, 38, 0.8); click(825, 61, 0.9); shot("24_roadmap_tab_village")
        click(1198, 60, 0.6)
    browser.close()

print("=== console logs ===")
bad = []
for l in logs[:50]:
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
