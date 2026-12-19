class_name Ui
extends RefCounted
## 공통 색상 / 폰트 / 즉시 그리기 헬퍼

const GOLD := Color("ecc25e")
const GOLD_DIM := Color("a17d33")
const CRIMSON := Color("c93a2e")
const CRIMSON_DARK := Color("6e1a16")
const INK := Color(0.055, 0.042, 0.038, 0.92)
const INK_LIGHT := Color(0.13, 0.10, 0.085, 0.94)
const TEXT := Color("f3e9d2")
const TEXT_DIM := Color("b9ac97")
const GREEN := Color("5fd07a")
const BLUE := Color("5aa9ff")
const RED := Color("ff5a4d")

static var _sans: Font
static var _serif: Font
static var _sb_cache := {}

static func sans() -> Font:
	if _sans == null:
		_sans = load("res://assets/fonts/NotoSansKR.ttf")
	return _sans

static func serif() -> Font:
	if _serif == null:
		_serif = load("res://assets/fonts/NotoSerifKR.ttf")
	return _serif

static func sb(bg: Color, border: Color = Color(0, 0, 0, 0), radius: int = 10, bw: int = 0, shadow: int = 0) -> StyleBoxFlat:
	var key := "%s|%s|%d|%d|%d" % [bg.to_html(), border.to_html(), radius, bw, shadow]
	if _sb_cache.has(key):
		return _sb_cache[key]
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	if shadow > 0:
		s.shadow_color = Color(0, 0, 0, 0.45)
		s.shadow_size = shadow
	# 캐시 상한: 펄스/글로우 등 매 프레임 변하는 색을 무한정 쌓지 않는다 (GPU 리소스 누수 방지)
	if _sb_cache.size() < 512:
		_sb_cache[key] = s
	return s

static func panel(ci: CanvasItem, rect: Rect2, bg: Color = INK, border: Color = GOLD_DIM, radius: int = 12, bw: int = 2, shadow: int = 0) -> void:
	ci.draw_style_box(sb(bg, border, radius, bw, shadow), rect)

static func ctext(ci: CanvasItem, rect: Rect2, text: String, size: int, color: Color = TEXT, font: Font = null, outline: int = 0, outline_color: Color = Color(0, 0, 0, 0.85)) -> void:
	if font == null:
		font = sans()
	var asc := font.get_ascent(size)
	var desc := font.get_descent(size)
	var y := rect.position.y + (rect.size.y - (asc + desc)) * 0.5 + asc
	if outline > 0:
		ci.draw_string_outline(font, Vector2(rect.position.x, y), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size, outline, outline_color)
	ci.draw_string(font, Vector2(rect.position.x, y), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size, color)

static func ltext(ci: CanvasItem, pos: Vector2, text: String, size: int, color: Color = TEXT, font: Font = null, outline: int = 0, outline_color: Color = Color(0, 0, 0, 0.85)) -> void:
	if font == null:
		font = sans()
	var y := pos.y + font.get_ascent(size)
	if outline > 0:
		ci.draw_string_outline(font, Vector2(pos.x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, outline_color)
	ci.draw_string(font, Vector2(pos.x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

static func rtext(ci: CanvasItem, pos: Vector2, text: String, size: int, color: Color = TEXT, font: Font = null, outline: int = 0, outline_color: Color = Color(0, 0, 0, 0.85)) -> void:
	if font == null:
		font = sans()
	var y := pos.y + font.get_ascent(size)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if outline > 0:
		ci.draw_string_outline(font, Vector2(pos.x - w, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, outline_color)
	ci.draw_string(font, Vector2(pos.x - w, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

static func bar(ci: CanvasItem, rect: Rect2, frac: float, fill: Color, bg: Color = Color(0.03, 0.02, 0.02, 0.85), radius: int = 6) -> void:
	frac = clampf(frac, 0.0, 1.0)
	ci.draw_style_box(sb(bg, Color(0, 0, 0, 0.7), radius, 1), rect)
	if frac > 0.004:
		var w := maxf(rect.size.x * frac, float(radius * 2) if frac * rect.size.x > radius * 2 else frac * rect.size.x)
		ci.draw_style_box(sb(fill, fill.lightened(0.25), radius, 0), Rect2(rect.position, Vector2(w, rect.size.y)))

static func button(ci: CanvasItem, rect: Rect2, text: String, opts: Dictionary = {}) -> void:
	var disabled: bool = opts.get("disabled", false)
	var primary: bool = opts.get("primary", false)
	var size: int = opts.get("size", 22)
	var bg := Color(0.58, 0.13, 0.10, 0.96) if primary else Color(0.14, 0.11, 0.09, 0.95)
	var border := GOLD if primary else GOLD_DIM
	if disabled:
		bg = Color(0.12, 0.11, 0.10, 0.8); border = Color(0.3, 0.28, 0.25)
	panel(ci, rect, bg, border, 10, 2, 3)
	var col := Color(0.55, 0.52, 0.48) if disabled else (GOLD if primary else TEXT)
	ctext(ci, rect, text, size, col)

static func fmt(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	out = s + out
	return ("-" if n < 0 else "") + out

static var _tex_cache := {}

## 텍스처는 반드시 _draw() 밖에서 미리 로드한다 (웹 GL Compatibility 에서 draw 중 첫 load 시 흰색으로 그려지는 문제 방지)
static func texture(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	_tex_cache[path] = t
	return t

static func warmup() -> void:
	sans()
	serif()
	var d := DirAccess.open("res://assets/img")
	if d != null:
		for f in d.get_files():
			var fn := f
			if fn.ends_with(".import"):
				fn = fn.substr(0, fn.length() - 7)
			elif fn.ends_with(".remap"):
				fn = fn.substr(0, fn.length() - 6)
			if fn.ends_with(".png") or fn.ends_with(".jpg") or fn.ends_with(".jpeg"):
				texture("res://assets/img/" + fn)
