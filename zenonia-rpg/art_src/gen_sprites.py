#!/usr/bin/env python3
"""크로노 블레이드: 시공의 각성 — 2D SD 카툰/도트 스프라이트 시트 생성기 (PIL).
출력(assets/img):
  player_<class>.png   6col x 5row, 128px frame  (IDLE 4, WALK 6, ATTACK 6, DASH 4, SKILL 4)
  mon_<id>.png         6col x 4row, 96px frame   (IDLE 4, WALK 4, ATTACK 4, HURT 2)
  boss_<id>.png        6col x 4row, 320px frame  (IDLE 4, MOVE 4, CAST 4, HURT 2)
  fairy_<elem>.png     4col x 2row, 64px frame   (HOVER 4, CAST 4)
  eq_*.png, icon_*.png 64px 아이콘
"""
import os, math, random
from PIL import Image, ImageDraw, ImageFilter

IMG = "/workspace/work/zenonia-rpg/assets/img"
os.makedirs(IMG, exist_ok=True)
SS = 3  # supersample

# ---------------------------------------------------------------- utils
def hexc(s, a=255):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)

def shade(c, f):
    return (max(0, min(255, int(c[0] * f))), max(0, min(255, int(c[1] * f))), max(0, min(255, int(c[2] * f))), c[3])

def rotp(p, ang, cx, cy):
    r = math.radians(ang)
    dx, dy = p[0] - cx, p[1] - cy
    return (cx + dx * math.cos(r) - dy * math.sin(r), cy + dx * math.sin(r) + dy * math.cos(r))

def ell(d, cx, cy, rx, ry, fill=None, outline=None, width=0):
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=fill, outline=outline, width=int(width))

def poly(d, pts, fill=None, outline=None, width=0):
    d.polygon(pts, fill=fill)
    if outline and width:
        d.line(pts + [pts[0]], fill=outline, width=int(width), joint="curve")

def line(d, pts, fill, width):
    d.line(pts, fill=fill, width=int(width), joint="curve")
    r = width / 2.0
    for p in pts:
        d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=fill)

def rrect(d, x0, y0, x1, y1, r, fill=None, outline=None, width=0):
    d.rounded_rectangle([x0, y0, x1, y1], radius=r, fill=fill, outline=outline, width=int(width))

def star(d, cx, cy, r1, r2, n, fill, outline=None, width=0, rot=0):
    pts = []
    for i in range(n * 2):
        r = r1 if i % 2 == 0 else r2
        a = math.pi * i / n + rot
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    poly(d, pts, fill, outline, width)

OUT = (22, 16, 34, 255)     # 공통 짙은 외곽선
OUT_SOFT = (40, 28, 56, 255)

