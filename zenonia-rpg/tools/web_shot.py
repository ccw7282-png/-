#!/usr/bin/env python3
"""크로노 블레이드 v0.2.0 — 웹 빌드 Playwright(WebGL2) 실제 화면 검수 스크린샷 (2세션: 세션 A 탐색/메뉴/아레나 → 세션 B 이어하기/보스/시공/직업)"""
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
ARGS = ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist",
        "--enable-webgl", "--autoplay-policy=no-user-gesture-required", "--disable-dev-shm-usage"]

def open_page(context):
    page = context.new_page()
    page._t0 = time.time()
    def on_console(m):
        logs.append(f"[{m.type}] {m.text[:300]}")
        if "CONTEXT_LOST" in m.text: lost.append(round(time.time() - page._t0, 1))
    page.on("console", on_console)
    page.on("pageerror", lambda e: logs.append(f"[pageerror] {str(e)[:300]}"))
    page.on("requestfailed", lambda r: failed.append(f"{r.url} :: {r.failure}"))
    page.goto(f"http://127.0.0.1:{port}/index.html", wait_until="load")
    page.wait_for_selector("canvas", timeout=30000)
    time.sleep(9.0)
    return page

def mk(page):
    def shot(name):
        page.screenshot(path=f"{OUT}/{name}.png", timeout=15000)
        shots.append(name)
        print("shot", name, f"t={round(time.time()-page._t0,1)}s", flush=True)
    def click(x, y, wait=0.5):
        page.mouse.click(int(x), int(y)); time.sleep(wait)
    def test_btn(i, wait=0.3):
        col = i % 5; row = i // 5
        click(80 + col * 230 + 111, 142 + row * 38 + 15, wait)
    def tab(i, wait=0.55):
        click(520 + i * 64.6 + 30.5, 66, wait)
    return shot, click, test_btn, tab

