#!/usr/bin/env python3
"""타일셋 · 소품 · 아이콘 · AI아트 후처리 생성기 (크로노 블레이드 v0.1.0)"""
import os, math, random
from PIL import Image, ImageDraw, ImageFilter
import numpy as np

ROOT = "/workspace/work/zenonia-rpg"
IMG = f"{ROOT}/assets/img"
AI = f"{ROOT}/art_src/ai_raw"
os.makedirs(IMG, exist_ok=True)

def hx(s, a=255):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)

def shade(c, f):
    return (max(0, min(255, int(c[0] * f))), max(0, min(255, int(c[1] * f))), max(0, min(255, int(c[2] * f))), c[3])

T = 64  # tile size
# 테마별 팔레트
THEMES = {
    "village": dict(g=["#5cbc4e", "#52b046", "#66c456", "#4ca440"], gd="#3f8a36", path=["#e0c080", "#d4b270"], pathd="#b8945a",
                    spec=["#4ab0f0", "#3a9ce0"], specd="#2a7cb8", wall=["#8a8a9a", "#7a7a8a"], walltop="#b0b0c0", walld="#4a4a5a",
                    deco=["#ffe14a", "#ff8ab0", "#ffffff"], prop="tree"),
    "mine": dict(g=["#8a6844", "#7c5c3a", "#966f4a", "#735236"], gd="#5a4028", path=["#9a9088", "#8a8078"], pathd="#5a5048",
                 spec=["#3a6a8a", "#2f5a7a"], specd="#1f3a5a", wall=["#5a4230", "#4a3626"], walltop="#7a5c42", walld="#2e2016",
                 deco=["#c8a858", "#8a8a8a", "#5a4030"], prop="rock"),
    "forest": dict(g=["#3a9a48", "#339042", "#44a450", "#2e863c"], gd="#22642e", path=["#9a7a4a", "#8a6a3e"], pathd="#6a4e2c",
                   spec=["#2a7a8a", "#236a7a"], specd="#154a5a", wall=["#2a6a34", "#245e2e"], walltop="#4a9a54", walld="#123a1c",
                   deco=["#ffe14a", "#ff6a8a", "#c8ffb0"], prop="pine"),
    "canyon": dict(g=["#d89a56", "#cc8e4c", "#e2a462", "#c48644"], gd="#a06a36", path=["#b8824e", "#aa7646"], pathd="#7a5028",
                   spec=["#8a5a3a", "#7a4e32"], specd="#4e2e1a", wall=["#a8643a", "#98582e"], walltop="#d08a54", walld="#5a3018",
                   deco=["#f0c078", "#8a5a3a", "#6a4226"], prop="cactus"),
    "volcano": dict(g=["#4a3030", "#422a2a", "#523636", "#3a2424"], gd="#241414", path=["#5e3e36", "#523630"], pathd="#2e1a16",
                    spec=["#ff7a2a", "#ffb02a"], specd="#c84a12", wall=["#3a2424", "#2e1c1c"], walltop="#6a3e36", walld="#160c0c",
                    deco=["#ff8a3a", "#c85a2a", "#5a3030"], prop="crystal_red"),
    "castle": dict(g=["#7e7e92", "#747488", "#88889c", "#6c6c80"], gd="#4e4e62", path=["#b83a3a", "#aa3232"], pathd="#7a2222",
                   spec=["#3a4a8a", "#32427a"], specd="#1e2a5a", wall=["#5a5a70", "#4e4e64"], walltop="#9a9ab0", walld="#2a2a3e",
                   deco=["#c8a84a", "#8a8aa0", "#e8e8f0"], prop="pillar"),
    "airship": dict(g=["#b8864a", "#ac7c42", "#c29050", "#a0743c"], gd="#6e4a24", path=["#9a6a3a", "#8e6234"], pathd="#5a3c1e",
                    spec=["#c8a03a", "#b8902e"], specd="#7a5a1a", wall=["#8a5a2e", "#7c5028"], walltop="#d0a05a", walld="#4a2e14",
                    deco=["#ffd24a", "#e8e0d0", "#7a8a9a"], prop="brass"),
    "outland": dict(g=["#6e5e80", "#645474", "#786888", "#5a4a6c"], gd="#3c2e50", path=["#8e7ea4", "#827298"], pathd="#584a70",
                    spec=["#3a8a8a", "#2f7a7a"], specd="#1a4a4a", wall=["#463a5c", "#3c304e"], walltop="#7a6a94", walld="#221830",
                    deco=["#8affd8", "#b08ae0", "#d8c8f0"], prop="deadtree"),
    "sealed": dict(g=["#40305e", "#382a52", "#483868", "#312448"], gd="#201636", path=["#5e4e92", "#54468a"], pathd="#34285e",
                   spec=["#4de3ff", "#7affd8"], specd="#1e6a8a", wall=["#2e2248", "#281e3e"], walltop="#6a58a0", walld="#140e26",
                   deco=["#4de3ff", "#b06aff", "#8affd8"], prop="runestone"),
    "tower": dict(g=["#2e2e72", "#28286a", "#34347c", "#242462"], gd="#14143a", path=["#4e4e9a", "#464690"], pathd="#2a2a66",
                  spec=["#ff5ad8", "#5ae0ff"], specd="#8a2a8a", wall=["#20205a", "#1a1a50"], walltop="#6a6ad0", walld="#0c0c2e",
                  deco=["#ffe14a", "#7ae0ff", "#ff8af0"], prop="crystal_blue"),
    "graveyard": dict(g=["#52604e", "#4a5846", "#5a6856", "#424e3e"], gd="#2a3628", path=["#7a7a80", "#6e6e74"], pathd="#46464c",
                      spec=["#3a4a5a", "#324252"], specd="#1a2a3a", wall=["#364434", "#2e3c2c"], walltop="#6a7a66", walld="#182414",
                      deco=["#a8c8a0", "#8a8a8a", "#c8d8c0"], prop="tomb"),
}

