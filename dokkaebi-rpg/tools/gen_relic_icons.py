#!/usr/bin/env python3
"""도깨비전: 여명록 v1.0.0 — 신기(神器) 6종 + 신기 조각 아이콘 생성 (128x128 PNG)."""
import math
from PIL import Image, ImageDraw, ImageFilter

S = 512  # 작업 해상도 (4x 다운샘플)
OUT = "/workspace/work/dokkaebi-rpg/assets/img/"


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def medallion(base_col, ring_col=(236, 194, 94), glow_col=None):
    """어두운 원형 메달리온 + 금빛 링 + 내부 글로우"""
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx, cy = S // 2, S // 2
    # 바깥 링
    d.ellipse([cx - 244, cy - 244, cx + 244, cy + 244], fill=(ring_col[0], ring_col[1], ring_col[2], 255))
    d.ellipse([cx - 228, cy - 228, cx + 228, cy + 228], fill=(38, 30, 40, 255))
    # 내부 라디얼 그라디언트 (원심 → 중심 밝게)
    inner = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    di = ImageDraw.Draw(inner)
    for r in range(224, 0, -4):
        t = 1.0 - r / 224.0
        c = lerp(tuple(int(v * 0.24) for v in base_col), base_col, t ** 1.4)
        di.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(c[0], c[1], c[2], 255))
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).ellipse([cx - 224, cy - 224, cx + 224, cy + 224], fill=255)
    img.paste(inner, (0, 0), mask)
    # 내부 링 하이라이트
    d = ImageDraw.Draw(img)
    d.ellipse([cx - 224, cy - 224, cx + 224, cy + 224], outline=(255, 255, 255, 46), width=6)
    if glow_col is not None:
        g = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        dg = ImageDraw.Draw(g)
        dg.ellipse([cx - 120, cy - 120, cx + 120, cy + 120], fill=(glow_col[0], glow_col[1], glow_col[2], 105))
        g = g.filter(ImageFilter.GaussianBlur(34))
        img.alpha_composite(g)
    return img


def add_glow(img, col, blur=14, alpha=150, shapes=None):
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dl = ImageDraw.Draw(layer)
    if shapes:
        for fn in shapes:
            fn(dl)
    else:
        dl.ellipse([136, 136, 376, 376], fill=(col[0], col[1], col[2], alpha))
    layer = layer.filter(ImageFilter.GaussianBlur(blur))
    img.alpha_composite(layer)


def star(img, cx, cy, r, col, points=4):
    d = ImageDraw.Draw(img)
    pts = []
    for i in range(points * 2):
        ang = -math.pi / 2 + i * math.pi / points
        rr = r if i % 2 == 0 else r * 0.28
        pts.append((cx + math.cos(ang) * rr, cy + math.sin(ang) * rr))
    d.polygon(pts, fill=col)


def finalize(img, name):
    out = img.resize((128, 128), Image.LANCZOS)
    out.save(OUT + name)
    print("wrote", OUT + name)


# 1. 여명의 옥새 — 옥빛 인장 + 떠오르는 여명
def icon_dawn_seal():
    img = medallion((46, 150, 116), glow_col=(255, 196, 84))
    d = ImageDraw.Draw(img)
    # 여명 태양 반원 + 광선
    d.pieslice([146, 200, 366, 420], 180, 360, fill=(255, 205, 96, 235))
    for k in range(7):
        a = math.pi + (k + 0.5) / 7.0 * math.pi
        x1, y1 = 256 + math.cos(a) * 92, 256 + math.sin(a) * 92
        x2, y2 = 256 + math.cos(a) * 138, 256 + math.sin(a) * 138
        d.line([x1, y1, x2, y2], fill=(255, 226, 140, 220), width=10)
    add_glow(img, (255, 205, 100), 18, 120)
    # 옥새 몸체 (둥근 사각) + 상단 손잡이
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([186, 268, 326, 396], radius=22, fill=(54, 214, 160, 255), outline=(18, 92, 66, 255), width=8)
    d.rounded_rectangle([198, 280, 314, 384], radius=14, outline=(180, 255, 228, 150), width=5)
    # 손잡이 (금빛)
    d.ellipse([220, 216, 292, 288], fill=(255, 214, 110, 255), outline=(150, 100, 26, 255), width=8)
    d.ellipse([242, 238, 270, 266], fill=(255, 246, 200, 255))
    # 인장 글자(기하 문양)
    d.line([222, 316, 290, 316], fill=(14, 84, 60, 255), width=10)
    d.line([256, 302, 256, 366], fill=(14, 84, 60, 255), width=10)
    d.line([228, 352, 284, 352], fill=(14, 84, 60, 255), width=10)
    star(img, 348, 176, 26, (255, 240, 190, 235))
    finalize(img, "relic_dawn_seal.png")