# ---------------------------------------------------------------- chibi player
def draw_chibi(d, k, spec, pose):
    """96-unit coordinate space → pixel scale k. Ground at y=88."""
    bob = pose.get("bob", 0.0)
    lean = pose.get("lean", 0.0)
    leg = pose.get("leg", 0.0)
    arm = pose.get("arm", 0.0)
    wang = pose.get("weapon", -35.0)
    cast = pose.get("cast", False)
    sx = pose.get("sx", 1.0)
    ow = 2.6 * k
    def X(v): return (lean + v) * k
    def Y(v): return (v + bob) * k

    skin = hexc(spec["skin"]); hair = hexc(spec["hair"]); c1 = hexc(spec["c1"]); c2 = hexc(spec["c2"])
    c3 = hexc(spec["c3"]); metal = hexc(spec.get("metal", "#dfe9f5"))
    hip_y = 68.0; torso_top = 44.0; head_y = 28.5; head_rx = 15.5; head_ry = 14.5
    ground = 86.0

    # shadow
    ell(d, (48 + lean * 0.4) * k, 87.0 * k, 17.0 * k * sx, 4.2 * k, (0, 0, 0, 70))
    # ---- back leg / front leg
    for which in (-1, 1):
        ph = leg * which
        lx = 48.0 + which * 5.5 - lean * 0.3
        foot_x = lx + ph * 5.0
        lift = max(0.0, ph) * 3.2
        col = shade(c2, 0.72 if which < 0 else 1.0)
        # pants
        poly(d, [(X(lx - 4.6), Y(hip_y - 2)), (X(lx + 4.6), Y(hip_y - 2)), (X(foot_x + 4.2), Y(ground - lift - 5)), (X(foot_x - 4.2), Y(ground - lift - 5))],
             col, OUT, ow)
        # boot
        rrect(d, X(foot_x - 5.4), Y(ground - lift - 7.5), X(foot_x + 5.8), Y(ground - lift + 1.5), 3.0 * k,
              shade(c3, 0.9), OUT, ow)
        line(d, [(X(foot_x - 4.6), Y(ground - lift - 5.6)), (X(foot_x + 5.0), Y(ground - lift - 5.6))], shade(c3, 0.55), 1.1 * k)

    # ---- back arm (non-weapon)
    if spec["cls"] in ("red", "teo"):
        bx = 48.0 - 12.5 + lean; by = torso_top + 7.0 + bob
        poly(d, [(X(bx - 3.5), Y(torso_top + 3 + bob)), (X(bx + 3.5), Y(torso_top + 3 + bob)), (X(bx - 1 - arm * 0.3), Y(by + 12)), (X(bx - 8), Y(by + 11))], shade(c1, 0.8), OUT, ow)
        ell(d, X(bx - 4.5), Y(by + 13.5), 3.4 * k, 3.4 * k, skin, OUT, ow)

    # ---- class extras behind torso (망토·코트)
    if spec["cls"] == "teo":
        poly(d, [(X(48 - 10), Y(torso_top + 3 + bob)), (X(48 + 10), Y(torso_top + 3 + bob)), (X(48 + 16 + math.sin(leg * 2) * 1.5), Y(ground - 12)), (X(48 + 2), Y(ground - 6)), (X(48 - 15 + math.sin(leg * 2) * 1.5), Y(ground - 11))], hexc("#2f62c8"), OUT, ow)
        poly(d, [(X(48 - 7), Y(torso_top + 6 + bob)), (X(48), Y(torso_top + 6 + bob)), (X(48 - 2), Y(ground - 10))], hexc("#4a82e8"), None)
    if spec["cls"] == "luka":
        poly(d, [(X(48 - 11), Y(hip_y - 5 + bob)), (X(48 + 11), Y(hip_y - 5 + bob)), (X(48 + 14 + math.sin(leg * 2) * 1.2), Y(ground - 12)), (X(48 - 13 - math.sin(leg * 2) * 1.2), Y(ground - 12))], shade(c1, 0.78), OUT, ow)
        line(d, [(X(48 - 1.5), Y(hip_y - 4 + bob)), (X(48 - 2), Y(ground - 12.5))], shade(c1, 0.5), 1.3 * k)
        rrect(d, X(48 + 9), Y(torso_top + 2 + bob), X(48 + 16), Y(torso_top + 14 + bob), 2.6 * k, hexc("#9a8a6a"), OUT, ow * 0.8)
        rrect(d, X(48 + 10.4), Y(torso_top + 4 + bob), X(48 + 14.6), Y(torso_top + 8 + bob), 1.2 * k, hexc("#d8c8a8"), None)
    # ---- torso
    tw = 10.5; th0 = torso_top + 4.0; th1 = hip_y + 1.0
    poly(d, [(X(48 - tw), Y(th0)), (X(48 + tw), Y(th0)), (X(48 + tw - 1.5), Y(th1)), (X(48 - tw + 1.5), Y(th1))], c1, OUT, ow)
    # chest plate highlight
    poly(d, [(X(48 - tw + 2), Y(th0 + 2)), (X(48 + tw - 2), Y(th0 + 2)), (X(48 + tw - 3), Y(th0 + 9)), (X(48 - tw + 3), Y(th0 + 9))], shade(c1, 1.22), None)
    # belt
    rrect(d, X(48 - tw + 1), Y(th1 - 4.5), X(48 + tw - 1), Y(th1 - 0.5), 1.6 * k, shade(c3, 1.05), OUT, ow * 0.7)
    rrect(d, X(48 - 3), Y(th1 - 5.0), X(48 + 3), Y(th1), 1.4 * k, metal, OUT, ow * 0.7)
    # shoulder pads
    ell(d, X(48 - tw - 0.5), Y(th0 + 1.5), 4.8 * k, 4.2 * k, shade(c2, 1.05), OUT, ow)
    ell(d, X(48 + tw + 0.5), Y(th0 + 1.5), 4.8 * k, 4.2 * k, shade(c2, 1.05), OUT, ow)

    # ---- class extras behind head
    if spec["cls"] == "red":
        # scarf tail
        for i in range(3):
            w = 4.2 - i * 0.7
            ell(d, X(48 - 13 - i * 4.2 - lean * 0.6), Y(torso_top + 2 + i * 1.6 + math.sin(leg * 2 + i) * 0.8 + bob), w * k, w * 0.75 * k, hexc("#ff3b4e"), OUT, ow * 0.8)
    if spec["cls"] == "arin":
        # long hair back
        poly(d, [(X(48 - 13), Y(head_y + 2)), (X(48 + 13), Y(head_y + 2)), (X(48 + 12), Y(hip_y - 4)), (X(48 - 12), Y(hip_y - 4))], shade(hexc("#241d63"), 0.9), OUT, ow)
        # 가벼운 무도복 자락
        poly(d, [(X(48 - tw + 1), Y(th1 - 3)), (X(48 + tw - 1), Y(th1 - 3)), (X(48 + 14), Y(ground - 14)), (X(48 - 14), Y(ground - 14))], hexc("#e8e4f8"), OUT, ow)
        poly(d, [(X(48 - 2.4), Y(th1 - 2)), (X(48 + 2.4), Y(th1 - 2)), (X(48 + 4), Y(ground - 14.4)), (X(48 - 4), Y(ground - 14.4))], c2, None)
    if spec["cls"] == "luka":
        # scarf/collar
        rrect(d, X(48 - 9), Y(torso_top + 1.5), X(48 + 9), Y(torso_top + 6.5), 2.4 * k, c3, OUT, ow * 0.8)

    # ---- head
    hx = 48.0 + lean * 1.15
    ell(d, X(hx), Y(head_y + 0.4), head_rx * k, head_ry * k, skin, OUT, ow)
    # ear
    ell(d, X(hx + head_rx - 0.4), Y(head_y + 1.2), 2.5 * k, 3.0 * k, shade(skin, 0.94), OUT, ow * 0.8)
    # hair base (cap + spikes)
    if spec["cls"] == "red":
        pts = [(hx - 15, head_y + 2), (hx - 16, head_y - 6), (hx - 11, head_y - 14), (hx - 5, head_y - 9), (hx - 1, head_y - 17), (hx + 5, head_y - 10),
               (hx + 11, head_y - 15), (hx + 16, head_y - 5), (hx + 14, head_y + 3), (hx + 8, head_y - 1), (hx - 2, head_y - 3), (hx - 10, head_y - 1)]
        poly(d, [(X(x), Y(y)) for x, y in pts], hair, OUT, ow)
        poly(d, [(X(hx - 8), Y(head_y - 7)), (X(hx - 2), Y(head_y - 13)), (X(hx + 3), Y(head_y - 7))], shade(hair, 1.25), None)
    elif spec["cls"] == "luka":
        pts = [(hx - 15, head_y + 1), (hx - 16, head_y - 8), (hx - 9, head_y - 14), (hx - 2, head_y - 12), (hx + 5, head_y - 15), (hx + 13, head_y - 10), (hx + 16, head_y - 3), (hx + 12, head_y), (hx + 6, head_y - 4), (hx - 4, head_y - 3), (hx - 10, head_y)]
        poly(d, [(X(x), Y(y)) for x, y in pts], hair, OUT, ow)
        poly(d, [(X(hx - 6), Y(head_y - 8)), (X(hx), Y(head_y - 12)), (X(hx + 6), Y(head_y - 8))], shade(hair, 1.28), None)
        # goggles on forehead
        rrect(d, X(hx - 13), Y(head_y - 10.5), X(hx + 13), Y(head_y - 4.2), 2.6 * k, hexc("#2c3550"), OUT, ow * 0.8)
        ell(d, X(hx - 5.5), Y(head_y - 7.2), 4.4 * k, 3.6 * k, hexc("#ffd93b"), OUT, ow * 0.75)
        ell(d, X(hx + 5.5), Y(head_y - 7.2), 4.4 * k, 3.6 * k, hexc("#ffd93b"), OUT, ow * 0.75)
        ell(d, X(hx - 6.8), Y(head_y - 8.4), 1.3 * k, 1.1 * k, (255, 255, 255, 230))
        ell(d, X(hx + 4.2), Y(head_y - 8.4), 1.3 * k, 1.1 * k, (255, 255, 255, 230))
    elif spec["cls"] == "arin":
        pts = [(hx - 16, head_y + 4), (hx - 16, head_y - 7), (hx - 10, head_y - 14), (hx - 2, head_y - 12), (hx + 4, head_y - 15), (hx + 12, head_y - 10), (hx + 16, head_y - 2), (hx + 15, head_y + 6), (hx + 10, head_y - 1), (hx - 1, head_y - 3), (hx - 10, head_y - 1)]
        poly(d, [(X(x), Y(y)) for x, y in pts], hair, OUT, ow)
        poly(d, [(X(hx - 5), Y(head_y - 8)), (X(hx + 1), Y(head_y - 12)), (X(hx + 7), Y(head_y - 8))], shade(hair, 1.35), None)
        rrect(d, X(hx - 13), Y(head_y - 6.5), X(hx + 14), Y(head_y - 3.2), 1.2 * k, hexc("#f0f0ff"), OUT, ow * 0.65)
        star(d, X(hx + 11), Y(head_y - 9), 3.2 * k, 1.4 * k, 5, hexc("#37f3ee"), OUT, ow * 0.6)
    else:  # teo
        pts = [(hx - 15, head_y + 1), (hx - 16, head_y - 7), (hx - 10, head_y - 13), (hx - 3, head_y - 11), (hx + 2, head_y - 16), (hx + 9, head_y - 12), (hx + 15, head_y - 6), (hx + 14, head_y + 1), (hx + 8, head_y - 3), (hx - 2, head_y - 4), (hx - 9, head_y - 1)]
        poly(d, [(X(x), Y(y)) for x, y in pts], hair, OUT, ow)
        poly(d, [(X(hx - 7), Y(head_y - 7)), (X(hx), Y(head_y - 12)), (X(hx + 7), Y(head_y - 7))], shade(hair, 1.25), None)
        # golden circlet
        rrect(d, X(hx - 12), Y(head_y - 5.5), X(hx + 13), Y(head_y - 2.3), 1.2 * k, hexc("#ffcf3a"), OUT, ow * 0.7)
        ell(d, X(hx + 1), Y(head_y - 3.9), 1.9 * k, 1.9 * k, hexc("#4de3ff"), OUT, ow * 0.5)

    # face
    ey = head_y + 3.0
    for ex in (-5.6, 5.6):
        ell(d, X(hx + ex), Y(ey), 3.3 * k, 4.1 * k, (255, 255, 255, 255), OUT, ow * 0.65)
        ell(d, X(hx + ex + 0.7), Y(ey + 0.4), 2.0 * k, 2.7 * k, hexc(spec.get("eye", "#3b6fe0") if ex > 0 else spec.get("eye", "#3b6fe0")), None)
        ell(d, X(hx + ex + 1.3), Y(ey - 0.8), 0.85 * k, 0.95 * k, (255, 255, 255, 255))
    # brows
    line(d, [(X(hx - 8.4), Y(ey - 5.8)), (X(hx - 3.2), Y(ey - 6.6))], OUT, 1.1 * k)
    line(d, [(X(hx + 3.2), Y(ey - 6.6)), (X(hx + 8.4), Y(ey - 5.8))], OUT, 1.1 * k)
    # mouth
    if pose.get("cast", False):
        ell(d, X(hx), Y(head_y + 9.6), 2.0 * k, 2.4 * k, hexc("#7a2233"), OUT, ow * 0.5)
    else:
        d.arc([X(hx - 3.4), Y(head_y + 6.4), X(hx + 3.4), Y(head_y + 11.2)], 20, 160, fill=OUT, width=int(1.3 * k))

    # ---- weapon / front arm
    if spec["cls"] == "red":
        # greatsword
        px, py = X(48 + 9.5), Y(torso_top + 9.0)
        def W(x, y): return rotp((px + x * k, py + y * k), wang, px, py)
        # both hands
        line(d, [(X(48 + 8), Y(torso_top + 4)), W(0, 2)], hexc(spec["c1"]), 5.2 * k)
        poly(d, [W(0, -3.4), W(34, -5.6), W(42, 0.0), W(34, 5.6), W(0, 3.4)], metal, OUT, ow)
        poly(d, [W(2, -1.0), W(31, -2.6), W(37, 0.0), W(31, 2.2), W(2, 0.8)], hexc("#e83a3a"), None)
        poly(d, [W(-7, -5.5), W(0, -5.5), W(0, 5.5), W(-7, 5.5)], hexc("#ffcf3a"), OUT, ow * 0.8)   # guard
        line(d, [W(-14, 0), W(-7, 0)], hexc("#6b3a1e"), 3.2 * k)
        ell(d, *W(-16, 0), 2.6 * k, 2.6 * k, hexc("#ffcf3a"), OUT, ow * 0.7)
        ell(d, X(48 + 4), Y(torso_top + 9.5), 3.6 * k, 3.6 * k, skin, OUT, ow)
    elif spec["cls"] == "luka":
        # twin pistols
        for side, ang in ((1, wang), (-1, -wang * 0.35 - 15)):
            hx2 = 48 + side * (13.5 if side > 0 else 11.5)
            hy2 = torso_top + 8.5 + (0.0 if side > 0 else 1.5)
            px, py = X(hx2), Y(hy2)
            a = ang if side > 0 else 180 - ang
            def W(x, y, px=px, py=py, a=a): return rotp((px + x * k, py + y * k), a, px, py)
            line(d, [(X(48 + side * 4), Y(torso_top + 4.5)), (px, py)], shade(c1, 0.95 if side < 0 else 1.0), 4.8 * k)
            poly(d, [W(-4, -3.2), W(10, -3.0), W(16, -1.6), W(16, 1.6), W(10, 3.0), W(-4, 3.2)], hexc("#cfd8e6"), OUT, ow)
            poly(d, [W(2, -1.6), W(13, -1.2), W(13, 1.0), W(2, 1.4)], hexc("#39445e"), None)
            poly(d, [W(-2, 2.2), W(2.5, 2.2), W(1.5, 8.0), W(-3.5, 7.2)], hexc("#8a5a2b"), OUT, ow * 0.75)
            ell(d, *W(0, 0), 3.1 * k, 3.1 * k, skin, OUT, ow)
            if pose.get("muzzle", False) and side > 0:
                star(d, *W(22, 0), 8.5 * k, 3.4 * k, 8, hexc("#fff27a"), hexc("#ff9a2e"), ow * 0.6, rot=0.3)
                ell(d, *W(20, 0), 3.4 * k, 3.4 * k, (255, 255, 255, 255))
        if pose.get("muzzle", False):
            star(d, *rotp((X(48 - 11.5) - 22 * k, Y(torso_top + 10.0)), 180 - wang * 0.35 - 15 - 180, X(48 - 11.5), Y(torso_top + 10.0)), 6.5 * k, 2.6 * k, 8, hexc("#fff27a"), hexc("#ff9a2e"), ow * 0.5, rot=0.2)
    elif spec["cls"] == "arin":
        # psychic orbs + sleeve hand
        ox, oy = X(48 + 15), Y(torso_top + 6.0 + math.sin(bob * 1.2) * 1.2)
        if cast:
            ox, oy = X(48 + 13), Y(torso_top - 0.5 + bob)
        line(d, [(X(48 + 7), Y(torso_top + 5)), (ox - 2 * k, oy + 2 * k)], shade(c1, 1.05), 5.2 * k)
        ell(d, ox, oy, 3.4 * k, 3.4 * k, skin, OUT, ow)
        r = (7.6 if cast else 5.8) * k
        ell(d, ox + 5 * k, oy - 2 * k, r * 1.12, r * 1.12, (60, 230, 240, 110))
        ell(d, ox + 5 * k, oy - 2 * k, r, r, hexc("#37f3ee"), hexc("#155e9e"), ow * 0.8)
        ell(d, ox + 5 * k - r * 0.3, oy - 2 * k - r * 0.32, r * 0.34, r * 0.34, (255, 255, 255, 235))
        if cast:
            ell(d, ox - 13 * k, oy - 8 * k, 4.2 * k, 4.2 * k, (120, 120, 255, 190), hexc("#2b2f8a"), ow * 0.6)
    else:  # teo: mace + shield
        # shield on back arm (left) — 큰 방패
        shx, shy = X(48 - 15.5), Y(torso_top + 9.5 + bob)
        ell(d, shx, shy, 10.4 * k, 12.6 * k, hexc("#f7e9b8"), OUT, ow)
        ell(d, shx, shy, 7.6 * k, 9.6 * k, hexc("#2f62c8"), hexc("#a86a12"), ow * 0.7)
        star(d, shx, shy, 4.6 * k, 2.0 * k, 8, (255, 250, 220, 255), hexc("#ffcf3a"), ow * 0.4, rot=0.4)
        # mace
        px, py = X(48 + 11.0), Y(torso_top + 8.5)
        def W(x, y): return rotp((px + x * k, py + y * k), wang, px, py)
        line(d, [(X(48 + 7), Y(torso_top + 4.5)), (px, py)], shade(c1, 0.95), 5.0 * k)
        line(d, [W(-12, 0), W(20, 0)], hexc("#8a5a2b"), 3.8 * k)
        ell(d, *W(24, 0), 7.2 * k, 7.2 * k, hexc("#ffd24a"), OUT, ow)
        for a in range(0, 360, 60):
            rr = math.radians(a + wang)
            star(d, W(24, 0)[0] + math.cos(rr) * 6.6 * k, W(24, 0)[1] + math.sin(rr) * 6.6 * k, 3.0 * k, 1.6 * k, 4, hexc("#fff3c4"), OUT, ow * 0.5, rot=rr)
        ell(d, *W(24, 0), 3.0 * k, 3.0 * k, hexc("#fff7dd"), None)
        ell(d, px, py, 3.5 * k, 3.5 * k, skin, OUT, ow)