with sync_playwright() as p:
    browser = p.chromium.launch(headless=True, args=ARGS)
    context = browser.new_context(viewport={"width": 1280, "height": 720})
    # ============================================================ 세션 A: 탐색·메뉴·신규 시스템
    page = open_page(context)
    shot, click, test_btn, tab = mk(page)
    shot("01_title")
    click(640, 531, 0.8)
    shot("02_class_select")
    click(792, 300, 0.4)     # 기공사(아린)
    shot("02b_class_select_arin")
    click(937, 678, 1.5)     # 시작
    shot("03_village_start")

    click(1248, 32, 0.7)     # TEST
    shot("04_test_panel")
    for idx, w in [(9, 0.25), (2, 0.3), (3, 0.35), (4, 0.3), (5, 0.25), (7, 0.25), (8, 0.25), (14, 0.25), (16, 0.3), (37, 0.3), (36, 0.25), (63, 0.25), (64, 0.25)]:
        test_btn(idx, w)
    shot("05_test_applied")
    click(1191, 66, 0.5)     # 닫기

    # 마을 이동 / 공격 / AUTO
    page.mouse.move(176, 548); page.mouse.down(); page.mouse.move(250, 500, steps=4); time.sleep(0.9)
    shot("06_village_move")
    page.mouse.up(); time.sleep(0.3)
    page.mouse.click(1158, 598); time.sleep(0.09)
    shot("07_attack")
    time.sleep(0.3)
    click(720, 664, 0.3)     # AUTO ON
    time.sleep(1.5)
    shot("08_auto_hunt")
    click(720, 664, 0.3)     # AUTO OFF

    # 가방/장비
    click(960, 32, 0.7)
    click(620, 190, 0.4)
    shot("09_equip_bag")

    tab(1); shot("10_skills")
    tab(2)
    click(300, 186, 0.4)
    shot("11_smith")
    click(641, 426, 0.6)     # 제련 시도
    shot("11b_smith_refined")
    click(1108, 135, 0.5)    # 조합서 제작 토글
    shot("11c_smith_craft")
    click(1150, 201, 0.6)    # 첫 레시피 제작 (강철의 분노)
    shot("11d_smith_crafted")
    tab(3); shot("12_fairy")
    tab(4); shot("13_titles")
    tab(5); shot("14_shop")
    click(1108, 135, 0.5)    # 암상인 토글
    shot("14b_shop_black")
    click(1108, 203, 0.5)    # 첫 상품 골드 구매
    shot("14c_shop_black_bought")
    # 저장 후 세션 종료 (메뉴 열린 상태 → 메뉴 TEST 탭 클릭)
    tab(9, 0.5)
    test_btn(61, 0.5)        # 세이브
    click(1191, 66, 1.8)     # 메뉴 닫고 IDBFS 플러시 대기
    page.close()

    # ============================================================ 세션 B: 이어하기 → 스탯 분배 → 월드맵/퀘스트/아레나
    page = open_page(context)
    shot, click, test_btn, tab = mk(page)
    click(640, 597, 1.6)     # 이어하기
    shot("15_continue_village")
    click(1248, 32, 0.7)     # TEST
    test_btn(68, 0.4)        # 스탯 전부 분배 (주스탯 올인)
    test_btn(29, 0.35)       # 사신 세트 6부위 (헬)
    test_btn(19, 0.3)        # 전설 무기
    test_btn(37, 0.3)        # 스킬 MAX
    test_btn(36, 0.25)       # 전체 회복
    tab(6); shot("15b_worldmap")
    tab(7); shot("15c_quest")
    tab(8); shot("15d_arena")
    click(1153, 610, 0.6)    # 최하위 랭커 도전 (투쟁)
    shot("15e_arena_result")
    page.close(); browser.close()

    # ============================================================ 세션 C(새 브라우저): 새로 시작 → 보스·시공·직업
    browser = p.chromium.launch(headless=True, args=ARGS)
    context = browser.new_context(viewport={"width": 1280, "height": 720})
    page = open_page(context)
    shot, click, test_btn, tab = mk(page)
    click(640, 531, 0.8)     # 새로 시작
    click(792, 300, 0.4)     # 기공사(아린)
    click(937, 678, 1.5)     # 시작
    click(1248, 32, 0.7)     # TEST
    test_btn(2, 0.3); test_btn(3, 0.35)      # Lv70 → Lv99
    test_btn(68, 0.35)       # 스탯 전부 분배
    test_btn(37, 0.3)        # 스킬 MAX
    test_btn(29, 0.35)       # 사신 세트 6부위
    test_btn(19, 0.3)        # 전설 무기
    test_btn(36, 0.3)        # 전체 회복
    test_btn(47, 1.2)        # 보스 타르탈로스
    shot("17_boss_tartalos_banner")
    click(720, 664, 0.2)     # AUTO ON (보스와 전투)
    time.sleep(2.2); shot("18_boss_fight")
    time.sleep(2.4); shot("19_boss_pools")
    time.sleep(2.6); shot("20_boss_fight2")
    click(720, 664, 0.2)     # AUTO OFF
    click(1248, 32, 0.7)
    test_btn(36, 0.25); test_btn(59, 1.3)    # 회복 후 성기사 팔라딘
    shot("21_class_paladin")
    click(1248, 32, 0.7)
    test_btn(36, 0.25); test_btn(57, 1.3)    # 회복 후 건슬링거 메카닉
    shot("22_class_mecha")
    click(1248, 32, 0.7)
    test_btn(36, 0.25); test_btn(55, 1.1)    # 시공 31층
    shot("23_tower_31f")
    click(1248, 32, 0.7); test_btn(36, 0.3); test_btn(50, 3.4)  # 쿰가르
    shot("24_boss_kumgar")

    errs = [l for l in logs if l.startswith("[error]") or l.startswith("[pageerror]")]
    print("SHOTS", len(shots), "LOGS", len(logs), "ERRORS", len(errs), "FAILED_REQ", len(failed), "LOST", lost, flush=True)
    for l in errs[:20]: print("ERR:", l, flush=True)
    for l in failed[:10]: print("REQFAIL:", l, flush=True)
    open("/workspace/work/zenonia-rpg/build/web_shot_log.txt", "w").write("\n".join(logs))
    browser.close()
