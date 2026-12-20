#!/usr/bin/env python3
"""크로노 블레이드 v0.2.0 — AI 아트 대량 생성 (images CLI)
- 영웅 4직업 idle/atk (class_*.png 참조 --edit), NPC 6종, 보스 13종, 몬스터 50종, 오브젝트 16종, 타일(ground/path) 22종
- 원본은 art_src/ai_raw/v2/<name>.png 로 저장 (processed 스크립트가 투명화/리사이즈/시트 합성)
사용: python3 gen_ai_v2.py [--workers 4] [names...]  (names 없으면 전체 중 미생성분)
"""
import subprocess, os, sys, time, concurrent.futures, json

ROOT = "/workspace/work/zenonia-rpg"
RAW = f"{ROOT}/art_src/ai_raw/v2"
IMG = f"{ROOT}/assets/img"
os.makedirs(RAW, exist_ok=True)

STYLE = ("classic Korean mobile 2D action RPG style, chibi SD proportions about 2.5 heads tall, thick bold dark outlines, "
         "vibrant saturated colors, crisp cel shading and glossy highlights, cartoon fantasy, clean readable silhouette")
BG = "isolated on a plain flat solid light gray background, centered, full body visible head to toe, no shadow, no text, no logo, no UI, no watermark"
BOSSBG = "isolated on a plain flat solid light gray background, centered, full body visible top to bottom, no shadow, no text, no logo, no UI, no watermark"
TILE = ("Seamless tileable top-down 2D RPG ground texture, {}, hand-painted cartoon mobile game style, "
        "vivid colors, soft cel shading, rich fine detail, orthographic top-down view, flat even lighting, "
        "no grid lines, no tile borders, no text, no UI, no objects, no characters, no shadows")
OBJ = ("2D RPG field object game sprite, {}, top-down 2.5D three-quarter view, chibi cartoon fantasy, thick bold dark outlines, "
       "vibrant saturated colors, cel shading, crisp highlights, full object centered, " + BG)

JOBS = {}

def add(name, prompt, edit=None):
    JOBS[name] = {"prompt": prompt, "edit": edit}

# ---------------------------------------------------------------- 영웅 4직업 (선택 화면 SD 일러스트와 동일 캐릭터)
HERO_DESC = {
    "red": "red-haired berserker boy with spiky crimson hair, red scarf, brown leather armor with iron pauldrons, wielding a huge red steel greatsword",
    "luka": "sandy-brown-haired gunner boy with yellow goggles on forehead, orange aviator jacket, utility belt, wielding twin silver-and-brass pistols",
    "arin": "long dark-blue-haired arcane fist mage girl in violet and teal robe with gold trim, glowing cyan psychic orbs floating around her hands",
    "teo": "blond holy paladin knight in shining white-gold armor with winged helmet, holding a golden mace and a large white-gold sun-emblem kite shield",
}
for cls, desc in HERO_DESC.items():
    add(f"hero_{cls}_idle",
        f"Full body chibi SD in-game battle sprite of the same {desc}, compact 2.5-head-tall proportions, simplified clean cel shading for an in-game sprite, "
        f"standing in a neutral ready stance facing slightly right,{BG}",
        edit=f"{IMG}/class_{cls}.png")
    add(f"hero_{cls}_atk",
        f"Full body chibi SD in-game battle sprite of the same {desc}, compact 2.5-head-tall proportions, simplified clean cel shading for an in-game sprite, "
        f"dynamic attack pose lunging to the right mid-swing with the weapon swung forward and a fierce determined expression,{BG}",
        edit=f"{IMG}/class_{cls}.png")

# ---------------------------------------------------------------- NPC 6종
NPC_DESC = {
    "smith": "burly cheerful dwarf-like blacksmith with a huge brown leather apron, braided orange beard, red bandana, resting a giant forge hammer on his shoulder",
    "shop": "cheerful young merchant girl with a green dress and cream apron, a coin pouch on her belt, holding a small wooden basket of colorful potion bottles",
    "elder": "wise old village chief with a long white beard, purple and gold robe, holding a gnarled wooden staff topped with a glowing lantern",
    "tower": "mysterious time-rift guardian in a blue and teal hooded robe with gold trim, glowing cyan eyes, floating hourglass in one hand and a small clock halo",
    "save": "glowing cyan memory crystal cluster rising from an ornate ancient stone pedestal carved with golden runes, magical sparkles floating around",
    "hellguide": "crimson and black hooded dimension guide with a horned bone mask, purple glowing lantern staff, tattered dark cloak",
    "black": "shady hooded black market dealer merchant with a dark purple cloak, sly grin, gold chains and a heavy lockbox filled with glowing purple gems and rare weapons slung on his back",
}
for k, d in NPC_DESC.items():
    add(f"npc_{k}", f"Full body 2D RPG NPC character sprite, {STYLE}, {d}, front view, {BG}")