PLAYER_SPECS = {
    "red":  dict(cls="red",  skin="#ffd3a8", hair="#ff3a2a", c1="#2a2230", c2="#8a1e24", c3="#c8322e", metal="#e8f1ff", eye="#ff3a2a"),
    "luka": dict(cls="luka", skin="#ffd7b0", hair="#b8782a", c1="#9a5a2e", c2="#3a3a52", c3="#ffb84a", metal="#dbe4f0", eye="#2f8fe0"),
    "arin": dict(cls="arin", skin="#ffe0c2", hair="#2d2a8a", c1="#e8e4f8", c2="#2fc7d8", c3="#ffd24a", metal="#d6f6ff", eye="#7b45e8"),
    "teo":  dict(cls="teo",  skin="#ffd9b5", hair="#ffd24a", c1="#d8dce8", c2="#ffcf3a", c3="#2f62c8", metal="#fff6d8", eye="#2f7fe0"),
}

def gen_player(cid):
    spec = PLAYER_SPECS[cid]
    FW = 128; FR = FW * SS
    cols, rows = 6, 5
    sheet = Image.new("RGBA", (cols * FW, rows * FW), (0, 0, 0, 0))
    frames = {
        0: [dict(bob=0), dict(bob=1.3), dict(bob=0), dict(bob=-0.8)],                       # IDLE 4
        1: [dict(bob=-1.6, leg=1.0, lean=1.4, arm=0.6), dict(bob=0.2, leg=0.45, lean=1.8, arm=0.2),
            dict(bob=-1.6, leg=-1.0, lean=1.4, arm=-0.6), dict(bob=0.2, leg=-0.45, lean=1.8, arm=-0.2),
            dict(bob=-1.6, leg=1.0, lean=1.4, arm=0.6), dict(bob=0.2, leg=0.45, lean=1.8, arm=0.2)],   # WALK 6
        2: ([dict(lean=-3.5, weapon=-125, bob=-0.5), dict(lean=-2.0, weapon=-88, bob=-1.0), dict(lean=3.5, weapon=-18, bob=0.5, sx=1.06),
             dict(lean=5.0, weapon=28, bob=1.2, sx=1.1), dict(lean=3.0, weapon=10, bob=0.6), dict(lean=0.5, weapon=-28, bob=0)] if cid in ("red", "teo") else
            ([dict(lean=-2.0, weapon=-18, bob=-0.4, muzzle=False), dict(lean=-1.0, weapon=-22, bob=-0.8, muzzle=True), dict(lean=2.6, weapon=-12, bob=0.4, muzzle=False),
              dict(lean=-1.0, weapon=-22, bob=-0.8, muzzle=True), dict(lean=2.6, weapon=-12, bob=0.4, muzzle=False), dict(lean=0, weapon=-20, bob=0, muzzle=False)] if cid == "luka" else
             [dict(lean=-2.0, cast=False, bob=-0.6), dict(lean=-1.0, cast=True, bob=-1.4), dict(lean=2.0, cast=True, bob=0.2, sx=1.04),
              dict(lean=1.0, cast=True, bob=-0.6), dict(lean=0.5, cast=False, bob=0), dict(lean=0, cast=False, bob=0)])),   # ATTACK 6
        3: [dict(lean=6.5, bob=-1.0, sx=1.12, leg=0.9, weapon=-60), dict(lean=7.5, bob=-1.6, sx=1.16, leg=1.0, weapon=-55),
            dict(lean=7.0, bob=-1.2, sx=1.14, leg=0.6, weapon=-58), dict(lean=4.0, bob=0.0, sx=1.04, leg=0.0, weapon=-45)],   # DASH 4
        4: [dict(cast=True, bob=-1.8, arm=1.0), dict(cast=True, bob=-2.6, arm=1.4, sx=1.03), dict(cast=True, bob=-2.2, arm=1.2),
            dict(cast=False, bob=-0.6, arm=0.4)],   # SKILL 4
    }
    for r, fl in frames.items():
        for c, pose in enumerate(fl):
            fr = Image.new("RGBA", (FR, FR), (0, 0, 0, 0))
            d = ImageDraw.Draw(fr)
            k = (FR / 96.0) * 0.98
            CW = int(96.0 * k) + 8
            tmp = Image.new("RGBA", (CW, CW), (0, 0, 0, 0))
            draw_chibi(ImageDraw.Draw(tmp), k, spec, pose)
            fr = Image.new("RGBA", (FR, FR), (0, 0, 0, 0))
            left = int(48.0 * k - FR / 2.0)
            top = int(88.0 * k - FR * 0.88)
            x0, y0 = max(0, left), max(0, top)
            x1, y1 = min(CW, left + FR), min(CW, top + FR)
            if x1 > x0 and y1 > y0:
                fr.paste(tmp.crop((x0, y0, x1, y1)), (x0 - left, y0 - top))
            if r == 3:  # dash speed lines
                dd = ImageDraw.Draw(fr)
                for i in range(5):
                    yy = FR * (0.40 + i * 0.055)
                    xx = FR * 0.04
                    line(dd, [(xx - i * FR * 0.015, yy), (xx + FR * 0.12, yy)], (180, 240, 255, 130), FR * 0.011)
            if r == 4:  # skill aura ring at feet
                dd = ImageDraw.Draw(fr)
                cx, cy = FR * 0.5, FR * 0.87
                rr = FR * (0.17 + c * 0.02)
                dd.ellipse([cx - rr, cy - rr * 0.36, cx + rr, cy + rr * 0.36], outline=(140, 235, 255, 170), width=int(FR * 0.018))
            fr = fr.resize((FW, FW), Image.LANCZOS)
            sheet.paste(fr, (c * FW, r * FW))
    out = f"{IMG}/player_{cid}.png"
    sheet.save(out)
    return out