def noise_tex(w, h, base, rng, amp=10, dots=160):
    arr = np.zeros((h, w, 4), dtype=np.uint8)
    arr[:, :, 0] = base[0]; arr[:, :, 1] = base[1]; arr[:, :, 2] = base[2]; arr[:, :, 3] = 255
    im = Image.fromarray(arr, "RGBA")
    d = ImageDraw.Draw(im)
    for _ in range(dots):
        x = rng.randint(0, w - 1); y = rng.randint(0, h - 1)
        s = rng.choice([1, 1, 2, 2, 3])
        c = shade(base, 1.0 + rng.uniform(-amp, amp) / 100.0)
        d.rectangle([x, y, x + s, y + s], fill=c)
    return im

def tile_ground(base, rng):
    im = noise_tex(T, T, hx(base), rng)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, T - 1, T - 1], outline=shade(hx(base), 0.9), width=1)
    return im

def tile_path(base, rng):
    im = noise_tex(T, T, hx(base), rng, amp=8, dots=90)
    d = ImageDraw.Draw(im)
    for _ in range(5):
        x = rng.randint(4, 56); y = rng.randint(4, 56)
        r = rng.randint(3, 6)
        d.ellipse([x - r, y - r * 0.7, x + r, y + r * 0.7], fill=shade(hx(base), 0.86), outline=shade(hx(base), 0.74))
    return im

def tile_spec(base, rng, theme):
    im = noise_tex(T, T, hx(base), rng, amp=12, dots=40)
    d = ImageDraw.Draw(im)
    if theme in ("volcano",):
        for _ in range(4):
            pts = [(rng.randint(0, 63), rng.randint(0, 63)) for _ in range(3)]
            d.line(pts, fill=hx("#ffe16a"), width=2)
    elif theme in ("tower", "sealed"):
        for _ in range(6):
            x, y = rng.randint(8, 56), rng.randint(8, 56)
            d.rectangle([x - 1, y - 1, x + 1, y + 1], fill=shade(hx(base), 1.5))
    elif theme in ("village", "forest"):
        d.arc([8, 20, 40, 44], 200, 340, fill=shade(hx(base), 1.35), width=2)
        d.arc([26, 34, 58, 58], 200, 340, fill=shade(hx(base), 1.35), width=2)
    else:
        for _ in range(5):
            x, y = rng.randint(6, 58), rng.randint(6, 58)
            d.line([(x - 5, y), (x + 5, y)], fill=shade(hx(base), 1.25), width=2)
    return im

def tile_wall(face, top, dark, rng, variant):
    im = Image.new("RGBA", (T, T), hx(dark))
    d = ImageDraw.Draw(im)
    # 석재/암반 블록
    bh = 16
    for row in range(4):
        y0 = row * bh
        off = 0 if row % 2 == 0 else 16
        for col in range(-1, 5):
            x0 = col * 32 + off
            c = shade(hx(face), rng.uniform(0.9, 1.08))
            d.rectangle([x0 + 1, y0 + 1, x0 + 31, y0 + bh - 1], fill=c, outline=hx(dark), width=2)
    # 상단 하이라이트
    d.rectangle([0, 0, T, 5], fill=hx(top))
    d.line([(0, 5), (T, 5)], fill=hx(dark), width=2)
    for _ in range(6):
        x, y = rng.randint(4, 60), rng.randint(8, 58)
        d.line([(x, y), (x + rng.randint(-5, 5), y + rng.randint(3, 8))], fill=hx(dark), width=1)
    return im

def tile_walltop(top, face, dark, rng):
    im = Image.new("RGBA", (T, T), hx(top))
    d = ImageDraw.Draw(im)
    for _ in range(28):
        x, y = rng.randint(0, 63), rng.randint(0, 63)
        d.rectangle([x, y, x + rng.choice([1, 2]), y + rng.choice([1, 2])], fill=shade(hx(top), rng.uniform(0.86, 1.12)))
    d.rectangle([0, 0, T - 1, T - 1], outline=hx(dark), width=2)
    d.line([(0, 54), (T, 54)], fill=hx(face), width=4)
    return im

def tile_deco(base, rng, theme, deco):
    im = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    kind = rng.randint(0, 2)
    c = hx(deco[kind])
    if kind == 0:  # 꽃/자갈
        for _ in range(4):
            x, y = rng.randint(8, 56), rng.randint(8, 56)
            d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=c, outline=shade(c, 0.6))
            d.ellipse([x - 1, y - 1, x + 1, y + 1], fill=(255, 255, 255, 230))
    elif kind == 1:  # 풀/금속 파편
        for _ in range(3):
            x, y = rng.randint(10, 52), rng.randint(14, 54)
            d.line([(x, y), (x - 4, y - 7)], fill=c, width=2)
            d.line([(x, y), (x + 4, y - 7)], fill=c, width=2)
            d.line([(x, y), (x, y - 8)], fill=c, width=2)
    else:
        x, y = rng.randint(14, 50), rng.randint(14, 50)
        d.ellipse([x - 6, y - 4, x + 6, y + 4], fill=shade(hx(base), 0.72), outline=shade(hx(base), 0.55))
    return im

def gen_tileset(theme, pal):
    rng = random.Random(hash(theme) & 0xffff)
    atlas = Image.new("RGBA", (T * 8, T * 8), (0, 0, 0, 0))
    # 0-3 ground
    for i in range(4):
        atlas.paste(tile_ground(pal["g"][i], rng), ((i % 8) * T, 0))
    # 4-5 path
    atlas.paste(tile_path(pal["path"][0], rng), (4 * T, 0))
    atlas.paste(tile_path(pal["path"][1], rng), (5 * T, 0))
    # 6-7 special
    atlas.paste(tile_spec(pal["spec"][0], rng, theme), (6 * T, 0))
    atlas.paste(tile_spec(pal["spec"][1], rng, theme), (7 * T, 0))
    # 8-11 wall face variants (row 1)
    for i in range(4):
        atlas.paste(tile_wall(pal["wall"][0], pal["walltop"], pal["walld"], rng, i), (i * T, T))
    # 12-15 wall top variants (row 1 cols 4-7)
    for i in range(4):
        atlas.paste(tile_walltop(pal["walltop"], pal["wall"][0], pal["walld"], rng), ((4 + i) * T, T))
    # 16-23 deco (row 2 cols 0-7)
    for i in range(8):
        atlas.paste(tile_deco(pal["g"][0], rng, theme, pal["deco"]), (i * T, 2 * T))
    # 24-31 path variants with deco edge (row 3) — reuse path + dark edge
    for i in range(8):
        base = tile_path(pal["path"][i % 2], rng)
        atlas.paste(base, (i * T, 3 * T))
    atlas.save(f"{IMG}/tiles_{theme}.png")