# ---------------------------------------------------------------- 보스 13종
BOSS_DESC = {
    "megaroks": "colossal one-eyed rock ogre tyrant of the mines, craggy boulder body with glowing molten orange cracks, wielding a massive mining pickaxe, iron helmet",
    "lampire": "giant carnivorous vampire-mantis plant monster of the thorn forest, dark green chitin armor, thorny vines and red glowing maw with fangs, leaf wings",
    "roadagon": "towering twilight knight in dark purple horned armor with a tattered violet cape, wielding a huge cursed greatsword glowing violet, helmet with glowing eyes",
    "radgal": "colossal lava demon incarnation made of magma and black obsidian armor, blazing orange magma cracks, huge horned head and flaming fists",
    "kenkai": "twin red-skinned demon brothers standing back to back, one wielding a fiery curved blade and the other a burning fire orb, matching dark armor and horns",
    "bardan": "menacing lich archmage master of the grand magic circle, purple hooded robe with gold trim, skull-like face, floating glowing purple magic circle and orb",
    "tartalos": "fallen demon overlord with huge dark violet feathered wings, jagged halo of broken light, black and purple armor, wielding a long dark spear with crimson glow",
    "basmoth": "wasteland demon lord in magenta and black spiked armor, massive curved horns, glowing pink eyes, wielding a giant double-headed battle axe",
    "bahager": "golden-armored seal gatekeeper colossus, heavy ornate golden plate armor with chains, giant tower shield with seal emblem and a massive golden warhammer",
    "kumgar": "massive earth guardian golem of the sealed land, body of dark basalt rock and maroon crystal armor, huge stone gauntlets, glowing green core, ancient rune crown",
    "jerbatos": "corrupt high priest final boss in tattered crimson and black robes, dark broken halo, gaunt pale face with glowing red eyes, staff with a ghastly purple flame and spectral wings",
    "morge": "hooded reaper butcher of the forsaken graveyard, black tattered cloak, skull mask with burning red eyes, wielding a gigantic bloodstained cleaver",
    "tower_guardian": "ethereal blue time guardian construct, floating armored spectral knight with a giant clock-gear halo, glowing cyan body, wielding a crystal spear and hourglass shield",
}
for k, d in BOSS_DESC.items():
    add(f"boss_{k}", f"Full body 2D mobile RPG boss monster illustration, {STYLE}, huge menacing {d}, {BOSSBG}")