# ---------------------------------------------------------------- generic creature (96-unit space)
def draw_creature(d, k, spec, pose):
    """spec: arch, c1, c2, c3, eye, horns, wings, weapon, big, crown, second_head"""
    arch = spec.get("arch", "humanoid")
    c1 = hexc(spec["c1"]); c2 = hexc(spec["c2"]); c3 = hexc(spec.get("c3", "#ffd24a")); eye = hexc(spec.get("eye", "#ffe14a"))
    bob = pose.get("bob", 0.0); leg = pose.get("leg", 0.0); lean = pose.get("lean", 0.0); arm = pose.get("arm", 0.0)
    atk = pose.get("atk", False); hurt = pose.get("hurt", False)
    ow = 2.6 * k
    base = c1 if not hurt else (255, 200, 200, 255)
    c1d = shade(base, 0.72); c1l = shade(base, 1.22)
    def X(v): return (lean + v) * k
    def Y(v): return (v + bob) * k
    if pose.get("shadow", True):
        ell(d, (48 + lean * 0.3) * k, 88 * k, spec.get("sw", 20) * k, 4.4 * k, (0, 0, 0, 72))

    if arch == "humanoid":
        if spec.get("wings", 0):
            for s in (-1, 1):
                poly(d, [(X(48 + s * 8), Y(46)), (X(48 + s * 36), Y(10 + math.sin(leg * 3) * 3)), (X(48 + s * 40), Y(34)), (X(48 + s * 30), Y(40)), (X(48 + s * 34), Y(54)), (X(48 + s * 14), Y(60))], c2, OUT, ow)
                poly(d, [(X(48 + s * 12), Y(44)), (X(48 + s * 32), Y(18)), (X(48 + s * 34), Y(36)), (X(48 + s * 16), Y(52))], shade(c2, 1.3), None)
        # legs
        for w in (-1, 1):
            ph = leg * w
            lx = 48 + w * 5.5; fx = lx + ph * 4.5; lift = max(0.0, ph) * 3.0
            poly(d, [(X(lx - 4.6), Y(68)), (X(lx + 4.6), Y(68)), (X(fx + 4.2), Y(86 - lift - 5)), (X(fx - 4.2), Y(86 - lift - 5))], c1d, OUT, ow)
            rrect(d, X(fx - 5.2), Y(86 - lift - 7), X(fx + 5.4), Y(86 - lift + 1.5), 2.8 * k, c2, OUT, ow)
        # torso
        poly(d, [(X(48 - 11), Y(44)), (X(48 + 11), Y(44)), (X(48 + 10), Y(69)), (X(48 - 10), Y(69))], c1, OUT, ow)
        poly(d, [(X(48 - 8), Y(48)), (X(48 + 8), Y(48)), (X(48 + 7), Y(58)), (X(48 - 7), Y(58))], c1l, None)
        ell(d, X(37.5), Y(45.5), 4.8 * k, 4.2 * k, c2, OUT, ow)
        ell(d, X(58.5), Y(45.5), 4.8 * k, 4.2 * k, c2, OUT, ow)
        rrect(d, X(38), Y(64.5), X(58), Y(69), 1.5 * k, c3, OUT, ow * 0.7)
        # head
        hx = 48.0 + lean * 1.1; hy = 28.0
        ell(d, X(hx), Y(hy + 0.4), 15.0 * k, 14.0 * k, spec.get("head", c1), OUT, ow)
        if spec.get("horns", 0):
            for s in (-1, 1):
                poly(d, [(X(hx + s * 9), Y(hy - 10)), (X(hx + s * 16), Y(hy - 23)), (X(hx + s * 17), Y(hy - 9))], c3, OUT, ow)
        if spec.get("eyes", 2) != 0:
            for ex in ((-5.4, 5.4) if spec.get("eyes", 2) == 2 else (0,)):
                ell(d, X(hx + ex), Y(hy + 3.0), 3.3 * k, 3.8 * k, eye, OUT, ow * 0.65)
                ell(d, X(hx + ex + 0.6), Y(hy + 3.2), 1.5 * k, 2.2 * k, (20, 12, 24, 255), None)
            if spec.get("angry", False):
                line(d, [(X(hx - 9), Y(hy - 2.6)), (X(hx - 2.2), Y(hy + 0.2))], OUT, 1.6 * k)
                line(d, [(X(hx + 9), Y(hy - 2.6)), (X(hx + 2.2), Y(hy + 0.2))], OUT, 1.6 * k)
        # mouth
        if atk:
            rrect(d, X(hx - 4.5), Y(hy + 7.4), X(hx + 4.5), Y(hy + 12.4), 1.6 * k, hexc("#6a1220"), OUT, ow * 0.6)
            poly(d, [(X(hx - 3), Y(hy + 7.6)), (X(hx - 1.6), Y(hy + 10.4)), (X(hx - 0.2), Y(hy + 7.6))], (255, 255, 255, 255), None)
            poly(d, [(X(hx + 1.2), Y(hy + 7.6)), (X(hx + 2.6), Y(hy + 10.4)), (X(hx + 4), Y(hy + 7.6))], (255, 255, 255, 255), None)
        else:
            d.arc([X(hx - 4), Y(hy + 6.0), X(hx + 4), Y(hy + 11.4)], 20, 160, fill=OUT, width=int(1.4 * k))
        if spec.get("halo", 0):
            d.arc([X(hx - 15), Y(hy - 26), X(hx + 15), Y(hy - 12)], 0, 360, fill=hexc("#ffe14a"), width=int(2.6 * k))
            ell(d, X(hx), Y(hy - 27), 3.0 * k, 3.0 * k, hexc("#fff6a0"), hexc("#ff9a2e"), ow * 0.5)
        # weapon arm
        wp = spec.get("weapon", "club")
        wa = pose.get("weapon", -40.0)
        px, py = X(48 + 11), Y(50)
        def W(x, y): return rotp((px + x * k, py + y * k), wa, px, py)
        line(d, [(X(48 + 6), Y(47)), (px, py)], shade(c1, 0.9), 4.6 * k)
        if wp == "club":
            poly(d, [W(-10, -3.4), W(18, -6.5), W(24, 0), W(18, 6.5), W(-10, 3.4)], hexc("#8a6a4a"), OUT, ow)
            ell(d, *W(20, 0), 4.0 * k, 4.0 * k, hexc("#c8b090"), OUT, ow * 0.7)
        elif wp == "axe":
            line(d, [W(-12, 0), W(18, 0)], c3, 3.4 * k)
            poly(d, [W(10, -2), W(22, -13), W(27, -2), W(22, 9)], hexc("#dfe9f5"), OUT, ow)
        elif wp == "sword":
            poly(d, [W(-6, -2.6), W(26, -3.4), W(32, 0), W(26, 3.4), W(-6, 2.6)], hexc("#d6e0ee"), OUT, ow)
            line(d, [W(-11, 0), W(-6, 0)], c3, 3.0 * k)
        elif wp == "spear":
            line(d, [W(-12, 0), W(32, 0)], hexc("#9a7a54"), 2.8 * k)
            poly(d, [W(30, -3.4), W(42, 0), W(30, 3.4)], hexc("#dfe9f5"), OUT, ow * 0.8)
        elif wp == "dagger":
            poly(d, [W(-2, -2.2), W(14, -2.6), W(18, 0), W(14, 2.6), W(-2, 2.2)], hexc("#dfe9f5"), OUT, ow * 0.8)
        elif wp == "scythe":
            line(d, [W(-12, 0), W(24, 0)], hexc("#5a4a3a"), 2.8 * k)
            d.arc([W(24, 0)[0] - 13 * k, W(24, 0)[1] - 13 * k, W(24, 0)[0] + 13 * k, W(24, 0)[1] + 13 * k], -80 + wa, 80 + wa, fill=hexc("#dfe9f5"), width=int(3.2 * k))
        elif wp == "pickaxe":
            line(d, [W(-12, 0), W(16, 0)], hexc("#8a6a4a"), 2.8 * k)
            d.arc([W(16, 0)[0] - 11 * k, W(16, 0)[1] - 11 * k, W(16, 0)[0] + 11 * k, W(16, 0)[1] + 11 * k], -60 + wa, 60 + wa, fill=hexc("#b8c4d4"), width=int(3.0 * k))
        elif wp == "pitchfork":
            line(d, [W(-12, 0), W(30, 0)], hexc("#9a7a54"), 2.6 * k)
            for off in (-3, 0, 3):
                line(d, [W(30, off), W(39, off)], hexc("#c8d4e4"), 1.8 * k)
        elif wp == "trident":
            line(d, [W(-12, 0), W(32, 0)], hexc("#3a6a8a"), 2.8 * k)
            for off in (-4, 0, 4):
                line(d, [W(32, 0), W(32, off), W(40, off)], hexc("#7ae0ff"), 1.8 * k)
        ell(d, px, py, 3.4 * k, 3.4 * k, spec.get("hand", c1l), OUT, ow)

    elif arch == "beast":          # quadruped wolf/hound/dragon-ish
        yb = 64.0
        # tail
        line(d, [(X(28), Y(yb - 4)), (X(18), Y(yb - 12 + math.sin(leg * 3) * 3)), (X(10), Y(yb - 8))], c1, 4.2 * k)
        # back legs
        for i, bx in enumerate((34, 62)):
            ph = leg * (1 if i == 0 else -1)
            px = bx + ph * 4
            rrect(d, X(px - 4), Y(yb), X(px + 4.5), Y(86), 2.4 * k, c1d, OUT, ow)
        # body
        ell(d, X(48), Y(yb - 4), 22 * k, 13 * k, c1, OUT, ow)
        ell(d, X(48), Y(yb - 8), 15 * k, 6.5 * k, c1l, None)
        # spikes / mane
        for i in range(4):
            poly(d, [(X(34 + i * 8), Y(yb - 15)), (X(37 + i * 8), Y(yb - 25 - (i % 2) * 3)), (X(41 + i * 8), Y(yb - 14))], c3, OUT, ow * 0.8)
        # front legs
        for i, bx in enumerate((40, 56)):
            ph = leg * (-1 if i == 0 else 1)
            px = bx + ph * 4
            rrect(d, X(px - 4), Y(yb + 2), X(px + 4.5), Y(86), 2.4 * k, c1, OUT, ow)
        # head
        hx = 68.0 + lean; hy = 50.0 + bob
        ell(d, X(hx), Y(hy), 14 * k, 12 * k, c1, OUT, ow)
        poly(d, [(X(hx + 4), Y(hy - 2)), (X(hx + 19), Y(hy + 2)), (X(hx + 17), Y(hy + 9)), (X(hx + 2), Y(hy + 10))], c1, OUT, ow)   # snout
        ell(d, X(hx + 18), Y(hy + 3.4), 2.2 * k, 1.8 * k, OUT, None)
        # ears/horns
        for s in (-1, 1):
            poly(d, [(X(hx - 4 + s * 5), Y(hy - 8)), (X(hx - 2 + s * 8), Y(hy - 21 - spec.get("horns", 0) * 3)), (X(hx + 4 + s * 4), Y(hy - 9))], c2 if not spec.get("horns", 0) else c3, OUT, ow)
        # eye(s)
        ell(d, X(hx + 5), Y(hy - 1.5), 3.4 * k, 3.8 * k, eye, OUT, ow * 0.65)
        ell(d, X(hx + 6), Y(hy - 1.2), 1.5 * k, 2.4 * k, (20, 10, 20, 255), None)
        if atk:
            rrect(d, X(hx + 8), Y(hy + 6), X(hx + 18), Y(hy + 11.5), 1.6 * k, hexc("#6a1220"), OUT, ow * 0.6)
            for tx in (10, 14):
                poly(d, [(X(hx + tx), Y(hy + 6.5)), (X(hx + tx + 1.5), Y(hy + 10.5)), (X(hx + tx + 3), Y(hy + 6.5))], (255, 255, 255, 255), None)
        if spec.get("wings", 0):
            poly(d, [(X(40), Y(yb - 14)), (X(20), Y(yb - 40)), (X(34), Y(yb - 34)), (X(46), Y(yb - 40)), (X(48), Y(yb - 14))], c2, OUT, ow)

    elif arch == "spider":
        cy = 58.0 + bob
        for i in range(8):
            side = -1 if i < 4 else 1
            a = (-52 + (i % 4) * 32) * (1 if side > 0 else 1)
            bx = 48 + side * 12; by = cy
            kx = 48 + side * (26 + abs(a) * 0.12); ky = cy - 14 + abs(a) * 0.22 + (leg * 2 if (i % 2 == 0) else -leg * 2)
            fx = 48 + side * (34 + abs(a) * 0.08); fy = 86.0
            line(d, [(X(bx), Y(by)), (X(kx), Y(ky)), (X(fx), Y(fy))], c2, 3.0 * k)
        ell(d, X(48), Y(cy + 2), 17 * k, 13 * k, c1, OUT, ow)
        ell(d, X(48 - 4), Y(cy - 6), 11 * k, 9 * k, c1l, None)
        for s in (-1, 1):
            ell(d, X(48 + s * 6), Y(cy + 0.5), 3.4 * k, 3.8 * k, eye, OUT, ow * 0.65)
            ell(d, X(48 + s * 6 + 0.6), Y(cy + 0.8), 1.4 * k, 2.2 * k, (20, 10, 20, 255), None)
        if atk:
            poly(d, [(X(48 - 3), Y(cy + 8)), (X(48 + 3), Y(cy + 8)), (X(48), Y(cy + 16))], hexc("#e8e0f8"), OUT, ow * 0.7)

    elif arch == "blob":
        cy = 74.0 + bob
        w = 24.0 if spec.get("frog", 0) else 21.0
        hh = 19.0 if not atk else 15.0
        pts = [(X(48 - w), Y(86)), (X(48 - w * 0.9), Y(cy - 6)), (X(48 - w * 0.4), Y(cy - hh)), (X(48), Y(cy - hh - 3)), (X(48 + w * 0.4), Y(cy - hh)), (X(48 + w * 0.9), Y(cy - 6)), (X(48 + w), Y(86))]
        poly(d, pts, c1, OUT, ow)
        ell(d, X(48 - 9), Y(cy - 8), 6.5 * k, 4.2 * k, (255, 255, 255, 120), None)
        ell(d, X(48 + 9), Y(cy + 4), 8 * k, 5 * k, c1d, None)
        if spec.get("frog", 0):
            for s in (-1, 1):
                ell(d, X(48 + s * 11), Y(cy - hh + 1), 6.2 * k, 6.2 * k, c1, OUT, ow)
                ell(d, X(48 + s * 11), Y(cy - hh + 1), 3.4 * k, 3.6 * k, eye, OUT, ow * 0.55)
                ell(d, X(48 + s * 11), Y(cy - hh + 1.4), 1.5 * k, 2.4 * k, (15, 15, 15, 255), None)
            line(d, [(X(48 - 10), Y(cy + 2)), (X(48 + 10), Y(cy + 2))], OUT, 1.6 * k)
        else:
            for s in (-1, 1):
                ell(d, X(48 + s * 8), Y(cy - 3), 3.6 * k, 4.2 * k, eye, OUT, ow * 0.6)
                ell(d, X(48 + s * 8 + 0.5), Y(cy - 2.6), 1.5 * k, 2.4 * k, (15, 15, 15, 255), None)
            d.arc([X(48 - 6), Y(cy + 1), X(48 + 6), Y(cy + 8)], 20, 160, fill=OUT, width=int(1.6 * k))
        # bubbles
        for i, (bx, by, br) in enumerate(((26, 52, 2.5), (70, 44, 2.0), (64, 60, 1.6))):
            ell(d, X(bx + math.sin(bob + i) * 1.5), Y(by + math.cos(bob + i) * 2.0), br * k, br * k, hexc(spec.get("bub", "#a8ff7a")), OUT, ow * 0.45)

    elif arch == "flyer":
        cy = 48.0 + bob
        w = 15.0
        # wings
        flap = (2.0 if pose.get("wing", 0) else 0.0) + leg * 3.0
        for s in (-1, 1):
            poly(d, [(X(48 + s * 8), Y(cy - 6)), (X(48 + s * (30 + flap * 4)), Y(cy - 22 - flap)), (X(48 + s * 26), Y(cy - 2)), (X(48 + s * 17), Y(cy + 6))], c2, OUT, ow)
            poly(d, [(X(48 + s * 10), Y(cy - 5)), (X(48 + s * 25), Y(cy - 16 - flap * 0.8)), (X(48 + s * 20), Y(cy - 2))], shade(c2, 1.26), None)
        # body
        ell(d, X(48), Y(cy), w * k, w * 0.92 * k, c1, OUT, ow)
        ell(d, X(48 - 4), Y(cy - 5), 6.5 * k, 4.2 * k, c1l, None)
        if spec.get("horns", 0):
            for s in (-1, 1):
                poly(d, [(X(48 + s * 8), Y(cy - 11)), (X(48 + s * 14), Y(cy - 24)), (X(48 + s * 15), Y(cy - 10))], c3, OUT, ow)
        if spec.get("eyes", 2) == 1:
            ell(d, X(48), Y(cy), 9.5 * k, 9.5 * k, (255, 255, 255, 255), OUT, ow)
            ell(d, X(48 + (3 if lean >= 0 else -3)), Y(cy + 1), 5.0 * k, 5.0 * k, eye, OUT, ow * 0.6)
            ell(d, X(48 + (3 if lean >= 0 else -3) + 1), Y(cy), 2.3 * k, 2.8 * k, (15, 10, 20, 255), None)
        else:
            for s in (-1, 1):
                ell(d, X(48 + s * 5.5), Y(cy - 1.5), 3.6 * k, 4.2 * k, eye, OUT, ow * 0.6)
                ell(d, X(48 + s * 5.5 + 0.6), Y(cy - 1.2), 1.6 * k, 2.4 * k, (15, 10, 20, 255), None)
            if atk:
                ell(d, X(48), Y(cy + 6.5), 2.6 * k, 3.2 * k, hexc("#6a1220"), OUT, ow * 0.5)
        # tail / stinger / tentacles
        if spec.get("tail", 0):
            line(d, [(X(48), Y(cy + 12)), (X(48 + math.sin(leg * 3) * 4), Y(cy + 24)), (X(48 + math.sin(leg * 3) * 8), Y(cy + 34))], c1, 3.2 * k)
            ell(d, X(48 + math.sin(leg * 3) * 8), Y(cy + 35), 2.6 * k, 2.6 * k, c3, OUT, ow * 0.6)
        if spec.get("tentacles", 0):
            for i in range(4):
                tx = 38 + i * 7
                line(d, [(X(tx), Y(cy + 10)), (X(tx + math.sin(leg * 2 + i) * 3), Y(cy + 24)), (X(tx + math.sin(leg * 2 + i) * 6), Y(cy + 34))], c1d, 2.6 * k)
        if spec.get("bomb", 0):
            line(d, [(X(48), Y(cy - 14)), (X(52), Y(cy - 22)), (X(57), Y(cy - 24))], hexc("#c8b080"), 2.2 * k)
            if atk:
                star(d, X(59), Y(cy - 25), 6.5 * k, 2.8 * k, 8, hexc("#fff27a"), hexc("#ff7a2e"), ow * 0.5)

    elif arch == "reptile":
        yb = 62.0 + bob
        # tail
        line(d, [(X(30), Y(yb)), (X(16), Y(yb + 6 + math.sin(leg * 3) * 3)), (X(4), Y(yb + 2))], c1, 5.0 * k)
        ell(d, X(6), Y(yb + 2), 3.4 * k, 3.4 * k, c3, OUT, ow * 0.7)
        # legs
        for i, bx in enumerate((34, 60)):
            ph = leg * (1 if i == 0 else -1)
            rrect(d, X(bx + ph * 3 - 4), Y(yb + 4), X(bx + ph * 3 + 4.5), Y(86), 2.6 * k, c1d, OUT, ow)
        # body
        ell(d, X(48), Y(yb - 4), 21 * k, 12 * k, c1, OUT, ow)
        ell(d, X(48), Y(yb - 8), 14 * k, 5.6 * k, c1l, None)
        for i in range(3):
            poly(d, [(X(38 + i * 7), Y(yb - 14)), (X(40 + i * 7), Y(yb - 21)), (X(43 + i * 7), Y(yb - 13))], c3, OUT, ow * 0.7)
        if spec.get("wings", 0):
            poly(d, [(X(44), Y(yb - 12)), (X(24), Y(yb - 44)), (X(40), Y(yb - 32)), (X(54), Y(yb - 40)), (X(52), Y(yb - 12))], c2, OUT, ow)
        # neck+head
        hx = 66.0 + lean; hy = 40.0 + bob
        poly(d, [(X(58), Y(yb - 6)), (X(hx + 4), Y(hy)), (X(hx - 4), Y(hy + 12)), (X(52), Y(yb + 2))], c1, OUT, ow)
        ell(d, X(hx + 1), Y(hy), 12 * k, 9.5 * k, c1, OUT, ow)
        poly(d, [(X(hx + 5), Y(hy + 1)), (X(hx + 21), Y(hy + 5)), (X(hx + 18), Y(hy + 11)), (X(hx + 2), Y(hy + 9))], c1, OUT, ow)
        poly(d, [(X(hx - 4), Y(hy - 7)), (X(hx - 9), Y(hy - 17)), (X(hx + 2), Y(hy - 8))], c3, OUT, ow * 0.8)
        ell(d, X(hx + 4), Y(hy - 2), 3.2 * k, 3.6 * k, eye, OUT, ow * 0.6)
        ell(d, X(hx + 4.8), Y(hy - 1.8), 1.4 * k, 2.2 * k, (15, 10, 20, 255), None)
        if atk:
            rrect(d, X(hx + 7), Y(hy + 6.5), X(hx + 19), Y(hy + 11), 1.4 * k, hexc("#6a1220"), OUT, ow * 0.55)

    elif arch == "golem":
        yb = 58.0 + bob
        # legs
        for s in (-1, 1):
            rrect(d, X(48 + s * 11 - 7.5), Y(yb + 4), X(48 + s * 11 + 7.5), Y(87), 3.0 * k, c1d, OUT, ow)
        # torso
        rrect(d, X(48 - 18), Y(yb - 22), X(48 + 18), Y(yb + 8), 5.0 * k, c1, OUT, ow)
        rrect(d, X(48 - 12), Y(yb - 18), X(48 + 12), Y(yb - 6), 3.0 * k, c1l, None)
        # cracks
        line(d, [(X(42), Y(yb - 16)), (X(48), Y(yb - 8)), (X(44), Y(yb + 2))], c2, 1.8 * k)
        line(d, [(X(56), Y(yb - 14)), (X(53), Y(yb - 3))], c2, 1.6 * k)
        # arms (big fists)
        for s in (-1, 1):
            ax = 48 + s * 25; ay = yb - 8 + (arm * 4 if s > 0 else 0)
            rrect(d, X(ax - 7), Y(ay - 8), X(ax + 7), Y(ay + 16), 4.0 * k, c1, OUT, ow)
            ell(d, X(ax), Y(ay + 18), 8.5 * k, 8.0 * k, c1d, OUT, ow)
        # head
        hx = 48 + lean; hy = yb - 32
        rrect(d, X(hx - 11), Y(hy - 10), X(hx + 11), Y(hy + 10), 4.0 * k, c1, OUT, ow)
        for s in (-1, 1):
            ell(d, X(hx + s * 5), Y(hy - 1), 3.4 * k, 3.8 * k, eye, OUT, ow * 0.6)
            ell(d, X(hx + s * 5 + 0.6), Y(hy - 0.6), 1.5 * k, 2.4 * k, (20, 10, 20, 255), None)
        if atk:
            rrect(d, X(hx - 5), Y(hy + 4.5), X(hx + 5), Y(hy + 8.5), 1.2 * k, hexc("#6a1220"), OUT, ow * 0.5)
        # crystal on back
        if spec.get("crystal", 0):
            poly(d, [(X(48), Y(yb - 44)), (X(57), Y(yb - 30)), (X(48), Y(yb - 22)), (X(39), Y(yb - 30))], eye, OUT, ow)

    elif arch == "chest":
        yb = 80.0 + bob
        rrect(d, X(30), Y(yb - 20), X(66), Y(yb), 3.0 * k, c1, OUT, ow)
        rrect(d, X(30), Y(yb - 12), X(66), Y(yb - 8), 1.0 * k, c3, OUT, ow * 0.6)
        # lid (opens when atk)
        ang = -55 if atk else 0
        lx0, ly0, lx1, ly1 = 30, yb - 20, 66, yb - 12
        pts = [rotp((lx0 * k, ly0 * k), ang, lx0 * k, ly0 * k), rotp((lx1 * k, ly0 * k), ang, lx0 * k, ly0 * k), rotp((lx1 * k, ly1 * k), ang, lx0 * k, ly0 * k), rotp((lx0 * k, ly1 * k), ang, lx0 * k, ly0 * k)]
        pts = [(p[0] + lean * k, p[1]) for p in pts]
        poly(d, pts, shade(c1, 1.15), OUT, ow)
        if atk:
            rrect(d, X(34), Y(yb - 20), X(62), Y(yb - 10), 2.0 * k, hexc("#5a1020"), OUT, ow * 0.7)
            for tx in (37, 45, 53, 60):
                poly(d, [(X(tx), Y(yb - 19)), (X(tx + 2.4), Y(yb - 13)), (X(tx + 4.8), Y(yb - 19))], (255, 255, 255, 255), None)
            star(d, X(48), Y(yb - 30), 5.0 * k, 2.0 * k, 5, eye, None, 0, rot=0.3)
        else:
            for s in (-1, 1):
                ell(d, X(48 + s * 6), Y(yb - 14), 2.8 * k, 3.2 * k, eye, OUT, ow * 0.5)
        if spec.get("gems", 0):
            for i, gx in enumerate((36, 48, 60)):
                star(d, X(gx), Y(yb - 25), 3.4 * k, 1.6 * k, 4, [hexc("#4de3ff"), hexc("#ff5ad8"), hexc("#ffe14a")][i], OUT, ow * 0.45)

    elif arch == "sword":
        cy = 48.0 + bob
        # floating blade
        poly(d, [(X(48), Y(cy - 34)), (X(56), Y(cy - 20)), (X(56), Y(cy + 16)), (X(48), Y(cy + 24)), (X(40), Y(cy + 16)), (X(40), Y(cy - 20))], hexc(spec.get("blade", "#dfe9f5")), OUT, ow)
        poly(d, [(X(48), Y(cy - 30)), (X(51), Y(cy - 18)), (X(51), Y(cy + 14)), (X(48), Y(cy + 20))], hexc(spec.get("edge", "#ff5a4a")), None)
        rrect(d, X(32), Y(cy + 16), X(64), Y(cy + 22), 2.0 * k, c3, OUT, ow * 0.8)
        rrect(d, X(44), Y(cy + 22), X(52), Y(cy + 34), 2.0 * k, c2, OUT, ow * 0.8)
        ell(d, X(48), Y(cy + 1), 4.6 * k, 5.4 * k, eye, OUT, ow * 0.6)
        ell(d, X(48.6), Y(cy + 1.4), 2.0 * k, 2.8 * k, (20, 10, 20, 255), None)
        # aura
        for i in range(3):
            ell(d, X(48 + math.sin(bob + i * 2) * 6), Y(cy - 16 + i * 14), 2.0 * k, 2.0 * k, (140, 230, 255, 150), None)

    elif arch == "elemental":
        cy = 52.0 + bob
        pts = [(X(48), Y(cy - 32)), (X(58), Y(cy - 12)), (X(66), Y(cy + 4)), (X(60), Y(cy + 22)), (X(48), Y(cy + 30)), (X(36), Y(cy + 22)), (X(30), Y(cy + 4)), (X(38), Y(cy - 12))]
        poly(d, pts, c1, OUT, ow)
        pts2 = [(X(48), Y(cy - 16)), (X(56), Y(cy + 2)), (X(54), Y(cy + 18)), (X(42), Y(cy + 18)), (X(40), Y(cy + 2))]
        poly(d, pts2, c3, None)
        for s in (-1, 1):
            ell(d, X(48 + s * 6), Y(cy + 2), 3.2 * k, 3.8 * k, eye, OUT, ow * 0.5)
            ell(d, X(48 + s * 6 + 0.5), Y(cy + 2.4), 1.4 * k, 2.2 * k, (30, 10, 10, 255), None)
        for i in range(3):
            ell(d, X(40 + i * 8 + math.sin(leg * 2 + i) * 2), Y(cy - 26 - i * 3), (2.6 - i * 0.4) * k, (2.6 - i * 0.4) * k, c3, None)

    elif arch == "ent":
        yb = 86.0
        rrect(d, X(38), Y(38 + bob), X(58), Y(yb), 4.0 * k, c1, OUT, ow)
        # branches
        line(d, [(X(40), Y(52 + bob)), (X(24), Y(34 + bob)), (X(18), Y(24 + bob))], c1, 3.6 * k)
        line(d, [(X(56), Y(50 + bob)), (X(70), Y(32 + bob)), (X(78), Y(26 + bob))], c1, 3.6 * k)
        ell(d, X(16), Y(22 + bob), 9 * k, 7 * k, c2, OUT, ow * 0.8)
        ell(d, X(79), Y(24 + bob), 9 * k, 7 * k, c2, OUT, ow * 0.8)
        # roots
        for s in (-1, 1):
            line(d, [(X(48 + s * 8), Y(78)), (X(48 + s * 16), Y(86))], c1, 3.6 * k)
        # face
        for s in (-1, 1):
            ell(d, X(48 + s * 5.4), Y(50 + bob), 3.2 * k, 3.8 * k, eye, OUT, ow * 0.6)
            ell(d, X(48 + s * 5.4 + 0.5), Y(50.4 + bob), 1.4 * k, 2.2 * k, (15, 10, 20, 255), None)
        rrect(d, X(43), Y(58 + bob), X(53), Y(65 + bob), 2.2 * k, hexc("#3a1a22"), OUT, ow * 0.55)

    elif arch == "orb":
        cy = 52.0 + bob
        ell(d, X(48), Y(cy + 6), 17 * k, 17 * k, c1, OUT, ow)
        rrect(d, X(40), Y(cy - 22), X(56), Y(cy - 6), 3.0 * k, c3, OUT, ow)
        ell(d, X(48), Y(cy + 6), 10 * k, 10 * k, c2, hexc("#1a2a5a"), ow * 0.6)
        for s in (-1, 1):
            ell(d, X(48 + s * 4.4), Y(cy + 4), 2.6 * k, 3.2 * k, eye, OUT, ow * 0.5)
        ell(d, X(44), Y(cy - 2), 4.0 * k, 2.6 * k, (255, 255, 255, 140), None)

    # hurt flash overlay
    if hurt:
        pass

