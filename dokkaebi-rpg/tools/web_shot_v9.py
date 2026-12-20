#!/usr/bin/env python3
"""도깨비전: 여명록 v0.8.0 — 웹 빌드 Playwright(WebGL2) 검수
미혹의 정원 로그라이트(5스테이지·기운 3택1·AUTO) · 신화 등급/승급 대장간 · 필드 정예 요괴 · 타격감 2차 · 4전장 모달
세션을 짧게 나누어 실행(A·B·C·D·E) — SwiftShader WebGL 컨텍스트 수명 대응"""
import os, sys, time, threading, http.server, socketserver, functools
ROOT = "/workspace/work/dokkaebi-rpg/build/web"
OUT = "/workspace/work/dokkaebi-rpg/tools/shots_v9"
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
port = {"A": 8241, "B": 8242, "C": 8243, "D": 8244, "E": 8245, "F": 8246, "G": 8247}.get(session, 8241)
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
    def close_test():
        click(895, 593, 0.5)
    def tab(i, wait=0.7):
        click(128.75 + 52.5 * i, 61, wait)
    def close_menu(wait=0.5):
        click(1178, 60, wait)

    if session == "A":
        # 타이틀 · TEST 패널(32버튼) · 4전장 모달 · 미혹의 정원 입장/기운 선택
        shot("01_title_v080")
        click(640, 546, 3.3)
        open_test(); click(895, 166, 0.4); shot("03_test_modal_32_v080"); close_test()
        time.sleep(2.2)
        click(608, 93, 0.8); shot("04_arena_modal_4_v080")
        click(942, 524, 2.7); shot("05_garden_stage1_v080")
        time.sleep(4.6); shot("06_garden_blessing_1_v080")
        click(1000, 155, 0.6); shot("07_garden_auto_on_v080")
        time.sleep(1.8); shot("08_garden_stage2_v080")
    elif session == "B":
        # 신화 장비 · 전설 → 신화 승급 대장간
        click(640, 546, 3.2)
        open_test()
        for (x, y) in [(385, 166), (555, 166), (555, 288), (725, 288), (385, 288), (555, 532), (555, 593), (385, 593)]:
            click(x, y, 0.32)
        shot("20_test_modal_myth_v080")
        close_test()
        click(1072, 38, 0.8); tab(6, 0.8)
        click(490, 158, 0.5)
        for (x, y) in [(383, 320), (773, 320), (1163, 320), (383, 488), (773, 488), (1163, 488), (383, 656), (773, 656), (1163, 656)]:
            click(x, y, 0.2)
        click(1147, 158, 0.6); shot("23_forge_myth_candidate_v080")
        click(1147, 158, 0.5)   # 신화 승급 모드 OFF (상태 유지 대비)
        close_menu()
        open_test(); click(555, 593, 0.5); close_test()
        click(1072, 38, 0.7); tab(6, 0.7)
        click(1147, 158, 0.5); click(368, 349, 0.7)
        shot("24_forge_myth_promoted_v080")
        tab(1, 0.8); click(343, 443, 0.6); shot("25_gear_myth_detail_v080")
        click(989, 118, 0.7); click(94, 182, 0.6); shot("26_gear_myth_equipped_v080")
        close_menu(); time.sleep(0.5); shot("28_field_myth_equipped_v080")
    elif session == "C":
        # 필드 정예 요괴 네임드 · 전용 스킬 예고 · AUTO 타격감
        click(640, 546, 3.2)
        open_test(); click(725, 593, 0.9)
        shot("30_field_elite_spawn_v080")
        time.sleep(2.4); shot("32_elite_telegraph_v080")
        time.sleep(0.8); shot("33_elite_telegraph2_v080")
        click(1198, 38, 0.4)
        time.sleep(1.3); shot("34_auto_combat_v080")
        time.sleep(1.2); shot("35_auto_combat2_v080")
        time.sleep(1.6); shot("37_elite_fight_v080")
        time.sleep(2.4); shot("39_elite_after_v080")
    elif session == "D":
        # 메뉴(비경 4전장·문파 2x2·대장간) · 이면 사냥터 정예
        click(640, 546, 3.2)
        click(1072, 38, 0.8); tab(8, 0.8); click(329, 155, 0.7)
        shot("41_menu_arena4_list_v080")
        tab(5, 0.8); shot("42_menu_guild_v080")
        tab(6, 0.8); shot("43_forge_normal_v080")
        close_menu()
        click(1048, 93, 0.8); click(269, 648, 0.8); click(846, 188, 2.6)
        shot("46_mirror_stage3_v080")
        open_test(); click(725, 593, 0.35)
        shot("47_mirror_elite_spawn_v080")
        time.sleep(1.9); shot("48_mirror_elite_telegraph_v080")
    elif session == "G":
        # 정원 보스전/정복 배너 포착 — 클립 픽셀로 상태 감지 후 풀샷 최소화
        import io
        from PIL import Image
        def clip_mean(x, y, w, h):
            try:
                b = page.screenshot(clip={"x": x, "y": y, "width": w, "height": h}, timeout=8000)
                im = Image.open(io.BytesIO(b)).convert("RGB")
                px = list(im.getdata())
                n = len(px)
                return (sum(q[0] for q in px) / n, sum(q[1] for q in px) / n, sum(q[2] for q in px) / n)
            except Exception as e:
                return (0, 0, 0)
        click(640, 546, 3.0)
        open_test()
        click(895, 166, 0.28); click(385, 227, 0.28); click(895, 471, 0.28); click(385, 593, 0.3)
        close_test()
        click(1072, 38, 0.6); tab(1, 0.6); click(989, 118, 0.6); close_menu(0.5)
        time.sleep(0.4)
        click(608, 93, 0.5); click(942, 524, 0.5)
        t_enter = time.time()
        auto_on = False
        boss_shot = False
        victory_shot = False
        while time.time() - t_enter < 66.0:
            if not auto_on:
                rr, gg, bb = clip_mean(250, 230, 60, 40)
                if (rr + gg + bb) / 3.0 < 78.0:
                    click(1000, 155, 0.35)
                    auto_on = True
                    print("auto_on t=+" + str(round(time.time() - t_enter, 1)), flush=True)
            else:
                mr, mg, mb = clip_mean(490, 30, 280, 12)
                if (not boss_shot) and mb > 120 and mr > 90 and mb > mg + 40:
                    boss_shot = True
                    print("boss_detect t=+" + str(round(time.time() - t_enter, 1)), "rgb=", round(mr), round(mg), round(mb), flush=True)
                    shot("70_garden_boss_v080")
                    time.sleep(1.2)
                    shot("71_garden_boss2_v080")
                    continue
                tr, tg, tb = clip_mean(470, 10, 340, 62)
                if boss_shot and (tr + tg + tb) > 250:
                    print("victory_detect t=+" + str(round(time.time() - t_enter, 1)), flush=True)
                    shot("72_garden_victory_v080")
                    victory_shot = True
                    break
            time.sleep(0.25)
        print("done auto_on=", auto_on, "boss=", boss_shot, "victory=", victory_shot, flush=True)
    elif session == "F":
        # 미혹의 정원 고속 완주 (Lv.99 + 도술 6돌파 + 신화 장비 최적 장착) — 보스전/정복 확인
        click(640, 546, 3.0)
        open_test()
        click(895, 166, 0.3); click(385, 227, 0.3); click(895, 471, 0.3); click(385, 593, 0.35)
        close_test()
        click(1072, 38, 0.7); tab(1, 0.7); click(989, 118, 0.7); close_menu(0.6)
        time.sleep(0.5)
        click(608, 93, 0.6); click(942, 524, 2.4)
        shot("60_garden_f_start_v080")
        time.sleep(3.8); shot("61_garden_f_blessing_v080")
        click(1000, 155, 0.4)
        for k in range(5):
            time.sleep(2.5)
            shot("62_garden_f_%d_v080" % (k + 1))
    elif session == "E":
        # 미혹의 정원 연전 자동 진행 (레벨 99 + 도술 6돌파 가속)
        click(640, 546, 3.2)
        open_test(); click(895, 166, 0.35); click(385, 227, 0.35); click(895, 471, 0.35); close_test()
        time.sleep(1.0)
        click(608, 93, 0.7); click(942, 524, 2.7)
        shot("50_garden_run_stage1_v080")
        time.sleep(4.2); shot("51_garden_run_blessing_v080")
        click(1000, 155, 0.5)   # AUTO 최적 기운 자동 선택 ON
        for k in range(6):
            time.sleep(3.2)
            shot("52_garden_run_%d_v080" % (k + 1))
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