# ---------- props atlas (4 cols x 2 rows, 128px cells) ----------
def gen_props(theme, pal):
    W = 128; SS = 2
    sheet = Image.new("RGBA", (4 * W, 2 * W), (0, 0, 0, 0))
    OUT = (22, 16, 34, 255)
    def cell(idx):
        im = Image.new("RGBA", (W * SS, W * SS), (0, 0, 0, 0))
        return im, ImageDraw.Draw(im)
    def finish(im, idx):
        im = im.resize((W, W), Image.LANCZOS)
        sheet.paste(im, ((idx % 4) * W, (idx // 4) * W))
    S = SS
    def el(d, x, y, rx, ry, fill, outline=None, w=0):
        d.ellipse([(x - rx) * S, (y - ry) * S, (x + rx) * S, (y + ry) * S], fill=fill, outline=outline, width=w * S)
    def rc(d, x0, y0, x1, y1, r, fill, outline=None, w=0):
        d.rounded_rectangle([x0 * S, y0 * S, x1 * S, y1 * S], radius=r * S, fill=fill, outline=outline, width=w * S)
    def pg(d, pts, fill, outline=None, w=0):
        p = [(x * S, y * S) for x, y in pts]
        d.polygon(p, fill=fill)
        if outline: d.line(p + [p[0]], fill=outline, width=w * S, joint="curve")
    prop = pal["prop"]
    leaf = hx(pal["g"][0]); leafd = shade(leaf, 0.72); leafh = shade(leaf, 1.25)
    # 0: main tree / theme prop
    im, d = cell(0)
    if prop in ("tree", "pine"):
        rc(d, 56, 72, 70, 114, 3, hx("#7a5230"), OUT, 3)
        if prop == "tree":
            el(d, 64, 52, 34, 26, leaf, OUT, 3); el(d, 42, 62, 22, 18, leafd, OUT, 3); el(d, 86, 62, 22, 18, leaf, OUT, 3)
            el(d, 56, 42, 18, 12, leafh, None); el(d, 64, 34, 12, 9, leafh, None)
            el(d, 50, 54, 4, 4, hx("#ff5a6a"), None); el(d, 78, 48, 4, 4, hx("#ffd24a"), None); el(d, 70, 66, 4, 4, hx("#ff5a6a"), None)
        else:
            for i, (w2, y) in enumerate(((30, 58), (24, 78), (18, 94))):
                pg(d, [(64, y - 34), (64 + w2, y + 12), (64 - w2, y + 12)], leaf if i % 2 == 0 else leafh, OUT, 3)
    elif prop in ("crystal_red", "crystal_blue"):
        c1 = hx("#ff6a3a" if prop == "crystal_red" else "#6ae8ff"); c2 = shade(c1, 1.4)
        pg(d, [(56, 112), (40, 70), (56, 44), (70, 72)], c1, OUT, 3); pg(d, [(60, 112), (62, 56), (82, 34), (92, 70), (84, 112)], shade(c1, 0.86), OUT, 3)
        pg(d, [(60, 44), (66, 58), (60, 76), (54, 58)], c2, None)
        el(d, 84, 60, 4, 4, (255, 255, 255, 200), None)
    elif prop == "deadtree":
        bk = hx("#6a5a4a")
        pg(d, [(56, 112), (50, 70), (40, 44), (48, 48), (58, 64), (70, 40), (76, 44), (66, 76), (72, 112)], bk, OUT, 3)
        pg(d, [(48, 60), (26, 44), (30, 56), (46, 74)], bk, OUT, 3)
    elif prop == "brass":
        br = hx("#d0a04a"); brd = shade(br, 0.7)
        rc(d, 44, 66, 84, 112, 6, br, OUT, 3); rc(d, 48, 46, 80, 72, 6, shade(br, 1.12), OUT, 3)
        el(d, 64, 58, 10, 10, hx("#6ae8ff"), OUT, 3); rc(d, 40, 92, 88, 100, 3, brd, OUT, 3)
        el(d, 64, 42, 5, 7, hx("#e8e8f0"), OUT, 2)
    elif prop == "runestone":
        st = hx("#5a4a8a"); rc(d, 46, 40, 82, 112, 8, st, OUT, 3)
        pg(d, [(64, 52), (74, 68), (64, 86), (54, 68)], hx("#4de3ff"), OUT, 2)
        el(d, 64, 68, 4, 4, (255, 255, 255, 230), None)
        d.line([(56 * S, 98 * S), (72 * S, 98 * S)], fill=hx("#b06aff"), width=3 * S)
    elif prop == "tomb":
        st = hx("#8a8a9a"); rc(d, 46, 56, 82, 112, 14, st, OUT, 3)
        d.line([(58 * S, 74 * S), (70 * S, 74 * S)], fill=OUT, width=3 * S); d.line([(64 * S, 68 * S), (64 * S, 86 * S)], fill=OUT, width=3 * S)
        rc(d, 38, 106, 90, 116, 3, shade(st, 0.7), OUT, 3)
    elif prop == "pillar":
        st = hx("#a8a8bc"); rc(d, 44, 34, 84, 106, 4, st, OUT, 3); rc(d, 36, 26, 92, 38, 4, shade(st, 1.12), OUT, 3); rc(d, 38, 102, 90, 116, 4, shade(st, 0.8), OUT, 3)
        d.line([(52 * S, 44 * S), (52 * S, 100 * S)], fill=shade(st, 0.8), width=2 * S); d.line([(76 * S, 44 * S), (76 * S, 100 * S)], fill=shade(st, 0.8), width=2 * S)
    else:  # rock
        st = hx(pal["wall"][0]); pg(d, [(34, 108), (42, 70), (58, 50), (82, 58), (96, 84), (90, 108)], st, OUT, 3)
        pg(d, [(58, 50), (70, 62), (60, 74), (48, 66)], shade(st, 1.25), None)
    finish(im, 0)
    # 1: rock variant
    im, d = cell(1)
    st = hx(pal["wall"][0]); pg(d, [(28, 110), (38, 78), (56, 62), (78, 68), (94, 88), (92, 110)], st, OUT, 3)
    pg(d, [(56, 62), (72, 74), (62, 86), (46, 78)], shade(st, 1.28), None)
    el(d, 60, 100, 6, 4, shade(st, 0.7), None)
    finish(im, 1)
    # 2: torch/brazier
    im, d = cell(2)
    rc(d, 58, 70, 70, 112, 3, hx("#6a4a2a"), OUT, 3); rc(d, 46, 60, 82, 70, 4, hx("#8a6a3a"), OUT, 3)
    el(d, 64, 48, 18, 20, (255, 150, 40, 120), None); el(d, 64, 50, 11, 14, hx("#ff9a2e"), OUT, 2); el(d, 64, 54, 6, 8, hx("#ffe14a"), None)
    finish(im, 2)
    # 3: crystal / theme item
    im, d = cell(3)
    c1 = hx(pal["deco"][0]) if theme not in ("volcano",) else hx("#ffb02a")
    pg(d, [(64, 38), (82, 66), (74, 104), (54, 104), (46, 66)], c1, OUT, 3)
    pg(d, [(64, 46), (74, 66), (68, 90), (60, 90), (54, 66)], shade(c1, 1.45), None)
    el(d, 56, 72, 4, 5, (255, 255, 255, 200), None)
    finish(im, 3)
    # 4: barrel / chest
    im, d = cell(4)
    rc(d, 40, 60, 88, 108, 6, hx("#b07a3a"), OUT, 3); rc(d, 40, 74, 88, 82, 2, hx("#e8c050"), OUT, 2); rc(d, 40, 92, 88, 100, 2, hx("#e8c050"), OUT, 2)
    el(d, 50, 68, 4, 4, shade(hx("#b07a3a"), 0.7), None); el(d, 78, 68, 4, 4, shade(hx("#b07a3a"), 0.7), None)
    finish(im, 4)
    # 5: bush/flowers
    im, d = cell(5)
    el(d, 64, 92, 30, 20, leafd, OUT, 3); el(d, 48, 86, 18, 16, leaf, OUT, 3); el(d, 80, 86, 18, 16, leaf, OUT, 3); el(d, 64, 76, 16, 15, leafh, OUT, 3)
    for cx, cy, cc in ((52, 78, "#ff6a8a"), (74, 76, "#ffe14a"), (64, 96, "#ff8ab0")):
        el(d, cx, cy, 5, 5, hx(pal["deco"][1] if cc == "#ffe14a" else cc), OUT, 2)
    finish(im, 5)
    # 6: statue/pillar/signpost
    im, d = cell(6)
    st = hx("#9a9aae") if theme in ("castle", "village") else hx(pal["wall"][0])
    rc(d, 46, 96, 82, 116, 4, shade(st, 0.8), OUT, 3); rc(d, 52, 60, 76, 100, 6, st, OUT, 3); el(d, 64, 50, 14, 14, shade(st, 1.12), OUT, 3)
    el(d, 59, 48, 2.5, 3, OUT, None); el(d, 69, 48, 2.5, 3, OUT, None)
    finish(im, 6)
    # 7: bones / mushroom / skull
    im, d = cell(7)
    el(d, 64, 88, 18, 16, hx("#e8e2cf"), OUT, 3); el(d, 56, 86, 4, 5, OUT, None); el(d, 72, 86, 4, 5, OUT, None)
    for i in range(3): d.rectangle([(58 + i * 5) * S, 98 * S, (61 + i * 5) * S, 104 * S], fill=OUT)
    rc(d, 86, 96, 112, 110, 3, hx("#e8e2cf"), OUT, 3)
    finish(im, 7)
    sheet.save(f"{IMG}/props_{theme}.png")

# ---------- 아이콘 (64px) ----------
def icon_canvas():
    SS = 3; S = 64 * SS
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # 배경 라운드 사각형 (그라데이션)
    for y in range(S):
        f = 0.75 + 0.5 * (y / S)
        d.line([(0, y), (S, y)], fill=(int(34 * f), int(40 * f), int(72 * f), 255))
    mask = Image.new("L", (S, S), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle([2, 2, S - 2, S - 2], radius=int(S * 0.2), fill=255)
    im.putalpha(mask)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([2, 2, S - 2, S - 2], radius=int(S * 0.2), outline=(255, 205, 80, 255), width=int(S * 0.045))
    d.rounded_rectangle([int(S * 0.08), int(S * 0.08), int(S * 0.92), int(S * 0.92)], radius=int(S * 0.15), outline=(20, 16, 34, 200), width=int(S * 0.02))
    return im, d, SS, S

def save_icon(im, name):
    im = im.resize((64, 64), Image.LANCZOS)
    im.save(f"{IMG}/{name}.png")

def ic_poly(d, S, pts, fill, outline=(22, 16, 34, 255), w=0.04):
    p = [(x * S, y * S) for x, y in pts]
    d.polygon(p, fill=fill)
    d.line(p + [p[0]], fill=outline, width=int(w * S), joint="curve")

def ic_ell(d, S, cx, cy, rx, ry, fill, outline=(22, 16, 34, 255), w=0.04):
    d.ellipse([(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S], fill=fill, outline=outline, width=int(w * S))

def ic_line(d, S, pts, fill, w=0.06):
    d.line([(x * S, y * S) for x, y in pts], fill=fill, width=int(w * S), joint="curve")

def make_icons():
    W = (255, 255, 255, 255); OUT = (22, 16, 34, 255)
    # ---- 장비 아이콘
    def eq(name, fn):
        im, d, SS, S = icon_canvas(); fn(d, S); save_icon(im, name)
    eq("eq_weapon_red", lambda d, S: (ic_poly(d, S, [(0.2, 0.86), (0.36, 0.6), (0.76, 0.16), (0.86, 0.24), (0.5, 0.7), (0.3, 0.9)], (232, 240, 250, 255)), ic_poly(d, S, [(0.4, 0.62), (0.78, 0.22), (0.82, 0.26), (0.46, 0.68)], (232, 60, 60, 255), None), ic_line(d, S, [(0.24, 0.78), (0.4, 0.86)], (255, 205, 60, 255), 0.08)))
    eq("eq_weapon_luka", lambda d, S: (ic_poly(d, S, [(0.12, 0.44), (0.54, 0.38), (0.6, 0.5), (0.2, 0.6)], (210, 220, 235, 255)), ic_poly(d, S, [(0.56, 0.34), (0.9, 0.4), (0.9, 0.5), (0.58, 0.46)], (150, 170, 200, 255)), ic_poly(d, S, [(0.14, 0.48), (0.24, 0.46), (0.22, 0.76), (0.14, 0.74)], (140, 90, 40, 255)), ic_poly(d, S, [(0.4, 0.5), (0.9, 0.6), (0.88, 0.68), (0.4, 0.62)], (240, 240, 250, 255)), ic_poly(d, S, [(0.44, 0.62), (0.46, 0.86), (0.54, 0.86), (0.56, 0.66)], (140, 90, 40, 255))))
    eq("eq_weapon_arin", lambda d, S: (ic_ell(d, S, 0.5, 0.54, 0.28, 0.28, (60, 230, 240, 255)), ic_ell(d, S, 0.42, 0.46, 0.1, 0.1, (255, 255, 255, 235), None), ic_line(d, S, [(0.2, 0.78), (0.34, 0.66)], (255, 210, 80, 255), 0.08), ic_ell(d, S, 0.7, 0.26, 0.07, 0.07, (200, 160, 255, 255))))
    eq("eq_weapon_teo", lambda d, S: (ic_line(d, S, [(0.22, 0.84), (0.64, 0.36)], (140, 90, 40, 255), 0.09), ic_ell(d, S, 0.68, 0.32, 0.2, 0.2, (255, 205, 60, 255)), ic_poly(d, S, [(0.68, 0.1), (0.72, 0.26), (0.56, 0.22)], (255, 240, 180, 255)), ic_poly(d, S, [(0.88, 0.34), (0.74, 0.4), (0.8, 0.54)], (255, 240, 180, 255))))
    eq("eq_helmet", lambda d, S: (ic_poly(d, S, [(0.22, 0.62), (0.24, 0.34), (0.5, 0.2), (0.76, 0.34), (0.78, 0.62), (0.62, 0.62), (0.62, 0.72), (0.38, 0.72), (0.38, 0.62)], (190, 200, 220, 255)), ic_poly(d, S, [(0.44, 0.2), (0.5, 0.08), (0.56, 0.2)], (255, 205, 60, 255)), ic_line(d, S, [(0.32, 0.48), (0.68, 0.48)], (22, 16, 34, 255), 0.06)))
    eq("eq_armor", lambda d, S: (ic_poly(d, S, [(0.22, 0.28), (0.38, 0.22), (0.5, 0.32), (0.62, 0.22), (0.78, 0.28), (0.86, 0.48), (0.74, 0.52), (0.7, 0.82), (0.3, 0.82), (0.26, 0.52), (0.14, 0.48)], (200, 210, 228, 255)), ic_line(d, S, [(0.36, 0.52), (0.64, 0.52)], (255, 205, 60, 255), 0.05), ic_line(d, S, [(0.5, 0.36), (0.5, 0.78)], (150, 160, 184, 255), 0.05)))
    eq("eq_gloves", lambda d, S: (ic_poly(d, S, [(0.3, 0.78), (0.3, 0.42), (0.38, 0.3), (0.44, 0.42), (0.5, 0.26), (0.56, 0.42), (0.64, 0.32), (0.66, 0.44), (0.72, 0.78)], (170, 120, 70, 255)), ic_line(d, S, [(0.3, 0.68), (0.72, 0.68)], (255, 205, 60, 255), 0.07)))
    eq("eq_boots", lambda d, S: (ic_poly(d, S, [(0.3, 0.22), (0.56, 0.22), (0.58, 0.58), (0.82, 0.68), (0.82, 0.82), (0.3, 0.82)], (150, 100, 56, 255)), ic_line(d, S, [(0.3, 0.34), (0.57, 0.34)], (255, 205, 60, 255), 0.05)))
    eq("eq_accessory", lambda d, S: (ic_ell(d, S, 0.5, 0.56, 0.24, 0.24, (60, 200, 255, 255)), ic_ell(d, S, 0.5, 0.56, 0.13, 0.13, (210, 250, 255, 255)), ic_poly(d, S, [(0.44, 0.14), (0.56, 0.14), (0.62, 0.28), (0.5, 0.4), (0.38, 0.28)], (255, 205, 60, 255))))
    # ---- 강화석/아이템
    eq("icon_stone_red", lambda d, S: (ic_poly(d, S, [(0.5, 0.12), (0.82, 0.36), (0.74, 0.8), (0.5, 0.9), (0.26, 0.8), (0.18, 0.36)], (255, 70, 100, 255)), ic_poly(d, S, [(0.5, 0.2), (0.66, 0.38), (0.5, 0.6), (0.34, 0.38)], (255, 180, 190, 255), None)))
    eq("icon_stone_blue", lambda d, S: (ic_poly(d, S, [(0.5, 0.12), (0.82, 0.36), (0.74, 0.8), (0.5, 0.9), (0.26, 0.8), (0.18, 0.36)], (70, 140, 255, 255)), ic_poly(d, S, [(0.5, 0.2), (0.66, 0.38), (0.5, 0.6), (0.34, 0.38)], (180, 220, 255, 255), None)))
    eq("icon_scroll", lambda d, S: (ic_poly(d, S, [(0.22, 0.24), (0.78, 0.24), (0.78, 0.76), (0.22, 0.76)], (245, 230, 190, 255)), ic_poly(d, S, [(0.16, 0.18), (0.84, 0.18), (0.84, 0.3), (0.16, 0.3)], (200, 160, 90, 255)), ic_poly(d, S, [(0.16, 0.7), (0.84, 0.7), (0.84, 0.82), (0.16, 0.82)], (200, 160, 90, 255)), ic_line(d, S, [(0.3, 0.42), (0.7, 0.42)], (120, 80, 40, 255), 0.04), ic_line(d, S, [(0.3, 0.54), (0.64, 0.54)], (120, 80, 40, 255), 0.04), ic_line(d, S, [(0.3, 0.64), (0.58, 0.64)], (120, 80, 40, 255), 0.04)))
    eq("icon_potion_hp", lambda d, S: (ic_poly(d, S, [(0.4, 0.16), (0.6, 0.16), (0.6, 0.34), (0.78, 0.6), (0.7, 0.84), (0.3, 0.84), (0.22, 0.6), (0.4, 0.34)], (240, 70, 90, 255)), ic_poly(d, S, [(0.4, 0.14), (0.6, 0.14), (0.6, 0.22), (0.4, 0.22)], (200, 170, 120, 255)), ic_poly(d, S, [(0.32, 0.66), (0.42, 0.48), (0.46, 0.66)], (255, 180, 190, 240), None)))
    eq("icon_potion_sp", lambda d, S: (ic_poly(d, S, [(0.4, 0.16), (0.6, 0.16), (0.6, 0.34), (0.78, 0.6), (0.7, 0.84), (0.3, 0.84), (0.22, 0.6), (0.4, 0.34)], (70, 130, 255, 255)), ic_poly(d, S, [(0.4, 0.14), (0.6, 0.14), (0.6, 0.22), (0.4, 0.22)], (200, 170, 120, 255)), ic_poly(d, S, [(0.32, 0.66), (0.42, 0.48), (0.46, 0.66)], (180, 220, 255, 240), None)))
    eq("icon_revive", lambda d, S: (ic_ell(d, S, 0.5, 0.5, 0.28, 0.28, (120, 240, 200, 255)), ic_line(d, S, [(0.5, 0.3), (0.5, 0.7)], (255, 255, 255, 255), 0.08), ic_line(d, S, [(0.3, 0.5), (0.7, 0.5)], (255, 255, 255, 255), 0.08)))
    eq("icon_box", lambda d, S: (ic_poly(d, S, [(0.2, 0.36), (0.5, 0.26), (0.8, 0.36), (0.8, 0.78), (0.5, 0.86), (0.2, 0.78)], (200, 150, 60, 255)), ic_poly(d, S, [(0.2, 0.36), (0.5, 0.46), (0.8, 0.36), (0.5, 0.26)], (240, 200, 100, 255)), ic_line(d, S, [(0.5, 0.46), (0.5, 0.86)], (120, 80, 30, 255), 0.05)))
    eq("icon_gold", lambda d, S: (ic_ell(d, S, 0.5, 0.54, 0.28, 0.28, (255, 210, 70, 255)), ic_ell(d, S, 0.5, 0.54, 0.18, 0.18, (255, 236, 150, 255)), ic_line(d, S, [(0.44, 0.44), (0.56, 0.64)], (180, 130, 20, 255), 0.06)))
    eq("icon_zen", lambda d, S: (ic_poly(d, S, [(0.5, 0.12), (0.74, 0.3), (0.82, 0.56), (0.64, 0.82), (0.5, 0.9), (0.36, 0.82), (0.18, 0.56), (0.26, 0.3)], (170, 90, 255, 255)), ic_poly(d, S, [(0.5, 0.24), (0.64, 0.36), (0.68, 0.54), (0.58, 0.72), (0.5, 0.78), (0.42, 0.72), (0.32, 0.54), (0.36, 0.36)], (230, 190, 255, 220), None)))
    eq("icon_rune", lambda d, S: (ic_poly(d, S, [(0.5, 0.16), (0.8, 0.5), (0.5, 0.84), (0.2, 0.5)], (90, 220, 230, 255)), ic_poly(d, S, [(0.5, 0.28), (0.66, 0.5), (0.5, 0.72), (0.34, 0.5)], (220, 255, 255, 255))))
    # ---- 스킬 아이콘 (아이디별 글리프)
    def sk(name, bg, fg, glyph):
        im, d, SS, S = icon_canvas()
        # 배경 색 오버레이
        d.rounded_rectangle([6, 6, S - 6, S - 6], radius=int(S * 0.15), fill=bg)
        glyph(d, S, fg)
        save_icon(im, name)
    RED = (255, 90, 70, 255); ORG = (255, 150, 50, 255); YEL = (255, 220, 90, 255); BLU = (90, 180, 255, 255); CYN = (80, 235, 245, 255); PUR = (180, 110, 255, 255); GRN = (110, 230, 140, 255); WHT = (255, 255, 255, 255)
    def g_slash(d, S, c): ic_line(d, S, [(0.2, 0.76), (0.7, 0.26)], c, 0.12); ic_line(d, S, [(0.3, 0.82), (0.8, 0.34)], WHT, 0.05)
    def g_charge(d, S, c): ic_poly(d, S, [(0.16, 0.6), (0.6, 0.36), (0.84, 0.5), (0.6, 0.66), (0.2, 0.74)], c); ic_line(d, S, [(0.14, 0.42), (0.4, 0.42)], WHT, 0.05); ic_line(d, S, [(0.14, 0.84), (0.44, 0.84)], WHT, 0.05)
    def g_crash(d, S, c): ic_poly(d, S, [(0.5, 0.14), (0.62, 0.42), (0.86, 0.5), (0.62, 0.6), (0.5, 0.86), (0.38, 0.6), (0.14, 0.5), (0.38, 0.42)], c)
    def g_spin(d, S, c): [ic_line(d, S, [(0.5 + 0.32 * math.cos(a), 0.5 + 0.32 * math.sin(a)), (0.5 + 0.32 * math.cos(a + 1.5), 0.5 + 0.32 * math.sin(a + 1.5))], c, 0.08) for a in (0, 2.1, 4.2)]
    def g_blood(d, S, c): ic_ell(d, S, 0.5, 0.56, 0.28, 0.26, c); ic_poly(d, S, [(0.5, 0.12), (0.68, 0.44), (0.32, 0.44)], c); ic_ell(d, S, 0.5, 0.6, 0.12, 0.1, (255, 220, 220, 255), None)
    def g_bullet(d, S, c): [ic_poly(d, S, [(0.18 + i * 0.14, 0.6), (0.3 + i * 0.14, 0.3), (0.4 + i * 0.14, 0.6), (0.3 + i * 0.14, 0.7)], c) for i in range(3)]
    def g_knuckle(d, S, c): ic_ell(d, S, 0.42, 0.52, 0.2, 0.2, c); ic_line(d, S, [(0.5, 0.5), (0.84, 0.24)], WHT, 0.07); ic_line(d, S, [(0.5, 0.58), (0.84, 0.76)], WHT, 0.05)
    def g_grenade(d, S, c): ic_ell(d, S, 0.5, 0.58, 0.24, 0.24, c); ic_poly(d, S, [(0.42, 0.34), (0.58, 0.34), (0.56, 0.22), (0.44, 0.22)], WHT); ic_line(d, S, [(0.56, 0.24), (0.72, 0.14)], YEL, 0.05); ic_ell(d, S, 0.76, 0.12, 0.06, 0.06, YEL, None)
    def g_flash(d, S, c): ic_poly(d, S, [(0.14, 0.5), (0.46, 0.34), (0.44, 0.46), (0.86, 0.3), (0.66, 0.54), (0.86, 0.74), (0.44, 0.56), (0.46, 0.68)], c)
    def g_laser(d, S, c): ic_line(d, S, [(0.12, 0.56), (0.88, 0.44)], c, 0.14); ic_line(d, S, [(0.12, 0.56), (0.88, 0.44)], WHT, 0.05); ic_ell(d, S, 0.86, 0.44, 0.06, 0.06, WHT, None)
    def g_psyball(d, S, c): ic_ell(d, S, 0.5, 0.5, 0.26, 0.26, c); ic_ell(d, S, 0.42, 0.42, 0.1, 0.1, WHT, None); ic_ell(d, S, 0.74, 0.26, 0.08, 0.08, c); ic_ell(d, S, 0.24, 0.72, 0.07, 0.07, c)
    def g_teleport(d, S, c): ic_ell(d, S, 0.5, 0.5, 0.28, 0.28, (0, 0, 0, 0), c); ic_poly(d, S, [(0.42, 0.36), (0.64, 0.5), (0.42, 0.64)], c); ic_line(d, S, [(0.24, 0.26), (0.2, 0.2)], c, 0.05); ic_line(d, S, [(0.76, 0.8), (0.82, 0.86)], c, 0.05)
    def g_tornado(d, S, c): [ic_line(d, S, [(0.24 + i * 0.04, 0.26 + i * 0.14), (0.76 - i * 0.04, 0.3 + i * 0.14)], c, 0.07) for i in range(4)]
    def g_chain(d, S, c): ic_line(d, S, [(0.24, 0.22), (0.46, 0.42), (0.36, 0.56), (0.62, 0.58), (0.76, 0.8)], c, 0.06); ic_ell(d, S, 0.24, 0.22, 0.07, 0.07, WHT, None); ic_ell(d, S, 0.76, 0.8, 0.07, 0.07, WHT, None)
    def g_mental(d, S, c): ic_ell(d, S, 0.5, 0.5, 0.3, 0.3, (0, 0, 0, 0), c, 0.07); ic_ell(d, S, 0.5, 0.5, 0.16, 0.16, (0, 0, 0, 0), c, 0.06); ic_ell(d, S, 0.5, 0.5, 0.05, 0.05, c, None)
    def g_cross(d, S, c): ic_line(d, S, [(0.5, 0.16), (0.5, 0.84)], c, 0.16); ic_line(d, S, [(0.24, 0.4), (0.76, 0.4)], c, 0.16); ic_line(d, S, [(0.5, 0.2), (0.5, 0.8)], WHT, 0.05)
    def g_cure(d, S, c): ic_line(d, S, [(0.5, 0.22), (0.5, 0.78)], c, 0.16); ic_line(d, S, [(0.22, 0.5), (0.78, 0.5)], c, 0.16); ic_ell(d, S, 0.5, 0.5, 0.34, 0.34, (0, 0, 0, 0), WHT, 0.04)
    def g_hammer(d, S, c): ic_line(d, S, [(0.3, 0.84), (0.62, 0.4)], WHT, 0.09); ic_poly(d, S, [(0.5, 0.16), (0.84, 0.32), (0.7, 0.56), (0.36, 0.4)], c)
    def g_angel(d, S, c): ic_ell(d, S, 0.5, 0.48, 0.14, 0.14, c); ic_poly(d, S, [(0.2, 0.3), (0.38, 0.44), (0.24, 0.6), (0.12, 0.44)], WHT); ic_poly(d, S, [(0.8, 0.3), (0.62, 0.44), (0.76, 0.6), (0.88, 0.44)], WHT); ic_ell(d, S, 0.5, 0.74, 0.2, 0.12, c, None)
    def g_buff(d, S, c): ic_poly(d, S, [(0.5, 0.14), (0.56, 0.42), (0.84, 0.5), (0.56, 0.56), (0.5, 0.86), (0.44, 0.56), (0.16, 0.5), (0.44, 0.42)], c)
    def g_shield(d, S, c): ic_poly(d, S, [(0.5, 0.14), (0.8, 0.26), (0.74, 0.66), (0.5, 0.86), (0.26, 0.66), (0.2, 0.26)], c); ic_line(d, S, [(0.5, 0.24), (0.5, 0.74)], WHT, 0.05)
    def g_eye(d, S, c): ic_ell(d, S, 0.5, 0.5, 0.32, 0.2, WHT); ic_ell(d, S, 0.5, 0.5, 0.13, 0.13, c); ic_ell(d, S, 0.5, 0.5, 0.05, 0.05, (15, 10, 20, 255), None)
    def g_bolt(d, S, c): ic_poly(d, S, [(0.56, 0.12), (0.3, 0.52), (0.48, 0.52), (0.4, 0.88), (0.72, 0.44), (0.54, 0.44)], c)
    def g_gold(d, S, c): ic_ell(d, S, 0.5, 0.52, 0.26, 0.26, YEL); ic_line(d, S, [(0.42, 0.42), (0.58, 0.62)], (160, 110, 20, 255), 0.07)
    def g_potion(d, S, c): ic_poly(d, S, [(0.4, 0.2), (0.6, 0.2), (0.6, 0.36), (0.78, 0.62), (0.7, 0.84), (0.3, 0.84), (0.22, 0.62), (0.4, 0.36)], c); ic_line(d, S, [(0.36, 0.66), (0.64, 0.66)], WHT, 0.05)
    def g_dash(d, S, c): ic_poly(d, S, [(0.2, 0.36), (0.72, 0.3), (0.86, 0.5), (0.72, 0.7), (0.2, 0.64)], c); ic_line(d, S, [(0.14, 0.42), (0.36, 0.42)], WHT, 0.04); ic_line(d, S, [(0.14, 0.58), (0.36, 0.58)], WHT, 0.04)
    def g_fairy_fire(d, S, c): ic_poly(d, S, [(0.5, 0.14), (0.68, 0.46), (0.78, 0.66), (0.6, 0.84), (0.4, 0.84), (0.22, 0.66), (0.34, 0.44)], c); ic_poly(d, S, [(0.5, 0.44), (0.6, 0.66), (0.5, 0.78), (0.4, 0.66)], YEL, None)
    def g_fairy_water(d, S, c): ic_poly(d, S, [(0.5, 0.12), (0.74, 0.56), (0.7, 0.76), (0.5, 0.86), (0.3, 0.76), (0.26, 0.56)], c); ic_ell(d, S, 0.42, 0.62, 0.08, 0.1, WHT, None)
    def g_fairy_thunder(d, S, c): g_bolt(d, S, YEL)
    def g_fairy_holy(d, S, c): ic_line(d, S, [(0.5, 0.14), (0.5, 0.86)], YEL, 0.12); ic_line(d, S, [(0.2, 0.5), (0.8, 0.5)], YEL, 0.12); ic_ell(d, S, 0.5, 0.5, 0.12, 0.12, WHT, None)
    SK = {
        "skill_slash": ((110, 30, 40, 255), RED, g_slash), "skill_charge": ((110, 40, 20, 255), ORG, g_charge), "skill_crash": ((130, 60, 20, 255), YEL, g_crash),
        "skill_spin": ((90, 30, 50, 255), RED, g_spin), "skill_blood": ((110, 20, 40, 255), (255, 70, 100, 255), g_blood),
        "skill_double": ((120, 70, 20, 255), ORG, g_bullet), "skill_knuckle": ((100, 60, 30, 255), YEL, g_knuckle), "skill_grenade": ((80, 80, 40, 255), GRN, g_grenade),
        "skill_flash": ((80, 50, 20, 255), YEL, g_flash), "skill_laser": ((40, 70, 130, 255), CYN, g_laser),
        "skill_psyball": ((30, 70, 120, 255), CYN, g_psyball), "skill_teleport": ((50, 40, 120, 255), PUR, g_teleport), "skill_tornado": ((30, 90, 100, 255), CYN, g_tornado),
        "skill_chain": ((50, 50, 120, 255), (160, 200, 255, 255), g_chain), "skill_mental": ((70, 30, 120, 255), PUR, g_mental),
        "skill_shield_rush": ((100, 80, 30, 255), YEL, g_shield), "skill_cure": ((30, 100, 60, 255), GRN, g_cure), "skill_cross": ((120, 100, 30, 255), (255, 235, 150, 255), g_cross),
        "skill_judgment": ((130, 90, 20, 255), YEL, g_hammer), "skill_archangel": ((120, 110, 40, 255), (255, 245, 200, 255), g_angel),
        "passive_att": ((110, 40, 30, 255), RED, g_buff), "passive_def": ((40, 70, 110, 255), BLU, g_shield), "passive_hp": ((110, 30, 50, 255), (255, 90, 120, 255), g_cure),
        "passive_stat": ((80, 50, 120, 255), PUR, g_buff), "passive_potion": ((30, 100, 70, 255), GRN, g_potion), "passive_gold": ((100, 80, 20, 255), YEL, g_gold),
        "fairy_fire": ((120, 50, 20, 255), ORG, g_fairy_fire), "fairy_water": ((30, 70, 120, 255), BLU, g_fairy_water), "fairy_thunder": ((110, 90, 20, 255), YEL, g_fairy_thunder), "fairy_holy": ((120, 100, 40, 255), YEL, g_fairy_holy),
        "icon_dash": ((50, 80, 110, 255), CYN, g_dash), "icon_eye": ((50, 50, 80, 255), CYN, g_eye),
    }
    for name, (bg, fg, g) in SK.items():
        sk(name, bg, fg, g)

# ---------- AI 아트 후처리 ----------
def process_ai():
    # 타이틀 배경
    t = Image.open(f"{AI}/title_bg.png").convert("RGB")
    t = t.resize((1280, 720), Image.LANCZOS)
    t.save(f"{IMG}/title_bg.jpg", quality=88)
    # 앱 아이콘
    ic = Image.open(f"{AI}/app_icon.png").convert("RGBA").resize((512, 512), Image.LANCZOS)
    ic.save(f"{ROOT}/icon.png")
    ic.resize((192, 192), Image.LANCZOS).save(f"{ROOT}/icon_192.png")
    # 직업 일러스트: 밝은 회색 배경 제거 → 투명 PNG + 초상화 크롭
    boxes = {"red": (0.42, 0.31), "luka": (0.42, 0.30), "arin": (0.47, 0.33), "teo": (0.54, 0.28)}
    for cid, (fx, fy) in boxes.items():
        im = Image.open(f"{AI}/char_{cid}.png").convert("RGBA")
        arr = np.array(im).astype(np.int16)
        r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
        # 배경(밝은 무채색 회색) 판정
        mx = np.maximum(np.maximum(r, g), b); mn = np.minimum(np.minimum(r, g), b)
        bgmask = (mx > 195) & ((mx - mn) < 26)
        # 플러드필 느낌으로 가장자리부터 지우기: 단순히 bgmask를 alpha 0으로
        arr[:, :, 3] = np.where(bgmask, 0, 255)
        out = Image.fromarray(arr.astype(np.uint8), "RGBA")
        bbox = out.getbbox()
        out = out.crop(bbox)
        # 카드용: 높이 620에 맞춰 리사이즈 (폭 최대 560)
        w, h = out.size
        sc = min(560.0 / w, 640.0 / h)
        out2 = out.resize((int(w * sc), int(h * sc)), Image.LANCZOS)
        out2.save(f"{IMG}/class_{cid}.png")
        # 초상화 160x160 (얼굴 중심)
        W0, H0 = im.size
        cx, cy = fx * W0, fy * H0
        side = 0.36 * W0
        crop = im.crop((int(cx - side / 2), int(cy - side / 2), int(cx + side / 2), int(cy + side / 2))).resize((160, 160), Image.LANCZOS)
        crop.save(f"{IMG}/portrait_{cid}.png")
    print("AI processed")

if __name__ == "__main__":
    for th, pal in THEMES.items():
        gen_tileset(th, pal)
        gen_props(th, pal)
    print("tilesets", len(THEMES))
    make_icons()
    process_ai()
    print("TILES_DONE")
