#!/usr/bin/env python3
"""도깨비전: 여명록 v0.7.0 — 웹 빌드 Playwright(WebGL2) 검수
상태이상 연계 콤보 · 월드 보스 2종 · 외형 실제 반영(갓/무기/염색/오라/탈것) · 문파 창고/버프 · 메뉴 14탭 정렬 · 8구역 분위기
세션을 짧게 나누어 실행(A·B·C·D) — SwiftShader WebGL 컨텍스트 수명 대응"""
import os, sys, time, threading, http.server, socketserver, functools
ROOT = "/workspace/work/dokkaebi-rpg/build/web"
OUT = "/workspace/work/dokkaebi-rpg/tools/shots_v8"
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
port = {"A": 8231, "B": 8232, "C": 8233, "D": 8234}.get(session, 8231)
serve(port)
logs, shots, failed, lost = [], [], [], []
with sync_playwright() as p:
    args = ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist",
            "--enable-webgl", "--autoplay-policy=no-user-gesture-required"]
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
        click(cx + 467.0, cy + 89.5, 2.4)
    def open_test():
        click(896, 38, 0.6)
    def close_test():
        click(385, 593, 0.5)
    def tab(i, wait=0.7):
        click(128.75 + 52.5 * i, 61, wait)
    def walk(dy, sec=1.0):
        page.mouse.move(150, 566)
        page.mouse.down()
        page.mouse.move(150, 566 + dy)
        time.sleep(sec)
        page.mouse.up()
        time.sleep(0.35)

    if session == "A":
        shot("01_title_v070")
        click(640, 546, 3.3); shot("02_hud_village_v070")
        open_test(); click(895, 166, 0.4); click(895, 227, 0.4); shot("03_test_modal_v070")
        click(895, 532, 0.22); shot("04_combo_upfire_v070")
        time.sleep(1.1); shot("05_combo_after_v070")
        worldmap_to(2)                      # 안개 기슭
        time.sleep(0.6); shot("06_fog_atmosphere_v070")
        walk(-80, 1.15)
        open_test(); click(725, 532, 1.0); shot("07_worldboss_gumiho_v070")
        time.sleep(1.6); shot("08_worldboss_gumiho_battle_v070")
    elif session == "B":
        click(640, 546, 3.2)
        open_test(); click(555, 227, 0.4); close_test()
        click(1072, 38, 0.7); tab(3, 0.8); shot("09_outfit_tab_v070")
        click(630, 180, 0.35); click(223, 304, 0.35); click(819, 304, 0.35)
        click(337, 410, 0.35); click(819, 410, 0.35); click(726, 544, 0.4)
        shot("10_outfit_selected_v070")
        click(1178, 60, 0.7); time.sleep(0.5); shot("11_field_cloudtiger_v070")
        click(1198, 38, 0.3); time.sleep(2.6); shot("12_field_mount_motion_v070")
        click(1198, 38, 0.4)
        worldmap_to(1); time.sleep(0.6); shot("13_bamboo_atmosphere_v070")
        click(1072, 38, 0.7); tab(3, 0.7); click(919, 544, 0.4); click(1178, 60, 0.7)
        time.sleep(0.7); shot("14_field_blackhorse_v070")
        click(1072, 38, 0.7); tab(3, 0.7); click(1112, 544, 0.4); click(1178, 60, 0.7)
        time.sleep(0.7); shot("15_field_crane_v070")
    elif session == "C":
        click(640, 546, 3.2)
        open_test()
        click(385, 166, 0.35)   # gold
        click(385, 349, 0.35)   # contrib
        click(555, 288, 0.35)   # stones
        click(555, 471, 0.35)   # gistones
        click(895, 288, 0.35)   # yeongdan
        close_test()
        click(1072, 38, 0.7); tab(5, 0.8); shot("16_guild_tab_v070")
        click(760, 186, 0.35); click(760, 236, 0.35); click(760, 286, 0.35)
        click(745, 407, 0.35); click(745, 501, 0.35); click(745, 595, 0.4)
        shot("17_guild_buffs_v070")
        tab(4, 0.7); shot("18_shop_tab_v070")
        tab(6, 0.7); shot("19_forge_tab_v070")
        tab(8, 0.7); shot("20_dungeon_tab_v070")
        tab(12, 0.7); shot("21_guardian_tab_v070")
        tab(13, 0.7); shot("22_quest_tab_v070")
        tab(0, 0.7); shot("23_deck_tab_v070")
    else:
        click(640, 546, 3.2)
        open_test(); click(895, 166, 0.4); click(895, 227, 0.4); close_test()
        worldmap_to(3); time.sleep(0.6); shot("24_altar_atmosphere_v070")
        walk(-80, 1.15)
        open_test(); click(725, 532, 1.0); shot("25_worldboss_iron_v070")
        click(1198, 38, 0.3); time.sleep(2.6); shot("26_worldboss_iron_battle_v070")
        click(1198, 38, 0.4)
        worldmap_to(4); time.sleep(0.6); shot("27_waste_atmosphere_v070")
        worldmap_to(5); time.sleep(0.6); shot("28_cave_atmosphere_v070")
        worldmap_to(6); time.sleep(0.6); shot("29_ruins_atmosphere_v070")
        worldmap_to(7); time.sleep(0.6); shot("30_pass_atmosphere_v070")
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
