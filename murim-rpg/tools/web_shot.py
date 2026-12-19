#!/usr/bin/env python3
"""웹 빌드를 로컬 서버로 띄워 Playwright Chromium 으로 실제 화면 스크린샷을 찍는다 (레이아웃 검증용).

v0.2.0: 가이드 퀘스트 패널 / 원터치 길잡이 / 타겟 링·상단 타겟 정보 / TEST 패널 흐름을 캡처한다.
"""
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
shots = []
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
        shots.append(name)
        print("shot", path)
    def click(x, y, wait=0.5):
        page.mouse.click(x, y)
        time.sleep(wait)

    shot("01_title")
    # 타이틀 → 무림 입문 (640, 543) → 직업 선택
    click(640, 543, 1.5); shot("02_class_select")
    # 첫 카드(무사) 선택 → 시작
    click(266, 350, 1.0); shot("03_class_selected")
    click(640, 673, 2.5); shot("04_game_start")
    # AUTO 켜기 (1191, 42) → 전투 중 타겟 링/상단 타겟 정보 캡처
    click(1191, 42, 2.0); shot("05_target_ring_battle")
    time.sleep(1.5); shot("06_target_ring_battle_b")
    # 원터치 퀘스트 패널 탭 (175, 259) → 길잡이 AUTO (이미 AUTO ON)
    click(175, 259, 2.0); shot("07_quest_guide_active")
    # 초입 수련(멧돼지 5마리) 완료까지 대기 → 보상 받기 금빛 강조
    time.sleep(7.0); shot("08_quest_ready_claim")
    # 퀘스트 패널 탭 → 보상 수령 + 다음 퀘스트(장비 갖추기)
    click(175, 259, 0.8); shot("09_quest_claimed")
    # 장비 갖추기 퀘스트 탭 → 가방 자동 오픈
    click(175, 259, 1.2); shot("10_inventory_auto_open")
    # 최적 장착 (608, 636) → 장착 후 가방 → 닫기 (773, 636)
    click(608, 636, 0.9); shot("11_inventory_optimal_equip")
    click(773, 636, 0.8); shot("12_equip_quest_ready")
    # 퀘스트 패널 탭 → 장비 보상 수령 → 거미 소굴 정리
    click(175, 259, 0.8); shot("13_quest2_claimed")
    # 패널 탭 → 거미 구역으로 길잡이 AUTO
    click(175, 259, 4.0); shot("14_spider_guide_battle")
    time.sleep(2.5); shot("15_target_ring_spider")
    # TEST 버튼 (874, 42) → 개발자 테스트 모달
    click(874, 42, 0.9); shot("16_test_panel")
    # +1,000 G (494, 280), 영웅 장비 3종 (494, 348), 보스 소환 (785, 348)
    click(494, 280, 0.4)
    click(494, 348, 0.4)
    click(785, 348, 0.6); shot("17_test_actions")
    # 닫기 (640, 516) → 보스 혈마거인 등장 확인
    click(640, 516, 2.5); shot("18_boss_spawned")
    time.sleep(3.0); shot("19_boss_battle")
    browser.close()

print("=== console logs ===")
for l in logs[:40]:
    print(l)
print("=== shots ===")
print(",".join(shots))
