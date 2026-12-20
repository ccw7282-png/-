#!/usr/bin/env python3
"""크로노 블레이드 v0.2.0 — AI 원본(ai_raw/v2) → 인게임 에셋 가공
 - 캐릭터/NPC/보스/몬스터/오브젝트: 배경 투명화(rembg u2net) + 트리밍 + 캔버스 정렬/리사이즈
 - 타일: seamless 처리 → tiles_<theme>_ground.jpg / tiles_<theme>_path.jpg + tiles_<theme>.png 아틀라스
 - 배경: 월드 크기(1664x960) 사전 베이크 bg_<theme>.jpg (유기적 흙길 마스크)
사용: python3 gen_v2_assets.py [cut|tiles|bg|all] [--force]
"""
import os, sys, math, time, random
import numpy as np
from PIL import Image, ImageFilter, ImageDraw
from rembg import remove, new_session

ROOT = "/workspace/work/zenonia-rpg"
RAW = f"{ROOT}/art_src/ai_raw/v2"
IMG = f"{ROOT}/assets/img"
os.makedirs(IMG, exist_ok=True)

THEMES = ["village", "mine", "forest", "canyon", "castle", "volcano", "airship", "outland", "sealed", "graveyard", "tower"]
WORLD_W, WORLD_H = 1664, 960

_session = None
def session():
    global _session
    if _session is None:
        _session = new_session("u2net")
    return _session

def cutout(name):
    """returns RGBA trimmed image"""
    src = Image.open(f"{RAW}/{name}.png").convert("RGB")
    out = remove(src, session=session())
    a = np.asarray(out)[:, :, 3]
    if (a > 128).mean() < 0.02:
        raise RuntimeError("empty cutout " + name)
    return out

def trim(im, thresh=18):
    a = np.asarray(im.split()[-1])
    ys, xs = np.where(a > thresh)
    if len(xs) == 0:
        return im
    return im.crop((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))

def fit_canvas(im, size, max_w, max_h, pad_bottom=4):
    im = trim(im)
    w, h = im.size
    sc = min(max_w / w, max_h / h)
    nw, nh = max(1, int(round(w * sc))), max(1, int(round(h * sc)))
    im = im.resize((nw, nh), Image.LANCZOS)
    cv = Image.new("RGBA", size, (0, 0, 0, 0))
    x = (size[0] - nw) // 2
    y = size[1] - nh - pad_bottom
    cv.alpha_composite(im, (max(0, x), max(0, y)))
    return cv

def make_seamless(im):
    """offset + feathered blend → tileable"""
    w, h = im.size
    arr = np.asarray(im.convert("RGB")).astype(np.float32)
    rolled = np.roll(np.roll(arr, h // 2, 0), w // 2, 1)
    yy, xx = np.mgrid[0:h, 0:w]
    dx = np.minimum(xx, w - 1 - xx) / (w * 0.22)
    dy = np.minimum(yy, h - 1 - yy) / (h * 0.22)
    m = np.clip(np.minimum(dx, dy), 0.0, 1.0)[..., None]
    m = m * m * (3 - 2 * m)
    out = rolled * m + arr * (1 - m)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))

# ---------------------------------------------------------------- 1) cutouts
HEROES = ["red", "luka", "arin", "teo"]
NPCS = ["smith", "shop", "elder", "tower", "save", "hellguide", "black"]
BOSSES = ["megaroks", "lampire", "roadagon", "radgal", "kenkai", "bardan", "tartalos", "basmoth", "bahager", "kumgar", "jerbatos", "morge", "tower_guardian"]
MONSTERS = ["zombie_miner", "zombie_farmer", "demon_scout", "prisoner", "franken", "demon_spider", "poison_slime", "goatman", "poison_larva", "hell_fly",
            "hellhound", "venom_frog", "bonehead", "stone_gargoyle", "stone_dragon", "stone_golem", "dead_miner", "evil_prisoner", "hallow_orb", "lizard_soldier",
            "hell_prisoner", "wood_mimic", "demon_farmer", "ogre_franken", "hell_spider", "demon_boom", "imp", "big_eye", "baphomet", "flying_sword",
            "demon_ranger", "metal_gargoyle", "berserk_croaker", "earth_dragon", "dark_imp", "jewel_mimic", "naga_general", "demon_sword", "dark_ent", "devil_assassin",
            "cyborg_zombie", "hell_claymore", "evil_soldier", "demon_fly", "cerberus", "beholder", "ghost_head", "hellfire", "hellhound_hell", "wraith"]
