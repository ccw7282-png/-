#!/usr/bin/env python3
"""도깨비전: 여명록 v0.6.0 — 웹 빌드 Playwright(WebGL2) 검수
문파전 3종(결계지 1~10단계·성소·보호막) · 유물 쟁탈전 확장 · 요신 토벌령 · 이면 사냥터 · 가호/숙제 탭 · 환전소 · 보상 감소 경고
세션을 짧게 나누어 실행(A·B·C1·C2·D·E) — SwiftShader WebGL 컨텍스트 수명 대응"""
import os, sys, time, threading, http.server, socketserver, functools
ROOT = "/workspace/work/dokkaebi-rpg/build/web"
OUT = "/workspace/work/dokkaebi-rpg/tools/shots_v7"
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
port = {"A": 8221, "B": 8222, "C1": 8223, "C2": 8224, "D": 8225, "E": 8226}.get(session, 8221)
serve(port)
logs, shots, failed, lost = [], [], [], []
with sync_playwright() as p:
    args = ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist",
            "--enable-webgl", "--autoplay-policy=no-user-gesture-required"]
    browser = p.chromium.launch(headless=True, args=args)
    page = browser.new_page(viewport={"width": 1280, "height": 720})
    def on_console(m):
        t = f"[{m.type}] {m.text[:300]}"
        logs.append(t)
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
        path = f"{OUT}/{name}.png"
        page.screenshot(path=path)
        shots.append(name)
        print("shot", name, f"t={round(time.time()-t0,1)}s", flush=True)
    def click(x, y, wait=0.5):
        page.mouse.click(x, y)
        time.sleep(wait)
    def worldmap_to(idx):
        click(1048, 93, 0.7)
        col, row = idx % 2, idx // 2
        cx, cy = 100.0 + col * 547.0, 124.0 + row * 122.0
        click(cx + 467.0, cy + 89.5, 2.6)
    def test_strong():
        click(896, 38, 0.6)          # TEST
        click(895, 166, 0.4)         # Lv.99 즉시 달성
        click(895, 227, 0.4)         # 영웅 장비 6부위
        click(895, 471, 0.4)         # 전체 도술 6돌파 완성
        click(725, 532, 0.4)         # 닫기

    if session == "A":
        shot("01_title_v060")
        click(640, 546, 3.3); shot("02_hud_v060")
        test_strong()
        click(1048, 93, 0.8); shot("03_worldmap_modal_v060")
        click(269, 648, 0.8); shot("04_mirror_modal_v060")
        click(320, 188, 2.9); shot("05_mirror_field_v060")
        click(1198, 38, 0.3)
        time.sleep(3.3); shot("06_mirror_auto_battle_v060")
    elif session == "B":
        click(640, 546, 3.2)
        test_strong()
        click(608, 93, 0.8); shot("07_arena_modal_3_v060")
        click(961, 190, 0.8); shot("08_defense_stage_modal_v060")
        click(567, 179, 2.4); shot("09_defense_battle_start_v060")
        time.sleep(3.3); shot("10_defense_battle_wave_v060")
        time.sleep(5.3); shot("11_defense_sanctum_buff_v060")
    elif session == "C1":
        click(640, 546, 3.2)
        test_strong()
        click(608, 93, 0.7); click(961, 350, 2.7); shot("12_relic_start_v060")
        time.sleep(4.0); shot("13_relic_battle_v060")
    elif session == "C2":
        click(640, 546, 3.2)
        test_strong()
        click(608, 93, 0.7); click(961, 510, 2.7); shot("14_trial_start_v060")
        time.sleep(3.4); shot("15_trial_battle_v060")
    elif session == "D":
        click(640, 546, 3.3)
        click(1072, 38, 0.7); click(887, 61, 0.8); shot("16_guardian_tab_v060")
        click(949, 61, 0.8); shot("17_quest_tab_v060")
        click(391, 61, 0.8); click(670, 124, 0.8); shot("18_shop_exchange_v060")
        click(515, 61, 0.8); shot("19_forge_set_v060")
        click(639, 61, 0.8); click(515, 155, 0.8); shot("20_dungeon_mirror_tab_v060")
    else:
        click(640, 546, 3.2)
        click(896, 38, 0.8); shot("21_test_modal_v060")
        click(385, 166, 0.4)          # 엽전 +10,000
        click(555, 471, 0.35)         # 기운석 +20 지급
        click(385, 532, 0.5)          # 가호 5종 전체 수집
        click(555, 532, 0.35); click(555, 532, 0.35)   # 곡옥 +5 ×2
        click(725, 532, 0.5)          # 닫기
        click(1072, 38, 0.7); click(887, 61, 0.8); click(166, 540, 0.7)
        shot("22_guardian_enhanced_v060")
        click(1198, 60, 0.5)
        worldmap_to(7)                                          # 귀문관 (Lv1 → 고위험 보상감소)
        time.sleep(0.5); shot("23_pass_highrisk_warning_v060")
        worldmap_to(0)
        click(1048, 93, 0.8); shot("24_worldmap_warnings_v060")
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