# ---------------------------------------------------------------- 몬스터 50종
MON_DESC = {
    "zombie_miner": "undead miner zombie with a rusty pickaxe, tattered blue miner overalls, glowing yellow eyes and a candle helmet",
    "zombie_farmer": "undead farmer zombie in a ragged straw hat and brown overalls holding a pitchfork",
    "demon_scout": "small horned red imp scout with a dagger and brown leather hood",
    "prisoner": "chained zombie prisoner in torn gray prison rags with heavy shackles",
    "franken": "stitched frankenstein brute monster with green skin, neck bolts and a tattered dark jacket",
    "demon_spider": "giant black and purple demonic spider with glowing red eyes and spiked legs",
    "poison_slime": "bubbling purple poison slime blob with skull bubbles and green toxic glow",
    "goatman": "bipedal goat-headed demon warrior with curved horns, brown fur and a spear",
    "poison_larva": "segmented purple poisonous larva worm spitting glowing green acid",
    "hell_fly": "giant demonic housefly with fiery orange eyes and tattered wings",
    "hellhound": "black hellhound dog with burning ember mouth and red glowing eyes",
    "venom_frog": "giant venomous frog with purple warts and a glowing green throat sac",
    "bonehead": "living skeleton skull monster with cracked bone armor and a spear",
    "stone_gargoyle": "stone gargoyle monster with folded rocky wings and glowing amber eyes",
    "stone_dragon": "small earth stone dragon with rocky brown scales and crystal horns",
    "stone_golem": "hulking stone golem made of boulders with glowing blue runes",
    "dead_miner": "spectral undead miner ghost still holding a lantern and pickaxe, blue-green glow",
    "evil_prisoner": "menacing zombie convict with an iron mask and chains, glowing red eyes",
    "hallow_orb": "possessed sacred relic jar with a floating ghostly blue flame ghost inside",
    "lizard_soldier": "lizardman soldier with green scales, rusty armor and a spear",
    "hell_prisoner": "hell prisoner demon with burning chains and charred armor",
    "wood_mimic": "wooden mimic treasure chest monster with sharp teeth and a branch tongue",
    "demon_farmer": "red demon farmer with a pitchfork and tattered straw hat",
    "ogre_franken": "huge stitched ogre frankenstein monster with an iron club",
    "hell_spider": "fiery lava spider with an orange glowing abdomen",
    "demon_boom": "living demon bomb imp with a round black body, lit fuse and evil grin",
    "imp": "small red flying fire imp with tiny bat wings and a flame ball",
    "big_eye": "floating giant eyeball monster with tentacles and a purple iris",
    "baphomet": "goat-headed baphomet demon with ram horns and a dark robe",
    "flying_sword": "enchanted floating cursed sword with a glowing purple aura and an eye on the hilt",
    "demon_ranger": "red demon archer ranger in a dark cloak with a burning bow",
    "metal_gargoyle": "steel armored gargoyle with metallic wings and glowing cyan eyes",
    "berserk_croaker": "rage-mad giant armored crocodile beast with open jaws",
    "earth_dragon": "spiky brown earth dragon monster with heavy rock plates",
    "dark_imp": "shadowy black imp with a purple flame and glowing eyes",
    "jewel_mimic": "jewel-encrusted mimic chest monster with crystal teeth and gem eyes",
    "naga_general": "armored serpent naga general with four arms and a trident",
    "demon_sword": "living demonic blade with a jagged edge and fiery eye, floating upright",
    "dark_ent": "dark twisted treant tree monster with glowing purple eyes and thorny branches",
    "devil_assassin": "hooded demon assassin with twin cursed daggers and a red scarf",
    "cyborg_zombie": "cyborg zombie with a metal arm and a glowing red eye",
    "hell_claymore": "enchanted floating hell claymore greatsword wreathed in flames",
    "evil_soldier": "corrupt dark knight soldier in black armor with a halberd",
    "demon_fly": "giant demonic fly with purple wings and a long stinger",
    "cerberus": "three-headed hellhound cerberus with flaming collars",
    "beholder": "floating beholder eye monster with many eye stalks and an open maw",
    "ghost_head": "floating pale ghost head with glowing cyan eyes and a wispy tail",
    "hellfire": "living orb of hellfire with a screaming face, orange-red flame",
    "hellhound_hell": "giant armored hellhound with magma skin and molten chains",
    "wraith": "hooded wraith specter in tattered dark robes with glowing purple scythe hands",
}
for k, d in MON_DESC.items():
    add(f"mon_{k}", f"Full body 2D top-down RPG monster game sprite, {STYLE}, {d}, facing slightly right, {BG}")

# ---------------------------------------------------------------- 타일 (seamless) 11테마 ground/path
TILE_DESC = {
    "village": ("lush bright green grass with tiny clover patches and small yellow and white flowers", "packed light brown dirt road with small pebbles and soft wheel ruts"),
    "mine": ("dark gray rocky cave floor with loose gravel and cracks", "worn brown dirt and gray gravel mine tunnel path"),
    "forest": ("deep green mossy forest grass with fallen autumn leaves and tiny ferns", "earthy forest trail with moss patches and small roots"),
    "canyon": ("dry orange-brown cracked wasteland clay with small stones", "dusty tan flagstone path with sand between stones"),
    "castle": ("polished blue-gray palace stone floor tiles with subtle ornamental diamond pattern", "royal deep crimson carpet with golden filigree border pattern"),
    "volcano": ("dark black basalt volcanic rock with faint glowing orange cracks", "scorched dark ash path with glowing ember seams"),
    "airship": ("riveted dark wood and brass airship deck planking", "polished brass and steel deck walkway plates"),
    "outland": ("desolate gray-purple wasteland dirt with dead grass tufts", "dusty pale cracked wasteland road with scattered pebbles"),
    "sealed": ("ancient dark slate floor with glowing teal runes and geometric carvings", "pale sandstone ritual path with golden inlay lines"),
    "graveyard": ("dark damp graveyard soil with dead grass and small bones", "weathered stone slab path with moss"),
    "tower": ("cosmic indigo obsidian floor with swirling stardust and faint glowing constellations", "glowing pale blue crystal-tile walkway"),
}
for theme, (g, p) in TILE_DESC.items():
    add(f"tile_{theme}_ground", TILE.format(g))
    add(f"tile_{theme}_path", TILE.format(p))