OBJS = ["tree_a", "tree_b", "tree_dead", "bush", "rock_a", "crystal", "portal", "house_smith", "house_shop", "house_small", "ruin_pillar", "gravestone", "lava_vent", "tower_obelisk", "crate", "lantern"]
BIG_OBJS = {"house_smith", "house_shop", "house_small"}

def do_cutouts(force=False):
    jobs = []
    for c in HEROES:
        jobs.append((f"hero_{c}_idle", f"player_{c}.png", "256x256", 244, 244))
        jobs.append((f"hero_{c}_atk", f"player_{c}_atk.png", "256x256", 244, 240))
    for k in NPCS:
        jobs.append((f"npc_{k}", f"npc_{k}.png", "256x256", 236, 236))
    for k in BOSSES:
        jobs.append((f"boss_{k}", f"boss_{k}.png", "384x384", 372, 368))
    for k in MONSTERS:
        jobs.append((f"mon_{k}", f"mon_{k}.png", "192x192", 180, 180))
    for k in OBJS:
        size = 320 if k in BIG_OBJS else 256
        jobs.append((f"obj_{k}", f"obj_{k}.png", f"{size}x{size}", size - 12, size - 12))
    t0 = time.time(); n = 0
    for src, dst, canvas, mw, mh in jobs:
        outp = f"{IMG}/{dst}"
        if not force and os.path.exists(outp) and os.path.getsize(outp) > 1000:
            continue
        size = tuple(int(x) for x in canvas.split("x"))
        im = cutout(src)
        cv = fit_canvas(im, size, mw, mh, pad_bottom=max(2, size[1] // 90))
        cv.save(outp)
        n += 1
        print(f"  cut {src} -> {dst} {cv.size}", flush=True)
    print(f"CUT_DONE {n}/{len(jobs)} in {time.time()-t0:.0f}s", flush=True)

# ---------------------------------------------------------------- 2) tiles
def do_tiles(force=False):
    for th in THEMES:
        g_src, p_src = f"{RAW}/tile_{th}_ground.png", f"{RAW}/tile_{th}_path.png"
        g_out, p_out = f"{IMG}/tiles_{th}_ground.jpg", f"{IMG}/tiles_{th}_path.jpg"
        if force or not (os.path.exists(g_out) and os.path.exists(p_out)):
            g = make_seamless(Image.open(g_src).convert("RGB")).resize((640, 640), Image.LANCZOS)
            p = make_seamless(Image.open(p_src).convert("RGB")).resize((640, 640), Image.LANCZOS)
            g.save(g_out, quality=90)
            p.save(p_out, quality=90)
            print(f"  tile {th} seamless saved", flush=True)
        # 8x8 atlas(64px) — 호환용 tiles_<theme>.png
        atlas_out = f"{IMG}/tiles_{th}.png"
        if force or not os.path.exists(atlas_out):
            g = Image.open(g_out); p = Image.open(p_out)
            atlas = Image.new("RGB", (512, 512))
            for i in range(8):
                sx = (i % 4) * 160; sy = ((i // 4) % 2) * 160
                t = g.crop((sx, sy, sx + 128, sy + 128)).resize((64, 64), Image.LANCZOS)
                atlas.paste(t, (i * 64, 0))
            for i in range(8):
                sx = (i % 4) * 160; sy = ((i // 4) % 2) * 160
                t = p.crop((sx, sy, sx + 128, sy + 128)).resize((64, 64), Image.LANCZOS)
                atlas.paste(t, (i * 64, 64))
            # rows 2..7: 반복 변형
            for r in range(2, 8):
                for c in range(8):
                    src = g if (r + c) % 2 == 0 else p
                    sx = ((c * 37 + r * 53) % 4) * 160; sy = (((c + r) % 2)) * 160
                    t = src.crop((sx, sy, sx + 128, sy + 128)).resize((64, 64), Image.LANCZOS)
                    atlas.paste(t, (c * 64, r * 64))
            atlas.save(atlas_out)
    print("TILES_DONE", flush=True)

def _noise(w, h, cells, seed):
    rng = np.random.default_rng(seed)
    low = rng.random((max(2, h // cells), max(2, w // cells))).astype(np.float32)
    im = Image.fromarray((low * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    return (np.asarray(im).astype(np.float32) / 255.0 - 0.5) * 2.0

def _tile_to(tex, w, h):
    arr = np.asarray(tex)
    th, tw = arr.shape[:2]
    reps_y = int(math.ceil(h / th)); reps_x = int(math.ceil(w / tw))
    tiled = np.tile(arr, (reps_y, reps_x, 1))
    return tiled[:h, :w]

def do_bg(force=False):
    w, h = WORLD_W, WORLD_H
    wx, wy = w * 0.5, h * 0.5
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    for ti, th in enumerate(THEMES):
        outp = f"{IMG}/bg_{th}.jpg"
        if not force and os.path.exists(outp):
            continue
        gtex = Image.open(f"{IMG}/tiles_{th}_ground.jpg").convert("RGB")
        ptex = Image.open(f"{IMG}/tiles_{th}_path.jpg").convert("RGB")
        # 2x2 mirror tiling for extra organic feel (no visible repeat seams)
        g = Image.new("RGB", (640 * 2, 640 * 2))
        g.paste(gtex, (0, 0)); g.paste(gtex.transpose(Image.FLIP_LEFT_RIGHT), (640, 0))
        g.paste(gtex.transpose(Image.FLIP_TOP_BOTTOM), (0, 640)); g.paste(gtex.transpose(Image.ROTATE_180), (640, 640))
        p = Image.new("RGB", (640 * 2, 640 * 2))
        p.paste(ptex, (0, 0)); p.paste(ptex.transpose(Image.FLIP_LEFT_RIGHT), (640, 0))
        p.paste(ptex.transpose(Image.FLIP_TOP_BOTTOM), (0, 640)); p.paste(ptex.transpose(Image.ROTATE_180), (640, 640))
        gA = _tile_to(g, w, h).astype(np.float32)
        pA = _tile_to(p, w, h).astype(np.float32)
        n1 = _noise(w, h, 90, 100 + ti)
        n2 = _noise(w, h, 120, 200 + ti)
        n3 = _noise(w, h, 40, 300 + ti)
        road_w = 118 + n1 * 34          # half width vertical road
        road_h = 104 + n2 * 30
        dv = road_w - np.abs(xx - wx)
        dh = road_h - np.abs(yy - wy)
        dplaza = 152 + n3 * 22 - np.sqrt((xx - wx) ** 2 + (yy - wy) ** 2)
        edge = np.maximum(np.maximum(dv, dh), dplaza)
        m = np.clip(edge / 46.0 + 0.5, 0.0, 1.0)
        m = m * m * (3 - 2 * m)
        # subtle darker rim near tile edges for path
        rim = np.clip(edge / 10.0 + 0.5, 0.0, 1.0) - m
        out = gA * (1 - m[..., None]) + pA * m[..., None]
        out = out * (1.0 - 0.10 * np.clip(rim, 0, 1)[..., None])
        # border wall vignette (16px)
        bx = np.minimum(xx, w - 1 - xx); by = np.minimum(yy, h - 1 - yy)
        bd = np.minimum(bx, by) / 30.0
        vig = np.clip(bd, 0.0, 1.0) * 0.16 + 0.84
        out = out * vig[..., None]
        # slight bottom shading
        out = out * (1.0 - 0.06 * (yy / h))[..., None]
        Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(outp, quality=86)
        print(f"  bg {th} saved", flush=True)
    print("BG_DONE", flush=True)

if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    force = "--force" in sys.argv
    mode = args[0] if args else "all"
    t0 = time.time()
    if mode in ("cut", "all"):
        do_cutouts(force)
    if mode in ("tiles", "all"):
        do_tiles(force)
    if mode in ("bg", "all"):
        do_bg(force)
    print(f"ALL_DONE in {time.time()-t0:.0f}s", flush=True)
