#!/usr/bin/env python3
"""AI 생성 키아트(타이틀 배경, 4직업 SD 일러스트, 앱 아이콘) — work/zenonia-rpg/art_src/ai_raw 로 저장."""
import subprocess, os, concurrent.futures, sys, time

OUT = "/workspace/work/zenonia-rpg/art_src/ai_raw"
os.makedirs(OUT, exist_ok=True)

STYLE = ("classic 2D Korean mobile action RPG style, chibi SD proportions about 2.5 heads tall, "
         "thick bold dark outlines, vibrant saturated primary colors, crisp cel shading and glossy highlights, "
         "cartoon fantasy, clean readable silhouette")
BG = "isolated on a plain flat solid light gray background, centered, full body visible head to toe, no shadow, no text, no logo, no UI, no watermark"

JOBS = {
"title_bg": ("Epic 16:9 title screen key art for a classic 2D mobile action RPG, four chibi-proportioned heroes "
             "(a red-haired greatsword berserker, a dual-pistol gunner, a violet arcane fist mage, a golden mace paladin) "
             "standing on a cliff of ancient ruins facing a colossal horned demon lord silhouette rising from a swirling purple "
             "time rift, giant golden clock gears and floating hourglasses in a crimson-violet sunset sky, sparks and magic trails, "
             "bright saturated colors, bold cartoon lineart, cel-shaded painterly, wide 16:9, no text, no logo, no UI, no watermark"),
"char_red": ("Full body 2D game character illustration, " + STYLE + ", cheerful heroic berserker warrior with a huge red steel greatsword, "
             "spiky crimson hair, bright red scarf, heavy iron pauldrons, brown leather armor, confident grin, front three-quarter view, " + BG),
"char_luka": ("Full body 2D game character illustration, " + STYLE + ", agile mechanic gunner boy with twin silver pistols, "
              "orange aviator jacket, yellow goggles on forehead, sandy brown hair, utility belt, smirk, front three-quarter view, " + BG),
"char_arin": ("Full body 2D game character illustration, " + STYLE + ", arcane martial mage girl with glowing cyan psychic orbs floating around her hands, "
              "violet and teal robe with gold trim, long dark blue hair, determined eyes, front three-quarter view, " + BG),
"char_teo": ("Full body 2D game character illustration, " + STYLE + ", holy paladin knight with a golden mace and a big white-gold kite shield with sun emblem, "
             "shining white and gold armor, short blond hair, calm confident face, front three-quarter view, " + BG),
"app_icon": ("Mobile game app icon, " + STYLE + ", a greatsword crossing a glowing golden clock gear over a swirling purple time rift, "
             "rich red and purple background with sparkles, bold dark outline, square composition, no text, no letters, no watermark"),
}

def run(item):
    name, prompt = item
    out = f"{OUT}/{name}.png"
    if os.path.exists(out) and os.path.getsize(out) > 10000:
        return name, "skip"
    t = time.time()
    r = subprocess.run(["images", prompt, "--out", out], capture_output=True, text=True, cwd="/workspace")
    return name, f"rc={r.returncode} {time.time()-t:.0f}s {r.stdout.strip()[-120:]} {r.stderr.strip()[-120:]}"

if __name__ == "__main__":
    names = sys.argv[1:] or list(JOBS)
    items = [(n, JOBS[n]) for n in names]
    with concurrent.futures.ThreadPoolExecutor(max_workers=3) as ex:
        for name, msg in ex.map(run, items):
            print(name, msg, flush=True)
    print("ALL_DONE", flush=True)