# ---------------------------------------------------------------- 오브젝트 16종
OBJ_DESC = {
    "tree_a": "big lush round-leaf fantasy tree with a thick brown trunk and bright green layered foliage",
    "tree_b": "tall dark green pine tree with layered branches and a brown trunk",
    "tree_dead": "spooky leafless dead twisted tree with claw-like branches",
    "bush": "small flowering bush with green leaves and pink blossoms",
    "rock_a": "gray fantasy boulder cluster with a bit of green moss",
    "crystal": "glowing cyan crystal cluster growing from dark rock",
    "portal": "ancient carved stone portal arch with swirling glowing cyan magic vortex inside and runes on the frame, front view",
    "house_smith": "medieval blacksmith forge cottage with stone chimney, glowing orange furnace window, orange tiled roof, hanging anvil sign and a small water trough",
    "house_shop": "fantasy potion shop cottage with green roof, wooden sign with a potion bottle, crates and colorful bottles by the door",
    "house_small": "small medieval village cottage with cream walls, blue tiled roof and round wooden door",
    "ruin_pillar": "broken ancient stone pillar with glowing carved runes and moss",
    "gravestone": "crooked gray gravestone with a carved skull and moss",
    "lava_vent": "bubbling glowing orange lava vent rock opening with dark basalt rim",
    "tower_obelisk": "floating glowing blue time obelisk with rotating golden clock ring and crystal tip",
    "crate": "stack of wooden barrels and supply crates with metal bands",
    "lantern": "ornate black iron street lamp with warm glowing yellow lantern",
}
for k, d in OBJ_DESC.items():
    add(f"obj_{k}", OBJ.format(d))


def run(name):
    job = JOBS[name]
    out = f"{RAW}/{name}.png"
    if os.path.exists(out) and os.path.getsize(out) > 10000:
        return name, "skip"
    cmd = ["images", job["prompt"], "--out", out]
    if job["edit"]:
        cmd = ["images", job["prompt"], "--edit", job["edit"], "--out", out]
    t = time.time()
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, cwd="/workspace", timeout=280)
        ok = r.returncode == 0 and os.path.exists(out)
        return name, f"{'OK' if ok else 'FAIL'} rc={r.returncode} {time.time()-t:.0f}s {(r.stdout if not ok else '')[-160:]} {r.stderr[-120:]}"
    except subprocess.TimeoutExpired:
        return name, "TIMEOUT"


if __name__ == "__main__":
    args = sys.argv[1:]
    workers = 4
    if "--workers" in args:
        i = args.index("--workers"); workers = int(args[i + 1]); args = args[:i] + args[i + 2:]
    if "--kind" in args:
        i = args.index("--kind"); kind = args[i + 1]; args = args[:i] + args[i + 2:]
        names = [n for n in JOBS if n.startswith(kind + "_")]
    elif args:
        names = args
    else:
        names = [n for n in JOBS if not (os.path.exists(f"{RAW}/{n}.png") and os.path.getsize(f"{RAW}/{n}.png") > 10000)]
    names = [n for n in names if n in JOBS]
    print(f"jobs={len(names)} workers={workers}", flush=True)
    t0 = time.time()
    with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as ex:
        for name, msg in ex.map(run, names):
            print(f"  {name}: {msg}", flush=True)
    print(f"BATCH_DONE {len(names)} jobs in {time.time()-t0:.0f}s", flush=True)
