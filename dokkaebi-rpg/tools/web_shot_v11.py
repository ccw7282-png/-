#!/usr/bin/env python3
"""도깨비전: 여명록 v1.0.0 — 웹 빌드 Playwright(WebGL2) 검수
오프닝 스토리 1~3막 · 보스 등장 대사 배너 · 신기(神器) 6종 탭 · AUTO 연계 · 캐릭터 역동 모션(호흡·질주·돌진·도약·잔상)
세션을 짧게 나누어 실행(A·B·C·D·E·F). E 세션은 영상으로도 기록해 모션 프레임을 뽑는다."""
import os, sys, time, threading, http.server, socketserver, functools, glob, subprocess
ROOT = "/workspace/work/dokkaebi-rpg/build/web"
OUT = "/workspace/work/dokkaebi-rpg/tools/shots_v11"
VID = OUT + "/_video"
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
port = {"A": 8261, "B": 8262, "C": 8263, "D": 8264, "E": 8265, "F": 8266}.get(session, 8261)
serve(port)
logs, shots, failed, lost = [], [], [], []
with sync_playwright() as p:
    args = ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist",
            "--enable-webgl", "--autoplay-policy=no-user-gesture-required", "--disable-dev-shm-usage"]
    browser = p.chromium.launch(headless=True, args=args)
    bctx = None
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
        page.mouse.click(int(x), int(y))
        time.sleep(wait)

    def open_test(wait=0.6):
        click(896, 38, wait)

    def close_test(wait=0.5):
        click(555, 585, wait)

    def open_menu(wait=0.75):
        click(1072, 38, wait)

    def close_menu(wait=0.55):
        click(1178, 60, wait)

    def tab(i, wait=0.7):
        click(104 + 49 * i + 23, 61, wait)

    def story_start(wait_end=3.4):
        click(640, 546, 1.0)      # 여명록 펼치기 → 오프닝 제1막
        click(640, 608, 0.35)     # 다음 → 제2막
        click(640, 608, 0.35)     # 다음 → 제3막
        click(640, 608, wait_end) # 여명록 펼치기 → 게임 시작

    if session == "A":
        # 타이틀 v1.0.0 · 오프닝 3컷 스토리 · 마을 시작 · TEST 패널 34버튼
        shot("01_title_v100")
        click(640, 546, 1.0)
        shot("02_story_act1_v100")
        click(640, 608, 0.6)
        shot("03_story_act2_v100")
        click(640, 608, 0.6)
        shot("04_story_act3_v100")
        click(640, 608, 3.4)
        shot("05_village_start_v100")
        open_test()
        shot("06_test_modal_34_v100")
        close_test(0.5)
    elif session == "B":
        # [신기] 6종 탭 — 조각 보유·해금·승급·★5 완성 · [성장] 스토리 다시 보기 · 상점 신기 조각
        story_start()
        open_test()
        for _k in range(3):
            click(895, 532, 0.25)  # 신기 조각 +30 x3 = 90
        close_test(0.5)
        open_menu(); tab(14, 0.85)
        shot("10_relic_tab_shards_v100")
        click(150, 581, 0.55)   # 여명의 옥새 해금 ★1
        shot("11_relic_unlocked_v100")
        click(150, 581, 0.55)   # ★2 승급
        click(346, 581, 0.55)   # 청룡의 여의주 해금
        click(542, 581, 0.55)   # 삼족오의 깃털 해금
        shot("12_relic_tab_owned_v100")
        close_menu(0.5)
        open_test(); click(385, 585, 0.5); close_test(0.5)  # 신기 6종 전체 ★5
        open_menu(); tab(14, 0.85)
        shot("13_relic_tab_max_v100")
        tab(11, 0.8); shot("14_roadmap_story_btn_v100")
        tab(4, 0.8); shot("15_shop_relic_shard_v100")
        close_menu(0.5)
    elif session == "C":
        # 주요 보스 등장 대사 배너 — 혈월 마궁주 · 원시 마룡 · 구미호 요왕 · 철갑 도깨비 장군
        story_start()
        open_test()
        click(895, 161, 0.4)   # Lv.150 즉시 달성
        click(385, 532, 0.4)   # 신화 장비 6부위
        click(895, 426, 0.4)   # 전체 도술 6돌파
        close_test(0.5)
        click(1048, 93, 0.9); click(1114, 189, 1.6)  # 푸른 대숲 (TEST 칭호 배너 소화용)
        click(1048, 93, 0.9)   # 월드맵
        click(567, 581, 1.5)   # 9구역 혈월 마궁
        time.sleep(0.7)
        shot("20_bloodmoon_boss_dialogue_v100")
        time.sleep(0.2)
        shot("21_bloodmoon_boss_dialogue_clean_v100")
        time.sleep(0.4)
        shot("22_bloodmoon_boss_fight_v100")
        click(1048, 93, 0.9); click(1114, 581, 1.5)  # 10구역 태고의 심연
        time.sleep(1.1)
        shot("23_abyss_boss_dialogue_v100")
        time.sleep(0.8)
        shot("24_abyss_boss_fight_v100")
        open_test(); click(725, 479, 1.2)  # 월드 보스 즉시 소환 (구미호 요왕)
        shot("25_gumiho_dialogue_v100")
        click(1048, 93, 0.9); click(1114, 287, 1.6)  # 구름 제단
        open_test(); click(725, 479, 1.2)  # 월드 보스 즉시 소환 (철갑 도깨비 장군)
        shot("26_iron_dialogue_v100")
    elif session == "D":
        # 연계 콤보 시연(표식+화상→업화 폭발) · AUTO 전투
        story_start()
        open_test()
        click(895, 161, 0.4)   # Lv.150
        click(385, 532, 0.4)   # 신화 장비
        click(895, 426, 0.4)   # 도술 6돌파
        click(895, 479, 0.35)  # 연계 콤보 시연 → 모달 닫힘 + 업화 폭발
        shot("30_combo_upfire_v100")
        time.sleep(0.8)
        click(1048, 93, 0.9); click(1114, 189, 1.7)  # 푸른 대숲
        click(1198, 38, 0.5)   # AUTO ON
        time.sleep(2.2)
        shot("31_auto_battle_bamboo_v100")
        time.sleep(2.0)
        shot("32_auto_battle_bamboo2_v100")
    elif session == "E":
        # 캐릭터 역동 모션 — CDP 즉시 캡처(jpg→png)로 순간 동작(돌진·잔상·도약)을 잡는다
        import base64, io
        from PIL import Image as _PI
        cdp_s = page.context.new_cdp_session(page)

        def shot_fast(name):
            try:
                r = cdp_s.send("Page.captureScreenshot", {"format": "jpeg", "quality": 92})
                im = _PI.open(io.BytesIO(base64.b64decode(r["data"]))).convert("RGB")
                im.save(f"{OUT}/{name}.png")
                shots.append(name)
                print("shot_fast", name, f"t={round(time.time()-t0,1)}s", flush=True)
            except Exception as e:
                print("SHOT_FAIL", name, str(e)[:120], flush=True)

        story_start()
        open_test(); click(555, 214, 0.5); close_test(0.5)  # 전체 외형·탈것 해금
        open_menu(); tab(3, 0.9); click(726, 544, 0.65); close_menu(0.5)  # 구름 호랑이 탑승
        time.sleep(0.4)
        shot("40_mount_idle_v100")
        page.keyboard.down("d"); time.sleep(1.5)
        shot("41_mount_sprint_v100")
        time.sleep(0.3); page.keyboard.up("d"); time.sleep(0.3)
        page.mouse.click(1170, 610); time.sleep(0.09); shot_fast("42_mount_attack_v100"); time.sleep(0.7)
        open_menu(); tab(3, 0.9); click(147, 544, 0.65); close_menu(0.5)  # 탈것 해제
        time.sleep(0.4)
        shot("43_idle_v100")
        page.keyboard.down("d"); time.sleep(1.2)
        shot("44_run_v100")
        time.sleep(0.4); page.keyboard.up("d"); time.sleep(0.35)
        page.mouse.click(1170, 610); time.sleep(0.08); shot_fast("45_attack_lunge_v100"); time.sleep(0.6)  # 평타 돌진
        page.mouse.click(884, 420); time.sleep(0.08); shot_fast("46_skill_melee_v100"); time.sleep(0.8)   # 근접 도술(연환참)
        page.mouse.click(1062, 660); time.sleep(0.07); shot_fast("47_dodge_afterimage_v100"); time.sleep(0.7)  # 안개보 잔상
        page.mouse.click(1134, 450); time.sleep(0.22); shot_fast("48_ult_jump_v100")   # 각성비기 도약
        time.sleep(0.05); shot_fast("49_ult_land_v100"); time.sleep(0.5)               # 착지 충격파
        open_test(); page.mouse.click(895, 479); time.sleep(0.16); shot_fast("51_combo_upfire_v100")  # 연계 콤보 시연
        time.sleep(0.4)
        shot("52_end_motion_v100")
    elif session == "F":
        # 전체 메뉴 탭 UI 점검 (겹침·폰트 깨짐) — 스킬 덱 · 장비 · 도감 · 도술 · 가호 · 숙제
        story_start()
        open_test()
        click(895, 161, 0.35); click(385, 532, 0.4); click(895, 426, 0.35); click(895, 532, 0.3)
        close_test(0.5)
        open_menu()
        for i in [0, 1, 2, 9, 12, 13]:
            tab(i, 0.8)
            shot(f"60_tab{i}_v100")
        close_menu(0.5)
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