def render_creature(spec, pose, size, scale=1.0, yoff=0.0):
    FR = size * SS
    k = (FR / 96.0) * scale
    CW = int(96.0 * k) + 8
    tmp = Image.new("RGBA", (CW, CW), (0, 0, 0, 0))
    d = ImageDraw.Draw(tmp)
    draw_creature(d, k, spec, pose)
    out = Image.new("RGBA", (FR, FR), (0, 0, 0, 0))
    left = int(48.0 * k - FR / 2.0)
    top = int(88.0 * k + yoff * k - FR * 0.88)
    x0, y0 = max(0, left), max(0, top)
    x1, y1 = min(CW, left + FR), min(CW, top + FR)
    if x1 > x0 and y1 > y0:
        crop = tmp.crop((x0, y0, x1, y1))
        out.paste(crop, (x0 - left, y0 - top))
    return out.resize((size, size), Image.LANCZOS)

def gen_creature_sheet(prefix, cid, spec, size, scale=1.0, cols=6):
    FW = size
    sheet = Image.new("RGBA", (cols * FW, 4 * FW), (0, 0, 0, 0))
    if spec.get("arch") == "humanoid" or spec.get("arch") == "golem":
        walk = [dict(bob=-1.4, leg=1.0, lean=1.2), dict(bob=0.2, leg=0.4, lean=1.6), dict(bob=-1.4, leg=-1.0, lean=1.2), dict(bob=0.2, leg=-0.4, lean=1.6)]
        atk = [dict(weapon=-110, bob=-0.6), dict(weapon=-60, bob=-0.8), dict(weapon=20, bob=0.8, atk=True, lean=2.5), dict(weapon=45, bob=1.2, atk=True, lean=3.5)]
        idle = [dict(bob=0), dict(bob=1.3), dict(bob=0), dict(bob=-1.0)]
    elif spec.get("arch") == "flyer":
        walk = [dict(wing=0, bob=-1.5, leg=1), dict(wing=1, bob=0.5, leg=1), dict(wing=0, bob=-1.5, leg=-1), dict(wing=1, bob=0.5, leg=-1)]
        atk = [dict(bob=-3, lean=-3, atk=True), dict(bob=-1, lean=4, atk=True), dict(bob=2, lean=5, atk=True), dict(bob=1, lean=2)]
        idle = [dict(bob=0, leg=1), dict(bob=1.6, leg=1), dict(bob=0, leg=-1), dict(bob=-1.4, leg=-1)]
    elif spec.get("arch") in ("blob", "sword", "elemental", "orb", "ent", "chest"):
        walk = [dict(bob=-2.0, lean=-1), dict(bob=1.0, lean=1), dict(bob=-2.0, lean=-1), dict(bob=1.0, lean=1)]
        atk = [dict(bob=-2, atk=True, lean=-2), dict(bob=1, atk=True, lean=3), dict(bob=2, atk=True, lean=4), dict(bob=0)]
        idle = [dict(bob=0), dict(bob=1.6), dict(bob=0), dict(bob=-1.2)]
    else:  # beast/reptile/spider
        walk = [dict(bob=-1.5, leg=1.0, lean=1.5), dict(bob=0.2, leg=0.4, lean=1.8), dict(bob=-1.5, leg=-1.0, lean=1.5), dict(bob=0.2, leg=-0.4, lean=1.8)]
        atk = [dict(bob=-1, lean=-4, atk=True, leg=-0.5), dict(bob=1, lean=4, atk=True, leg=0.5), dict(bob=0.6, lean=7, atk=True, leg=0.8), dict(bob=0, lean=2)]
        idle = [dict(bob=0), dict(bob=1.2), dict(bob=0), dict(bob=-0.8)]
    rows = [idle, walk, atk, [dict(hurt=True, lean=-3, bob=-1), dict(hurt=True, lean=3, bob=0.5)]]
    for r, fl in enumerate(rows):
        for c, pose in enumerate(fl):
            fr = render_creature(spec, pose, FW, scale=scale)
            sheet.paste(fr, (c * FW, r * FW))
    out = f"{IMG}/{prefix}_{cid}.png"
    sheet.save(out)
    return out

