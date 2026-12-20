#!/usr/bin/env python3
"""도깨비전: 여명록 v0.9.0 — 웹 빌드 Playwright(WebGL2) 검수
Lv.150·초월 사냥터 2구역(혈월 마궁·태고의 심연) · 칭호 12종/[칭호] 표시 · 도감 세트(화첩/장비 도감/칭호 서브탭)
· 영단 10개/전체 일괄 개봉 요약 팝업 · 연속/자동 목표 강화 · 프리셋 이름 편집/자동 타겟 우선순위
세션을 짧게 나누어 실행(A·B·C·D·E)"""
import os, sys, time, threading, http.server, socketserver, functools
ROOT = "/workspace/work/dokkaebi-rpg/build/web"
OUT = "/workspace/work/dokkaebi-rpg/tools/shots_v10"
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
port = {"A": 8251, "B": 8252, "C": 8253, "D": 8254, "E": 8255, "F": 8256}.get(session, 8251)
serve(port)
logs, shots, failed, lost = [], [], [], []
with sync_playwright() as p:
    args = ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist",
            "--enable-webgl", "--autoplay-policy=no-user-gesture-required", "--disable-dev-shm-usage"]
    browser = p.chromium.launch(headless=True, args=args)
    page = browser.new_page(viewport={"width": 1280, "height": 720})
    def on_console(m):
        logs.append(f"[{m.type}] {m.text[:300]}")
        if "CONTEXT_LOST" in m.text:
            lost.append(round(time.time() - t0, 1))
    t0 = time.time()
    page.on("console", on_console)
    page.on("pageerror", lambda e: logs.append(f"[pageerror] {str(e)[:300]}"))
    page.on("requestfailed", lambda r: failed.append(f"{r.url} :: {r.failure}"))
    page.goto(f"http://127.0.0.1:{port}/index.html", wait_until="load")
    page.wait_for_selector("canvas", timeout=30000)
    time.sleep(7.5)
    def shot(name):
        try:
            path = f"{OUT}/{name}.png"
            page.screenshot(path=path, timeout=15000)
            shots.append(name)
            print("shot", name, f"t={round(time.time()-t0,1)}s", flush=True)
        except Exception as e:
            print("SHOT_FAIL", name, f"t={round(time.time()-t0,1)}s", str(e)[:120], flush=True)
    def click(x, y, wait=0.5):
        page.mouse.click(x, y)
        time.sleep(wait)
    def open_test():
        click(896, 38, 0.6)
    def close_test(wait=0.5):
        click(895, 593, wait)
    def tab(i, wait=0.7):
        click(128.75 + 52.5 * i, 61, wait)
    def close_menu(wait=0.5):
        click(1198, 60, wait)
    def start_game(wait=3.2):
        click(640, 546, wait)

    if session == "A":
        # 타이틀 · TEST 패널(32버튼) · Lv.150 달성 [태고의 도사] · 월드맵 10구역 · 혈월 마궁/보스
        shot("01_title_v090")
        start_game(3.3)
        open_test(); shot("02_test_modal_32_v090")
        click(895, 166, 0.45)  # Lv.150 즉시 달성
        close_test(0.9)
        shot("03_level150_title_v090")
        open_test()
        click(385, 593, 0.45)  # 신화 장비 6부위
        click(895, 471, 0.4)   # 전체 도술 6돌파
        close_test()
        click(1072, 38, 0.7); tab(1, 0.7); click(989, 118, 0.7); close_menu(0.5)
        click(1048, 93, 0.9)   # 월드맵
        shot("04_worldmap_10_v090")
        click(567, 581, 2.4)   # 9구역 혈월 마궁 이동
        shot("05_bloodmoon_field_v090")
        time.sleep(1.4); shot("06_bloodmoon_boss_v090")
        time.sleep(1.6); shot("07_bloodmoon_boss2_v090")
    elif session == "B":
        # 칭호 해금 배너 · [도감] 화첩/장비 도감/칭호 서브탭 · 칭호 장착 [칭호] 표시
        start_game(3.2)
        open_test()
        click(895, 166, 0.45)  # Lv.150
        click(385, 593, 0.45)  # 신화 장비 → [신화 계승자]
        close_test()
        time.sleep(1.0); shot("10_title_unlock_banner_v090")
        click(1072, 38, 0.7); tab(2, 0.8)
        shot("11_codex_sheet_v090")
        click(1189, 163, 0.6)  # 화첩 다음 페이지
        shot("12_codex_sheet_page2_v090")
        click(278, 127, 0.6)   # 장비 도감 서브탭
        shot("13_codex_gear_v090")
        click(430, 127, 0.6)   # 칭호 서브탭
        shot("14_codex_titles_v090")
        click(569, 217, 0.6)   # 보유 칭호 [초입 수련자] 장착
        shot("15_codex_titles_equipped_v090")
        close_menu(0.6)
        shot("16_field_title_label_v090")
    elif session == "C":
        # 영단 10개/전체 일괄 개봉 + 획득 결과 요약 팝업
        start_game(3.2)
        open_test()
        click(895, 288, 0.4)   # 영단 하/중/상급 지급
        click(895, 288, 0.4)
        close_test()
        click(821, 38, 0.8)    # HUD 영단 버튼
        shot("20_yeongdan_modal_v090")
        click(935, 183, 0.9)   # 하급 전체 개봉
        shot("21_yeongdan_summary_low_v090")
        click(670, 610, 0.6)   # 확인
        click(821, 38, 0.8)
        click(935, 371, 0.9)   # 상급 전체 개봉
        shot("22_yeongdan_summary_high_v090")
        click(670, 610, 0.5)
    elif session == "D":
        # 장비 8버튼(+10 연속/자동 목표 강화) · 프리셋 이름 편집 · 자동 타겟 우선순위
        start_game(3.2)
        open_test()
        for _k in range(4):
            click(385, 166, 0.22)  # 엽전 +10,000 x4
        click(895, 227, 0.4)       # 영웅 장비 6부위
        for _k in range(5):
            click(555, 288, 0.22)  # 강화석 +30 x5
        click(725, 288, 0.35)      # 돌파석 +10
        close_test()
        click(1072, 38, 0.7); tab(1, 0.7)
        click(200, 440, 0.6)   # 가방 첫 장비 선택
        shot("30_gear_buttons8_v090")
        click(420, 356, 0.7)   # 연속 강화 +10
        shot("31_gear_enhance10_v090")
        click(561, 356, 0.9)   # 자동 목표 강화
        shot("32_gear_auto_enhance_v090")
        tab(0, 0.7)
        shot("33_deck_preset_target_v090")
        click(880, 128, 0.5)   # 프리셋 이름 편집
        shot("34_preset_rename_edit_v090")
        try:
            page.keyboard.press("Control+A")
            page.keyboard.type("Abyss", delay=60)
            time.sleep(0.2)
            shot("35_preset_rename_typed_v090")
            page.keyboard.press("Enter")
            time.sleep(0.4)
        except Exception as e:
            print("rename_type_fail", str(e)[:120], flush=True)
        shot("36_preset_renamed_v090")
        click(758, 168, 0.5)   # 자동 타겟 정예 우선
        shot("37_auto_target_elite_v090")
        close_menu(0.5)
        shot("38_field_hud_preset_v090")
    elif session == "E":
        # 태고의 심연 10구역 · 필드 보스 · 보스 우선 AUTO
        start_game(3.2)
        open_test()
        click(895, 166, 0.45)  # Lv.150
        click(385, 593, 0.45)  # 신화 장비
        click(895, 471, 0.4)   # 도술 6돌파
        close_test()
        click(1072, 38, 0.7); tab(1, 0.7); click(989, 118, 0.7); close_menu(0.5)
        click(1048, 93, 0.9)   # 월드맵
        click(1114, 581, 2.4)  # 10구역 태고의 심연 이동
        shot("50_abyss_field_v090")
        time.sleep(1.5); shot("51_abyss_boss_v090")
        click(1198, 38, 0.5)   # AUTO ON
        time.sleep(2.6); shot("52_abyss_auto_v090")
        time.sleep(2.4); shot("53_abyss_auto2_v090")
    elif session == "F":
        # 보스 우선 타겟 설정 · 혈월 마궁 AUTO 전투
        start_game(3.2)
        open_test()
        click(895, 166, 0.45)
        click(385, 593, 0.45)
        click(895, 471, 0.4)
        close_test()
        click(1072, 38, 0.7); tab(1, 0.7); click(989, 118, 0.7)
        tab(0, 0.7); click(854, 168, 0.5)  # 보스 우선
        shot("60_deck_target_boss_v090")
        close_menu(0.5)
        click(1048, 93, 0.9); click(567, 581, 2.3)  # 혈월 마궁
        click(1198, 38, 0.5)   # AUTO
        time.sleep(3.0); shot("61_bloodmoon_auto_v090")
        time.sleep(2.6); shot("62_bloodmoon_auto2_v090")
    browser.close()

bad = []
for l in logs:
    low = l.lower()
    if l.startswith("[error]") or l.startswith("[pageerror]") or "failed" in low or "audio" in low or "ogg" in low or "mp3" in low or "resource" in low:
        if "deleteVertexArray" in l or "INVALID_OPERATION: delete" in l:
            continue
        bad.append(l)
print("=== console logs (non-delete) ===")
for l in logs:
    if "deleteVertexArray" in l or "INVALID_OPERATION: delete" in l:
        continue
    print(l)
print("=== failed requests ===")
for f in failed:
    print(f)
print(f"=== session {session} errors={len(bad)} failed={len(failed)} context_lost_at={lost} ===")
for b in bad[:20]:
    print("BAD", b)
print("=== shots ===")
print(",".join(shots))