# 2. 청룡의 여의주 — 푸른 구슬 + 용 소용돌이
def icon_dragon_orb():
    img = medallion((40, 104, 168), glow_col=(86, 200, 255))
    add_glow(img, (90, 210, 255), 20, 160)
    d = ImageDraw.Draw(img)
    # 구슬
    d.ellipse([166, 166, 346, 346], fill=(86, 196, 255, 255), outline=(18, 66, 128, 255), width=8)
    # 구슬 그라디언트 하이라이트
    d.ellipse([190, 190, 322, 322], fill=(140, 228, 255, 190))
    d.ellipse([204, 200, 268, 264], fill=(232, 250, 255, 235))
    # 용 소용돌이 (두 갈래 곡선)
    d.arc([110, 196, 402, 400], 0, 90, fill=(28, 86, 150, 255), width=22)
    d.arc([110, 196, 402, 400], 180, 270, fill=(28, 86, 150, 255), width=22)
    d.arc([128, 214, 384, 382], 20, 130, fill=(210, 244, 255, 220), width=10)
    d.arc([128, 214, 384, 382], 200, 290, fill=(210, 244, 255, 220), width=10)
    # 구름 점
    for (x, y, r) in [(156, 168, 15), (364, 176, 12), (372, 350, 15), (140, 352, 11)]:
        d.ellipse([x - r, y - r, x + r, y + r], fill=(206, 242, 255, 225))
    star(img, 232, 222, 22, (255, 255, 255, 245))
    finalize(img, "relic_dragon_orb.png")


# 3. 삼족오의 깃털 — 붉은 금빛 깃털 + 해
def icon_crow_feather():
    img = medallion((150, 62, 30), glow_col=(255, 150, 60))
    # 배경 태양 원
    add_glow(img, (255, 170, 70), 22, 150)
    d = ImageDraw.Draw(img)
    d.ellipse([286, 104, 396, 214], fill=(255, 196, 86, 225))
    for k in range(8):
        a = k * math.pi / 4 + 0.2
        d.line([341 + math.cos(a) * 62, 159 + math.sin(a) * 62, 341 + math.cos(a) * 86, 159 + math.sin(a) * 86], fill=(255, 220, 130, 200), width=9)
    # 깃털 외곽: 깃촉(250,400)->(356,112) 축에 좌우 깃가지가 톱니처럼 붙은 형태
    ax0, ay0 = 250.0, 400.0
    ax1, ay1 = 356.0, 112.0
    dx, dy = ax1 - ax0, ay1 - ay0
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    nx, ny = -uy, ux  # 왼쪽 법선
    def axis(t):
        return ax0 + dx * t, ay0 + dy * t
    def barb(t, side, width):
        px, py = axis(t)
        # 깃가지 끝은 위쪽(+t)으로 살짝 꺾임
        return px + nx * side * width + ux * 26.0, py + ny * side * width + uy * 26.0
    pts = [axis(0.0)]
    ts = [0.10, 0.20, 0.30, 0.40, 0.50, 0.60, 0.70, 0.79, 0.87, 0.93]
    for i, t in enumerate(ts):
        w = 78.0 * math.sin(math.pi * min(1.0, t * 1.08)) + 10.0
        pts.append(barb(t, 1, w))
        if i < len(ts) - 1:
            t2 = (t + ts[i + 1]) * 0.5
            px, py = axis(t2)
            pts.append((px + nx * 1 * w * 0.72, py + ny * 1 * w * 0.72))
    pts.append((ax1, ay1))
    for i, t in enumerate(reversed(ts)):
        w = 78.0 * math.sin(math.pi * min(1.0, t * 1.08)) + 10.0
        pts.append(barb(t, -1, w))
        if i < len(ts) - 1:
            t2 = (t + ts[len(ts) - 2 - i]) * 0.5
            px, py = axis(t2)
            pts.append((px - nx * 1 * w * 0.72, py - ny * 1 * w * 0.72))
    d.polygon(pts, fill=(255, 112, 48, 255))
    # 안쪽 밝은 깃
    pts_in = [axis(0.06)]
    for t in ts:
        w = (78.0 * math.sin(math.pi * min(1.0, t * 1.08)) + 10.0) * 0.55
        px, py = axis(t)
        pts_in.append((px + nx * w, py + ny * w))
    pts_in.append((ax1, ay1))
    for t in reversed(ts):
        w = (78.0 * math.sin(math.pi * min(1.0, t * 1.08)) + 10.0) * 0.55
        px, py = axis(t)
        pts_in.append((px - nx * w, py - ny * w))
    d.polygon(pts_in, fill=(255, 188, 88, 240))
    # 깃촉
    d.line([ax0, ay0, ax1, ay1], fill=(255, 238, 180, 255), width=13)
    # 깃가지 결
    for t in ts[:-1]:
        w = 78.0 * math.sin(math.pi * min(1.0, t * 1.08)) + 10.0
        px, py = axis(t)
        d.line([px, py, px + nx * w * 0.9 + ux * 22.0, py + ny * w * 0.9 + uy * 22.0], fill=(255, 222, 150, 170), width=5)
        d.line([px, py, px - nx * w * 0.9 + ux * 22.0, py - ny * w * 0.9 + uy * 22.0], fill=(255, 222, 150, 170), width=5)
    # 불꽃 점
    for (x, y, r) in [(160, 250, 10), (168, 324, 8), (338, 356, 9), (390, 300, 7)]:
        d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 214, 120, 230))
    star(img, 156, 170, 20, (255, 240, 190, 235))
    finalize(img, "relic_crow_feather.png")