# ---------------------------------------------------------------- monster roster
MONSTERS = {
 # id: arch, colors, weapon/features
 "zombie_miner": dict(arch="humanoid", c1="#5aa890", c2="#6a5a4a", c3="#ffcf3a", eye="#ffe14a", head="#7ac4a8", weapon="pickaxe", angry=True),
 "zombie_farmer": dict(arch="humanoid", c1="#8a8a5a", c2="#5a4a3a", c3="#c8a84a", eye="#ffe14a", head="#a8b07a", weapon="pitchfork", angry=True),
 "demon_scout": dict(arch="humanoid", c1="#d84a3a", c2="#5a2a2a", c3="#ffcf3a", eye="#fff04a", head="#e85a48", weapon="dagger", horns=1, angry=True),
 "prisoner": dict(arch="humanoid", c1="#8a9ab0", c2="#4a4a5a", c3="#c84a4a", eye="#ffe14a", head="#a8b8c8", weapon="club", angry=True),
 "franken": dict(arch="humanoid", c1="#6aa84a", c2="#4a3a5a", c3="#ffcf3a", eye="#ff4a3a", head="#7ac45a", weapon="club", angry=True),
 "demon_spider": dict(arch="spider", c1="#5a2a7a", c2="#2a1a3a", c3="#7aff6a", eye="#9aff5a"),
 "poison_slime": dict(arch="blob", c1="#7ac43a", c2="#4a8a2a", c3="#c8ff6a", eye="#1a2a1a", bub="#c8ff8a"),
 "goatman": dict(arch="humanoid", c1="#9a7a5a", c2="#5a3a2a", c3="#d8c8a0", eye="#ffd84a", head="#b89a74", weapon="axe", horns=1, angry=True),
 "poison_larva": dict(arch="blob", c1="#c8c45a", c2="#8a8a2a", c3="#fff08a", eye="#1a2a1a", bub="#f0ff9a"),
 "hell_fly": dict(arch="flyer", c1="#b03a8a", c2="#e06ad0", c3="#ffcf3a", eye="#ffe14a", tail=1, eyes=2),
 "hellhound": dict(arch="beast", c1="#7a2a2a", c2="#3a1a1a", c3="#ff8a2a", eye="#ffb84a", horns=1),
 "venom_frog": dict(arch="blob", c1="#5a9a4a", c2="#2a5a2a", c3="#c8ff6a", eye="#ffe14a", frog=1, bub="#a8ff7a"),
 "bonehead": dict(arch="humanoid", c1="#e8e2cf", c2="#8a7a5a", c3="#b04a2a", eye="#ff5a3a", head="#f5f0de", weapon="sword", angry=True),
 "stone_gargoyle": dict(arch="flyer", c1="#8a8a9a", c2="#5a5a6a", c3="#c8c8d8", eye="#ff4a3a", horns=1, eyes=2),
 "stone_dragon": dict(arch="reptile", c1="#6a8a8a", c2="#5a7a9a", c3="#c8e8e0", eye="#ffe14a", wings=1),
 "stone_golem": dict(arch="golem", c1="#8a7a5a", c2="#4a3a2a", c3="#c8a85a", eye="#ffe14a"),
 "dead_miner": dict(arch="humanoid", c1="#6a7a8a", c2="#3a4a5a", c3="#ffcf3a", eye="#ffe14a", head="#8a9aa8", weapon="pickaxe", angry=True),
 "evil_prisoner": dict(arch="humanoid", c1="#4a4a6a", c2="#2a2a3a", c3="#8a8a9a", eye="#ff4a4a", head="#6a6a8a", weapon="club", angry=True),
 "hallow_orb": dict(arch="orb", c1="#3a8ab0", c2="#bfeaff", c3="#c8a85a", eye="#ffffff"),
 "lizard_soldier": dict(arch="humanoid", c1="#4a9a4a", c2="#2a5a2a", c3="#ffcf3a", eye="#ffe14a", head="#5aa85a", weapon="spear", angry=True),
 "hell_prisoner": dict(arch="humanoid", c1="#b04a2a", c2="#5a2a1a", c3="#ffb02a", eye="#ffee6a", head="#d86a3a", weapon="dagger", horns=1, angry=True),
 "wood_mimic": dict(arch="chest", c1="#8a5a2a", c2="#5a3a1a", c3="#ffcf3a", eye="#ffe14a"),
 "demon_farmer": dict(arch="humanoid", c1="#5a3a5a", c2="#2a1a2a", c3="#c84a6a", eye="#ff6a8a", head="#7a4a7a", weapon="scythe", horns=1, angry=True),
 "ogre_franken": dict(arch="humanoid", c1="#7a4a9a", c2="#3a2a4a", c3="#ffcf3a", eye="#ff4a3a", head="#8a5aaa", weapon="club", horns=1, angry=True),
 "hell_spider": dict(arch="spider", c1="#b04a2a", c2="#5a2a1a", c3="#ffb02a", eye="#ffee6a"),
 "demon_boom": dict(arch="flyer", c1="#3a2a4a", c2="#6a4a8a", c3="#ffcf3a", eye="#ff4a4a", bomb=1, eyes=2),
 "imp": dict(arch="humanoid", c1="#ff7a2a", c2="#8a3a1a", c3="#ffe14a", eye="#fff04a", head="#ff8a3a", weapon="dagger", horns=1, angry=True),
 "big_eye": dict(arch="flyer", c1="#e8e0e8", c2="#b0a8c8", c3="#ff4a4a", eye="#ff4a4a", eyes=1, tentacles=1),
 "baphomet": dict(arch="humanoid", c1="#6a3a2a", c2="#3a1a1a", c3="#ffb02a", eye="#ffee6a", head="#8a4a3a", weapon="axe", horns=1, angry=True),
 "flying_sword": dict(arch="sword", c1="#9ab8d8", c2="#4a6a9a", c3="#ffcf3a", eye="#4de3ff", blade="#dfe9f5", edge="#5ad8ff"),
 "demon_ranger": dict(arch="humanoid", c1="#2a6a4a", c2="#1a3a2a", c3="#c8a84a", eye="#ffe14a", head="#3a8a5a", weapon="spear", horns=1, angry=True),
 "metal_gargoyle": dict(arch="flyer", c1="#7a8a9a", c2="#4a5a6a", c3="#e8e8f0", eye="#4de3ff", horns=1, eyes=2),
 "berserk_croaker": dict(arch="reptile", c1="#3a8a5a", c2="#1a5a3a", c3="#ffe14a", eye="#ff4a3a", horns=1),
 "earth_dragon": dict(arch="reptile", c1="#9a6a3a", c2="#5a3a1a", c3="#ffb02a", eye="#ffee6a", wings=1, horns=1),
 "dark_imp": dict(arch="humanoid", c1="#5a3a8a", c2="#2a1a4a", c3="#b06aff", eye="#d88aff", head="#6a4a9a", weapon="dagger", horns=1, angry=True),
 "jewel_mimic": dict(arch="chest", c1="#c8a03a", c2="#8a5a1a", c3="#ff5ad8", eye="#4de3ff", gems=1),
 "naga_general": dict(arch="humanoid", c1="#3a6aaa", c2="#1a3a6a", c3="#ffcf3a", eye="#7ae0ff", head="#4a7aba", weapon="trident", horns=1, angry=True),
 "demon_sword": dict(arch="sword", c1="#8a2a3a", c2="#5a1a2a", c3="#ffcf3a", eye="#ff4a4a", blade="#c8a8b8", edge="#ff3a4a"),
 "dark_ent": dict(arch="ent", c1="#5a3a4a", c2="#3a5a3a", c3="#8a6a4a", eye="#ff6ad8"),
 "devil_assassin": dict(arch="humanoid", c1="#2a2a3a", c2="#3a1a2a", c3="#ff3a4a", eye="#ff3a4a", head="#3a3a4a", weapon="dagger", horns=1, angry=True),
 "cyborg_zombie": dict(arch="humanoid", c1="#6a7a8a", c2="#3a4a5a", c3="#7ae0ff", eye="#4de3ff", head="#8a9aa8", weapon="club", angry=True),
 "hell_claymore": dict(arch="sword", c1="#7a2a2a", c2="#3a1a1a", c3="#ffb02a", eye="#ff4a4a", blade="#8a8a9a", edge="#ff5a2a"),
 "evil_soldier": dict(arch="humanoid", c1="#4a4a5a", c2="#2a2a3a", c3="#c84a4a", eye="#ff4a4a", head="#5a5a6a", weapon="sword", horns=1, angry=True),
 "demon_fly": dict(arch="flyer", c1="#8a2a4a", c2="#c84a7a", c3="#ffcf3a", eye="#ffe14a", tail=1, eyes=2),
 "cerberus": dict(arch="beast", c1="#5a2a2a", c2="#2a1a1a", c3="#ffb02a", eye="#ff5a3a", horns=1),
 "beholder": dict(arch="flyer", c1="#7a3a9a", c2="#4a2a6a", c3="#ffcf3a", eye="#ffee6a", eyes=1, tentacles=1),
 "ghost_head": dict(arch="flyer", c1="#8ae0e8", c2="#5ab0c8", c3="#e8f8ff", eye="#2a4a5a", eyes=2),
 "hellfire": dict(arch="elemental", c1="#ff6a2a", c2="#c83a1a", c3="#ffe14a", eye="#ffffff"),
 "hellhound_hell": dict(arch="beast", c1="#2a3a6a", c2="#1a2a4a", c3="#4de3ff", eye="#7ae0ff", horns=1),
 "wraith": dict(arch="flyer", c1="#4a8a8a", c2="#2a5a5a", c3="#c8fff0", eye="#ffe14a", eyes=2, tentacles=1),
}

