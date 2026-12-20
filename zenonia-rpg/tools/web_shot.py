#!/usr/bin/env python3
"""크로노 블레이드 v0.1.0 — 웹 빌드 Playwright(WebGL2) 실제 화면 검수 스크린샷"""
import os, sys, time, threading, http.server, socketserver, functools

ROOT = "/workspace/work/zenonia-rpg/build/web"
OUT = "/workspace/work/zenonia-rpg/docs/screenshots"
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
port = 8371
serve(port)
logs, shots, failed, lost = [], [], [], []
with sync_playwright() as p:
    args = ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist",
            "--enable-webgl", "--autoplay-policy=no-user-gesture-required", "--disable-dev-shm-usage"]
    browser = p.chromium.launch(headless=True, args=args)
    page = browser.new_page(viewport={"width": 1280, "height": 720})
    t0 = time.time()
    def on_console(m):
        logs.append(f"[{m.type}] {m.text[:300]}")
        if "CONTEXT_LOST" in m.text: lost.append(round(time.time() - t0, 1))
    page.on("console", on_console)
    page.on("pageerror", lambda e: logs.append(f"[pageerror] {str(e)[:300]}"))
    page.on("requestfailed", lambda r: failed.append(f"{r.url} :: {r.failure}"))
    page.goto(f"http://127.0.0.1:{port}/index.html", wait_until="load")
    page.wait_for_selector("canvas", timeout=30000)
    time.sleep(9.0)

    def shot(name):
        path = f"{OUT}/{name}.png"
        page.screenshot(path=path, timeout=15000)
        shots.append(name)
        print("shot", name, f"t={round(time.time()-t0,1)}s", flush=True)

    def click(x, y, wait=0.5):
        page.mouse.click(int(x), int(y))
        time.sleep(wait)

    def key(k, wait=0.3):
        page.keyboard.press(k); time.sleep(wait)

    # 01 타이틀
    shot("01_title")
    # 02 직업 선택
    click(640, 531, 0.8)
    shot("02_class_select")
    # 기공사(카드 3번째: i=2 → x=36+2*305+146=792) 선택 후 시작
    click(792, 300, 0.4)
    shot("02b_class_select_arin")
    click(937, 678, 1.4)
    shot("03_village_start")

    # TEST 패널: Lv+10(1), 스킬 포인트+50(8), 레어 6부위(16)
    def test_btn(i, wait=0.35):
        col = i % 5; row = i // 5
        click(80 + col * 230 + 111, 150 + row * 42 + 17, wait)
    click(1240, 32, 0.7)          # TEST
    shot("04_test_panel")
    test_btn(9, 0.3)   # 스탯 초기화
    test_btn(2, 0.3)   # Lv 70 달성
    test_btn(3, 0.4)   # Lv 99 달성
    test_btn(4, 0.4)   # 골드 +1,000,000
    test_btn(5, 0.3)   # ZEN +10,000
    test_btn(7, 0.3)   # 스탯 포인트+50
    test_btn(8, 0.3)   # 스킬 포인트+50
    test_btn(16, 0.4)  # 레어 6부위 지급
    test_btn(14, 0.3)  # 물약 HP+50/SP+50
    test_btn(37, 0.4)  # 남은 스킬 모두 습득(MAX)
    test_btn(36, 0.3)  # 전체 회복
    shot("05_test_applied")
    click(1191, 66, 0.5)          # 닫기

    # 마을 이동/공격/AUTO
    page.mouse.move(176, 548); page.mouse.down(); page.mouse.move(240, 500, steps=4); time.sleep(1.1)
    shot("06_village_move")
    page.mouse.up(); time.sleep(0.3)
    for i in range(3):
        click(1158, 598, 0.22)
    shot("07_attack")
    click(1158, 598, 0.25); click(720, 664, 0.3)   # AUTO ON
    time.sleep(1.6)
    shot("08_auto_hunt")
    click(720, 664, 0.3)                            # AUTO OFF

    # 메뉴: 가방/장비 → 선택
    click(1008, 32, 0.7)          # 가방
    click(620, 190, 0.4)          # 첫 아이템 선택
    shot("09_equip_bag")
    def tab(i, wait=0.6):
        click(560 + i * 78 + 37, 66, wait)
    tab(1); shot("10_skills")
    tab(2)
    click(300, 186, 0.4)          # 대장간 장비 선택
    shot("11_smith")
    click(641, 426, 0.6)          # 제련 시도
    shot("11b_smith_refined")
    tab(3); shot("12_fairy")
    tab(4); shot("13_titles")
    tab(5); shot("14_shop")
    tab(6); shot("15_worldmap")
    click(1191, 66, 0.5)          # 닫기

    # 보스 직행: 타르탈로스 (index 47: col2 row9)
    click(1240, 32, 0.7)
    test_btn(25, 0.4)   # 광휘 세트 6부위 (생존용)
    test_btn(8, 0.3); test_btn(36, 0.3)  # 스킬P, 전체 회복
    test_btn(47, 1.2)   # 보스: 타르탈로스 → 자동 이동
    shot("16_boss_tartalos_banner")
    time.sleep(2.2)
    shot("17_boss_fight")
    time.sleep(2.4)
    shot("18_boss_pools")
    time.sleep(2.6)
    shot("19_boss_fight2")

    # 시공의 틈 31층 (index 55: col0 row11)
    click(1240, 32, 0.7)
    test_btn(36, 0.3)   # 전체 회복
    test_btn(55, 1.1)
    shot("20_tower_31f")
    # 직업 변경: 팔라딘(59: col4 row11), 메카닉(57: col2 row11)
    click(1240, 32, 0.7); test_btn(59, 1.2)
    shot("21_class_paladin")
    click(1240, 32, 0.7); test_btn(57, 1.2)
    shot("22_class_mecha")

    # 로그 요약
    errs = [l for l in logs if l.startswith("[error]") or l.startswith("[pageerror]")]
    print("SHOTS", len(shots), "LOGS", len(logs), "ERRORS", len(errs), "FAILED_REQ", len(failed), "LOST", lost, flush=True)
    for l in errs[:20]: print("ERR:", l, flush=True)
    for l in failed[:10]: print("REQFAIL:", l, flush=True)
    open("/workspace/work/zenonia-rpg/build/web_shot_log.txt", "w").write("\n".join(logs))
    browser.close()