# 4. 도깨비 감투 — 보랏빛 도깨비 모자
def icon_dokkaebi_hat():
    img = medallion((92, 54, 138), glow_col=(190, 120, 255))
    add_glow(img, (180, 120, 255), 22, 130)
    d = ImageDraw.Draw(img)
    # 챙 (넓은 타원)
    d.ellipse([112, 300, 400, 380], fill=(64, 34, 104, 255), outline=(232, 196, 110, 255), width=10)
    # 모자 원뿔 (약간 꺾인 도깨비 모자)
    cone = [(140, 322), (256, 118), (300, 132), (322, 196), (372, 322), (256, 356)]
    d.polygon(cone, fill=(96, 56, 150, 255))
    d.polygon([(140, 322), (256, 118), (300, 132), (322, 196), (372, 322), (256, 356)], outline=(232, 196, 110, 255))
    d.line([(140, 322), (256, 118), (300, 132), (322, 196), (372, 322), (256, 356), (140, 322)], fill=(240, 204, 120, 255), width=10)
    # 모자 띠
    d.rounded_rectangle([152, 292, 360, 330], radius=16, fill=(240, 196, 96, 255))
    # 뿔 장식
    d.polygon([(232, 150), (196, 92), (256, 128)], fill=(255, 214, 120, 255))
    d.polygon([(290, 146), (332, 92), (268, 126)], fill=(255, 214, 120, 255))
    # 매듭 구슬
    d.ellipse([238, 296, 274, 332], fill=(255, 236, 170, 255), outline=(150, 104, 32, 255), width=6)
    # 반짝임
    star(img, 350, 176, 22, (236, 220, 255, 235))
    star(img, 160, 190, 16, (236, 220, 255, 215))
    d = ImageDraw.Draw(img)
    for (x, y, r) in [(388, 236, 8), (128, 262, 7), (310, 388, 7)]:
        d.ellipse([x - r, y - r, x + r, y + r], fill=(220, 180, 255, 235))
    finalize(img, "relic_dokkaebi_hat.png")


