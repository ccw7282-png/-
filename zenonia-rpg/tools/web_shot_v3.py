#!/usr/bin/env python3
"""크로노 블레이드 v0.3.0 — WebGL2 Playwright 검수 스크린샷 추가분 (25~39)
- 마을 시작(새 NPC 라벨·엠블럼 아이콘), 버서커 평타 검기 궤적, 스킬 발동 오라 링
- 쿰가르(화염 탄막)·제르바토스(암흑 탄막)·모르그(헬 보스)·시공의 틈 31층
"""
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

port = 8375
serve(port)
logs, shots, failed = [], [], []
ARGS = ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist",
        "--enable-webgl", "--autoplay-policy=no-user-gesture-required", "--disable-dev-shm-usage"]

with sync_playwright() as p:
    browser = p.chromium.launch(headless=True, args=ARGS)
    context = browser.new_context(viewport={"width": 1280, "height": 720})
    page = context.new_page()
    t0 = time.time()
    page.on("console", lambda m: logs.append(f"[{m.type}] {m.text[:300]}"))
    page.on("pageerror", lambda e: logs.append(f"[pageerror] {str(e)[:300]}"))
    page.on("requestfailed", lambda r: failed.append(f"{r.url} :: {r.failure}"))
    page.goto(f"http://127.0.0.1:{port}/index.html", wait_until="load")
    page.wait_for_selector("canvas", timeout=30000)
    time.sleep(9.0)

    def shot(name):
        page.screenshot(path=f"{OUT}/{name}.png", timeout=15000)
        shots.append(name)
        print("shot", name, f"t={round(time.time()-t0,1)}s", flush=True)
    def click(x, y, wait=0.4):
        page.mouse.click(int(x), int(y)); time.sleep(wait)
    def test_btn(i, wait=0.3):
        col = i % 5; row = i // 5
        click(80 + col * 230 + 111, 142 + row * 38 + 15, wait)
    def open_test(wait=0.65):
        click(1248, 32, wait)
    def close_menu(wait=0.4):
        click(1191, 66, wait)
    def watch_with_potion(total, marks):
        # 보스 패턴 관전 — HP 물약 버튼(1240,520)을 틈틈이 눌러 생존하며 지정 시점에 촬영
        marks = sorted(marks, key=lambda m: m[0])
        t = 0.0
        while t < total:
            if marks and t >= marks[0][0]:
                shot(marks[0][1]); marks.pop(0)
            page.mouse.click(1240, 520); time.sleep(0.30); t += 0.30
        while marks:
            shot(marks[0][1]); marks.pop(0)

    # ---------- 새 게임: 버서커(근접) ----------
    click(640, 531, 0.8)        # 새로 시작
    click(182, 360, 0.4)        # 레드(블레이드 버서커) 카드
    shot("25_class_red")
    click(937, 678, 1.6)        # 시작
    shot("26_village_start_red")

    # TEST 패널: Lv99 → 스탯 분배 → 광휘 세트 → 사신 세트(헬) → 전설 무기 → 스킬 MAX → 회복
    open_test()
    shot("27_test_panel_v3")
    for idx, w in [(3, 0.3), (65, 0.3), (25, 0.3), (29, 0.35), (19, 0.3), (37, 0.3), (36, 0.3)]:
        test_btn(idx, w)
    close_menu(0.5)
    shot("28_village_ready")

    # ---------- 가방 UI: 등급 칩 + 최고 장비 자동착용 + 선택 등급 일괄 합성/판매 ----------
    open_test()
    for idx, w in [(16, 0.3), (17, 0.3), (18, 0.3), (19, 0.25), (36, 0.25)]:
        test_btn(idx, w)
    click(550, 66, 0.6)     # 가방·장비 탭
    shot("28b_bag_toolbar")
    click(712, 521, 0.4)    # 레어 등급 칩 토글
    shot("28c_bag_rarity_rare")
    click(923, 521, 0.7)    # 최고 장비 자동착용
    shot("28d_bag_auto_equip")
    click(943, 559, 0.7)    # 선택 등급 일괄 합성
    shot("28e_bag_batch_synth")
    click(1097, 521, 0.7)   # 선택 등급 일괄 판매
    shot("28f_bag_batch_sell")
    close_menu(0.5)

    # 평타(검기 초승달 궤적) — 버튼 연타 후 즉시 캡처
    page.mouse.click(1158, 598); time.sleep(0.07)
    shot("29_attack_slash1")
    time.sleep(0.12)
    page.mouse.click(1158, 598); time.sleep(0.08)
    shot("30_attack_slash2")
    time.sleep(0.25)

    # 스킬 발동 오라 링 + 검기 (슬롯1 파워 슬래시 / 슬롯3 가드 크래시)
    page.mouse.click(1026, 560); time.sleep(0.10)
    shot("31_skill_aura1")
    time.sleep(0.5)
    page.mouse.click(1106, 470); time.sleep(0.16)
    shot("32_skill_aura2")
    time.sleep(0.6)

    # ---------- 쿰가르 (돌진 → 대지 강타 → 화염 탄막 fan5) — 물약으로 버티며 촬영 ----------
    open_test(); test_btn(36, 0.25); test_btn(50, 1.5)
    shot("33_kumgar_banner")
    watch_with_potion(1.15, [(0.5, "34_kumgar_fight1"), (0.95, "35_kumgar_slam")])

    # ---------- 바르단 (암흑 구체 7발 boss_orbs) ----------
    open_test(); test_btn(36, 0.25); test_btn(46, 1.5)
    shot("37_bardan_banner")
    watch_with_potion(2.0, [(1.15, "38_bardan_dark1"), (1.85, "39_bardan_dark2")])

    # ---------- 학살자 모르그 (헬 보스 Lv.109) ----------
    open_test(); test_btn(36, 0.25); test_btn(52, 1.5)
    shot("40_morge_banner")
    watch_with_potion(1.15, [(0.5, "41_morge_fight"), (0.95, "42_morge_fight2")])

    # ---------- 시공의 틈 31층 (Lv.120 상한) ----------
    open_test(); test_btn(36, 0.25); test_btn(55, 1.6)
    shot("43_tower31f_wave")
    watch_with_potion(0.9, [(0.5, "44_tower31f_fight")])

    errs = [l for l in logs if l.startswith("[error]") or l.startswith("[pageerror]")]
    print("SHOTS", len(shots), "LOGS", len(logs), "ERRORS", len(errs), "FAILED_REQ", len(failed), flush=True)
    for l in errs[:20]: print("ERR:", l, flush=True)
    for l in failed[:10]: print("REQFAIL:", l, flush=True)
    open("/workspace/work/zenonia-rpg/build/web_shot_v3_log.txt", "w").write("\n".join(logs))
    browser.close()