# ---------------------------------------------------------------- bosses (320px, 6x4)
BOSSES = {
 "megaroks": dict(arch="golem", c1="#9a7a4a", c2="#5a3a1a", c3="#ffcf3a", eye="#ff4a2a", crystal=1, sw=24),
 "lampire": dict(arch="beast", c1="#5a8a3a", c2="#3a5a2a", c3="#d84aa8", eye="#ffe14a", horns=1, sw=24),
 "roadagon": dict(arch="humanoid", c1="#4a3a6a", c2="#2a1a4a", c3="#ffcf3a", eye="#ff4a6a", head="#5a4a7a", weapon="club", horns=1, angry=True, sw=23),
 "radgal": dict(arch="humanoid", c1="#c84a1a", c2="#7a2a0a", c3="#ffb02a", eye="#ffee6a", head="#e85a2a", weapon="axe", horns=1, angry=True, sw=23),
 "kenkai": dict(arch="humanoid", c1="#c83a2a", c2="#3a6ac8", c3="#ffe14a", eye="#ffe14a", head="#e85a3a", weapon="sword", horns=1, angry=True, sw=23, twin="#3a7ad8"),
 "bardan": dict(arch="humanoid", c1="#5a2a7a", c2="#2a1a3a", c3="#b06aff", eye="#7affd8", head="#c8b8d8", weapon="scythe", horns=1, angry=True, sw=22),
 "tartalos": dict(arch="flyer", c1="#3a3a7a", c2="#5a4ab8", c3="#ffcf3a", eye="#ff5a4a", horns=1, eyes=2, wings=1, sw=24, halo=1),
 "bahager": dict(arch="golem", c1="#7a6a3a", c2="#3a2a1a", c3="#ffcf3a", eye="#ff4a2a", horns=1, crystal=0, sw=26),
 "jerbatos": dict(arch="humanoid", c1="#6a1a2a", c2="#2a0a1a", c3="#ffcf3a", eye="#ff2a4a", head="#d8c8c8", weapon="scythe", horns=1, angry=True, sw=24),
 "morge": dict(arch="humanoid", c1="#3a2a3a", c2="#1a101a", c3="#ff3a3a", eye="#ff2a2a", head="#6a5a6a", weapon="axe", horns=1, angry=True, sw=24),
 "basmoth": dict(arch="humanoid", c1="#5a1a4a", c2="#2a0a2a", c3="#ffcf3a", eye="#ff5ad8", head="#8a2a5a", weapon="club", horns=2, angry=True, sw=26),
 "tower_guardian": dict(arch="golem", c1="#5a4a9a", c2="#2a1a5a", c3="#4de3ff", eye="#7afff0", crystal=1, sw=24),
}