# 5. 만파식적 피리 — 대나무 피리 + 파도
def icon_wave_flute():
    img = medallion((24, 92, 128), glow_col=(80, 200, 255))
    d = ImageDraw.Draw(img)
    # 파도 곡선 (배경)
    for k, col in enumerate([(70, 178, 236, 210), (140, 224, 255, 200)]):
        off = k * 30
        for yy in range(230 + off, 420, 64):
            d.arc([96 - off, yy - 40, 236 - off, yy + 40], 190, 350, fill=col, width=14)
            d.arc([216 - off, yy - 40, 356 - off, yy + 40], 190, 350, fill=col, width=14)
            d.arc([336 - off, yy - 40, 476 - off, yy + 40], 190, 350, fill=col, width=14)
    # 피리 본체 (대각선)
    a = (150, 388)
    b = (372, 118)
    dx, dy = b[0] - a[0], b[1] - a[1]
    L = math.hypot(dx, dy)
    nx, ny = -dy / L, dx / L
    w = 30
    p1 = (a[0] + nx * w, a[1] + ny * w)
    p2 = (b[0] + nx * w, b[1] + ny * w)
    p3 = (b[0] - nx * w, b[1] - ny * w)
    p4 = (a[0] - nx * w, a[1] - ny * w)
    d.polygon([p1, p2, p3, p4], fill=(214, 166, 86, 255))
    d.line([p1, p2], fill=(255, 226, 160, 255), width=8)
    d.line([p4, p3], fill=(130, 88, 36, 255), width=8)
    # 대나무 마디
    for t in [0.2, 0.42, 0.64, 0.86]:
        mx, my = a[0] + dx * t, a[1] + dy * t
        d.line([mx + nx * (w + 4), my + ny * (w + 4), mx - nx * (w + 4), my - ny * (w - 4)], fill=(120, 78, 30, 255), width=8)
    # 지공
    for t in [0.3, 0.5, 0.7]:
        mx, my = a[0] + dx * t, a[1] + dy * t
        d.ellipse([mx - 10, my - 10, mx + 10, my + 10], fill=(56, 34, 16, 255))
    # 취구 쪽 장식
    d.ellipse([a[0] - 14, a[1] - 14, a[0] + 14, a[1] + 14], fill=(255, 214, 120, 255))
    # 음표 대신 빛 점
    star(img, 356, 196, 20, (210, 242, 255, 235))
    finalize(img, "relic_wave_flute.png")


# 6. 태고의 천경 — 팔각 거울
def icon_heaven_mirror():
    img = medallion((58, 66, 104), glow_col=(200, 214, 255))
    add_glow(img, (190, 206, 255), 20, 140)
    d = ImageDraw.Draw(img)
    # 팔각 거울 테두리
    def octagon(cx, cy, r):
        return [(cx + math.cos(math.pi / 8 + i * math.pi / 4) * r, cy + math.sin(math.pi / 8 + i * math.pi / 4) * r) for i in range(8)]
    d.polygon(octagon(256, 256, 168), fill=(236, 224, 186, 255))
    d.polygon(octagon(256, 256, 144), fill=(122, 176, 224, 255))
    d.polygon(octagon(256, 256, 118), fill=(176, 224, 248, 255))
    # 거울 대각 하이라이트
    d.polygon([(200, 300), (300, 200), (352, 236), (236, 348)], fill=(240, 252, 255, 190))
    d.polygon(octagon(256, 256, 118), outline=(255, 255, 255, 150))
    # 중심 별 + 광선
    star(img, 256, 256, 78, (255, 252, 236, 245))
    star(img, 256, 256, 44, (180, 226, 255, 255))
    d = ImageDraw.Draw(img)
    for k in range(8):
        a = k * math.pi / 4
        d.line([256 + math.cos(a) * 96, 256 + math.sin(a) * 96, 256 + math.cos(a) * 128, 256 + math.sin(a) * 128], fill=(46, 54, 92, 220), width=7)
    star(img, 356, 164, 18, (255, 255, 255, 235))
    finalize(img, "relic_heaven_mirror.png")


# 7. 신기 조각 — 금빛/옥빛 결정 파편
def icon_relic_shard():
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    g = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(g).ellipse([136, 136, 376, 376], fill=(255, 214, 110, 120))
    img.alpha_composite(g.filter(ImageFilter.GaussianBlur(30)))
    d = ImageDraw.Draw(img)
    # 원형 어두운 베이스
    d.ellipse([52, 52, 460, 460], fill=(42, 34, 28, 235), outline=(236, 194, 94, 255), width=14)
    # 결정 파편
    shard = [(256, 102), (344, 214), (306, 392), (256, 420), (196, 372), (168, 226)]
    d.polygon(shard, fill=(255, 214, 110, 255))
    d.polygon([(256, 102), (344, 214), (256, 262)], fill=(255, 244, 196, 255))
    d.polygon([(256, 102), (168, 226), (256, 262)], fill=(255, 228, 148, 255))
    d.polygon([(256, 262), (344, 214), (306, 392), (256, 420)], fill=(214, 160, 66, 255))
    d.polygon([(256, 262), (168, 226), (196, 372), (256, 420)], fill=(176, 118, 46, 255))
    d.line([(256, 102), (256, 420)], fill=(255, 250, 224, 150), width=6)
    star(img, 350, 150, 24, (255, 250, 220, 235))
    finalize(img, "relic_shard.png")


if __name__ == "__main__":
    icon_dawn_seal()
    icon_dragon_orb()
    icon_crow_feather()
    icon_dokkaebi_hat()
    icon_wave_flute()
    icon_heaven_mirror()
    icon_relic_shard()
