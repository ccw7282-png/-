#!/usr/bin/env python3
"""크로노 블레이드 v0.3.0 — AI 엠블럼 아이콘 시트(4x4) 슬라이싱 → 투명 PNG 128px
입력: art_src/ai_icons/sheet_test.png (스킬 1), sheet_2.png (스킬 2 / 패시브 / 평타 / 대시), sheet_3_equip.png (장비·아이템)
출력: assets/img/<name>.png (128×128 RGBA, 원형 메달 바깥은 투명)
"""
import os
from collections import deque
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art_src", "ai_icons")
OUT = os.path.join(ROOT, "assets", "img")

SHEETS = {
    "sheet_test.png": {
        (0, 0): "skill_slash", (0, 1): "skill_psyball", (0, 2): "skill_chain", (0, 3): "skill_tornado",
        (1, 0): "skill_shield_rush", (1, 1): "skill_cross", (1, 2): "skill_grenade", (1, 3): "skill_blood",
        (2, 0): "skill_teleport", (2, 1): "skill_spin", (2, 2): "skill_archangel", (2, 3): "skill_cure",
        (3, 1): "skill_mental",
    },
    "sheet_2.png": {
        (0, 0): "skill_charge", (0, 1): "skill_crash", (0, 2): "skill_double", (0, 3): "skill_knuckle",
        (1, 0): "skill_flash", (1, 1): "skill_laser", (1, 2): "skill_judgment", (1, 3): "passive_att",
        (2, 0): "passive_def", (2, 1): "passive_hp", (2, 2): "passive_potion", (2, 3): "passive_gold",
        (3, 0): "passive_stat", (3, 1): "icon_attack", (3, 2): "icon_dash",
    },
    "sheet_3_equip.png": {
        (0, 0): "eq_weapon_red", (0, 1): "eq_weapon_luka", (0, 2): "eq_weapon_arin", (0, 3): "eq_weapon_teo",
        (1, 0): "eq_helmet", (1, 1): "eq_armor", (1, 2): "eq_gloves", (1, 3): "eq_boots",
        (2, 0): "eq_accessory", (2, 1): "icon_stone_red", (2, 2): "icon_stone_blue", (2, 3): "icon_potion_hp",
        (3, 0): "icon_potion_sp", (3, 1): "icon_scroll", (3, 2): "icon_revive", (3, 3): "icon_box",
    },
}

THR = 26  # 배경(검정) 판정 임계값


def cut_medallion(cell: Image.Image) -> Image.Image:
    """검정 배경을 가장자리부터 플러드필해 투명 처리하고 메달 영역만 정사각 크롭."""
    rgb = cell.convert("RGB")
    w, h = rgb.size
    px = rgb.load()
    bg = [[False] * w for _ in range(h)]
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if max(px[x, y]) < THR and not bg[y][x]:
                bg[y][x] = True; q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if max(px[x, y]) < THR and not bg[y][x]:
                bg[y][x] = True; q.append((x, y))
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and not bg[ny][nx] and max(px[nx, ny]) < THR:
                bg[ny][nx] = True; q.append((nx, ny))
    mask = Image.new("L", (w, h), 255)
    mp = mask.load()
    for y in range(h):
        for x in range(w):
            if bg[y][x]:
                mp[x, y] = 0
    mask = mask.filter(ImageFilter.GaussianBlur(0.9))
    out = rgb.convert("RGBA")
    out.putalpha(mask)
    bbox = out.getbbox()
    if bbox:
        out = out.crop(bbox)
    # 정사각 패딩 후 128px 리사이즈
    side = max(out.size)
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.paste(out, ((side - out.size[0]) // 2, (side - out.size[1]) // 2), out)
    return sq.resize((128, 128), Image.LANCZOS)


def main() -> None:
    n = 0
    for sheet_name, mapping in SHEETS.items():
        path = os.path.join(SRC, sheet_name)
        sheet = Image.open(path).convert("RGB")
        cw, ch = sheet.size[0] // 4, sheet.size[1] // 4
        for (r, c), name in mapping.items():
            cell = sheet.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch))
            icon = cut_medallion(cell)
            icon.save(os.path.join(OUT, name + ".png"))
            n += 1
    print("icons written:", n)


if __name__ == "__main__":
    main()