def gen_boss(cid):
    spec = dict(BOSSES[cid])
    if spec["arch"] == "flyer" and spec.get("sw"):
        spec["arch"] = "humanoid"; spec["weapon"] = "scythe"; spec["horns"] = 2   # 타르탈로스: 거대 타천신 인간형
    FW = 320
    sheet = Image.new("RGBA", (6 * FW, 4 * FW), (0, 0, 0, 0))
    scale = 1.22
    rows = [
        [dict(bob=0, shadow=False), dict(bob=2.5, shadow=False), dict(bob=0, shadow=False), dict(bob=-2.0, shadow=False)],
        [dict(bob=-2.5, leg=1.0, lean=1.5, shadow=False), dict(bob=0.5, leg=0.5, lean=2.3, shadow=False), dict(bob=-2.5, leg=-1.0, lean=1.5, shadow=False), dict(bob=0.5, leg=-0.5, lean=2.3, shadow=False)],
        [dict(weapon=-120, bob=-1.5, lean=-2.5, shadow=False), dict(weapon=-70, bob=-2.5, lean=-1, shadow=False), dict(weapon=15, bob=1.5, atk=True, lean=3.5, shadow=False), dict(weapon=40, bob=2.5, atk=True, lean=5, shadow=False)],
        [dict(hurt=True, lean=-3, bob=-1, shadow=False), dict(hurt=True, lean=3, bob=0.5, shadow=False)],
    ]
    for r, fl in enumerate(rows):
        for c, pose in enumerate(fl):
            fr = render_creature(spec, pose, FW, scale=scale, yoff=1.0)
            # aura ring for bosses
            dd = ImageDraw.Draw(fr)
            if c == 0:
                pass
            sheet.paste(fr, (c * FW, r * FW))
    out = f"{IMG}/boss_{cid}.png"
    sheet.save(out)
    return out

# ---------------------------------------------------------------- fairies (64px, 4x2)
FAIRIES = {"fire": ("#ff6a2a", "#ffd24a", "#ffb02a"), "water": ("#3a8ae8", "#a8e8ff", "#4de3ff"),
           "thunder": ("#ffd22a", "#fff6a8", "#b06aff"), "holy": ("#fff0a8", "#ffffff", "#ffcf3a")}

def gen_fairy(elem):
    c1, c2, c3 = FAIRIES[elem]
    FW = 64
    sheet = Image.new("RGBA", (4 * FW, 2 * FW), (0, 0, 0, 0))
    for r in range(2):
        for c in range(4):
            FR = FW * SS
            tmp = Image.new("RGBA", (FR, FR), (0, 0, 0, 0))
            d = ImageDraw.Draw(tmp)
            k = FR / 96.0 * 1.5
            bob = [0, 2.0, 0, -1.5][c] if r == 0 else [-2.5, -3.5, -2.0, -0.5][c]
            cx, cy = 48.0, 44.0 + bob
            ow = 2.4 * k
            flap = [0, 1, 0, -1][c]
            for s in (-1, 1):
                poly(d, [((cx + s * 5) * k, (cy - 2) * k), ((cx + s * (22 + flap * 3)) * k, (cy - 18 - flap * 2) * k), ((cx + s * 20) * k, (cy + 4) * k), ((cx + s * 10) * k, (cy + 8) * k)], hexc(c2, 210), hexc(c1), ow)
            # glow
            ell(d, cx * k, cy * k, 17 * k, 17 * k, hexc(c1, 70))
            ell(d, cx * k, cy * k, 12 * k, 12 * k, hexc(c1), OUT, ow)
            ell(d, (cx - 3.5) * k, (cy - 3.5) * k, 4.5 * k, 4.5 * k, hexc(c2), None)
            for s in (-1, 1):
                ell(d, (cx + s * 4.2) * k, (cy + 0.5) * k, 2.6 * k, 3.2 * k, (255, 255, 255, 255), OUT, ow * 0.45)
                ell(d, (cx + s * 4.2 + 0.5) * k, (cy + 0.8) * k, 1.3 * k, 1.9 * k, (25, 15, 35, 255), None)
            if r == 1:
                star(d, (cx + 13) * k, (cy - 10 + c) * k, 3.4 * k, 1.5 * k, 4, hexc(c3), None, 0, rot=0.4 + c)
            fr = tmp.resize((FW, FW), Image.LANCZOS)
            sheet.paste(fr, (c * FW, r * FW))
    out = f"{IMG}/fairy_{elem}.png"
    sheet.save(out)
    return out

# ---------------------------------------------------------------- run
if __name__ == "__main__":
    import sys
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    if what in ("all", "players"):
        for cid in PLAYER_SPECS:
            print(gen_player(cid), flush=True)
    if what in ("all", "mobs"):
        for mid, spec in MONSTERS.items():
            gen_creature_sheet("mon", mid, spec, 96, scale=1.0)
        print("monsters:", len(MONSTERS), flush=True)
    if what in ("all", "bosses"):
        for bid in BOSSES:
            print(gen_boss(bid), flush=True)
    if what in ("all", "fairies"):
        for e in FAIRIES:
            print(gen_fairy(e), flush=True)
    print("SPRITES_DONE", flush=True)
