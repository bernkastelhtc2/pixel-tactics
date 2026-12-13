class_name Sprites
extends RefCounted
## 以程式繪製的像素角色。每個「像素」是 P×P 的方塊。

const P := 2.0

## 12×15 的 Q 版人形，面向右。
const BODY := [
	"...oooooo...",
	"..ohhhhhhho.",
	".ohhhhhhhhho",
	".ohhsssssso.",
	".ohsssesseo.",
	".ohsssssso..",
	"..oossssoo..",
	"..obbbbbbo..",
	".obbBbbbbbo.",
	".osbBbbbbso.",
	"..obBbbbbo..",
	"..oBBBBBBo..",
	"..olloollo..",
	"..olloollo..",
	"..oooooooo..",
]

const WING := [
	"oo.........",
	"offo.......",
	".offFo.....",
	"..offFFo...",
	"...offFFFo.",
	"....oooooo.",
]

const OUTLINE := Color("1c1424")
const SKIN := Color("f6d3b3")
const EYE := Color("2a1e3a")

## 每名角色的配色：hair, body, accent
const LOOKS := {
	"lise":  {"hair": Color("f3dc8a"), "body": Color("3b6fd6"), "accent": Color("dfe6f2")},
	"garon": {"hair": Color("6b4430"), "body": Color("2f9e7a"), "accent": Color("c9a24a")},
	"sayo":  {"hair": Color("2d2b52"), "body": Color("8a5ad6"), "accent": Color("e0c080")},
	"mira":  {"hair": Color("f2a2c4"), "body": Color("ece8f4"), "accent": Color("e8c050")},
	"k1":    {"hair": Color("6f7585"), "body": Color("8e2b3a"), "accent": Color("b9bfcc")},
	"k2":    {"hair": Color("6f7585"), "body": Color("8e2b3a"), "accent": Color("b9bfcc")},
	"f1":    {"hair": Color("3a3048"), "body": Color("5a2a48"), "accent": Color("9a6ab0")},
	"s1":    {"hair": Color("a8542e"), "body": Color("6a3a2a"), "accent": Color("c0c0c0")},
	"boss":  {"hair": Color("4b4660"), "body": Color("40304e"), "accent": Color("d6a838")},
}
const DEFAULT_LOOK := {"hair": Color("777777"), "body": Color("555577"), "accent": Color("cccccc")}


static func _px(ci: CanvasItem, o: Vector2, x: float, y: float, c: Color, flip: bool, w: float = 12) -> void:
	var fx := (w - 1 - x) if flip else x
	ci.draw_rect(Rect2(o + Vector2(fx * P, y * P), Vector2(P, P)), c)


static func _rect(ci: CanvasItem, o: Vector2, x: float, y: float, w: float, h: float, c: Color, flip: bool, sw: float = 12) -> void:
	for yy in int(h):
		for xx in int(w):
			_px(ci, o, x + xx, y + yy, c, flip, sw)


static func _template(ci: CanvasItem, o: Vector2, rows: Array, pal: Dictionary, flip: bool, w: float, tint: Callable) -> void:
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var ch := row[x]
			if ch == ".":
				continue
			_px(ci, o, x, y, tint.call(pal.get(ch, Color.MAGENTA)), flip, w)


## 在 feet（腳底中心，世界座標）畫角色。
## flash: 受擊閃白；dim: 已行動變暗；alpha: 淡出。
static func draw_unit(ci: CanvasItem, feet: Vector2, u: Unit, flip: bool, bob: float, flash: bool, dim: bool, alpha: float) -> void:
	var look: Dictionary = LOOKS.get(u.id, DEFAULT_LOOK)
	var tint := func(c: Color) -> Color:
		var r := c
		if dim:
			r = r.darkened(0.35)
		if flash:
			r = Color(1, 1, 1)
		r.a *= alpha
		return r
	var pal := {
		"o": OUTLINE, "h": look["hair"], "s": SKIN, "e": EYE,
		"b": look["body"], "B": look["body"].darkened(0.3), "l": Color("3a2c2c"),
		"f": Color("2b2238"), "F": look["accent"],
	}
	# 陰影
	var sh := Color(0, 0, 0, 0.3 * alpha)
	ci.draw_set_transform(feet, 0, Vector2(1, 0.45))
	ci.draw_circle(Vector2.ZERO, 13 if u.job in ["cavalry", "flier"] else 9, sh)
	ci.draw_set_transform(Vector2.ZERO)

	var lift := 0.0
	var bob_px := roundf(bob) * P
	if u.job == "cavalry":
		_draw_horse(ci, feet + Vector2(-16 * P / 2, -8 * P + bob_px * 0.5), look, flip, tint)
		lift = 6
	elif u.job == "flier":
		var wo := feet + Vector2(-11 * P / 2 - (3 * P if not flip else -3 * P), -24 * P + bob_px)
		_template(ci, wo, WING, pal, flip, 11, tint)
		_draw_bird(ci, feet + Vector2(-14 * P / 2, -9 * P + bob_px), flip, tint)
		lift = 7

	var o := feet + Vector2(-6 * P, -15 * P - lift * P + bob_px)
	# 首領披風
	if u.is_boss:
		_rect(ci, o, 1, 7, 3, 8, tint.call(Color("a8202c")), flip)
	_template(ci, o, BODY, pal, flip, 12, tint)
	_draw_job_extra(ci, o, u, look, flip, tint)


static func _draw_horse(ci: CanvasItem, o: Vector2, look: Dictionary, flip: bool, tint: Callable) -> void:
	var brown: Color = tint.call(Color("6b4a32"))
	var dark: Color = tint.call(Color("3b2a1e"))
	var ol: Color = tint.call(OUTLINE)
	var barding: Color = tint.call(look["body"])
	_rect(ci, o, 1, 1, 12, 4, ol, flip, 16)
	_rect(ci, o, 2, 2, 10, 2, brown, flip, 16)
	_rect(ci, o, 4, 1, 6, 2, barding, flip, 16)
	# 頸與頭
	_rect(ci, o, 12, -2, 3, 4, ol, flip, 16)
	_rect(ci, o, 13, -1, 2, 3, brown, flip, 16)
	_rect(ci, o, 14, -2, 2, 2, dark, flip, 16)
	# 腿
	for lx in [2, 4, 9, 11]:
		_rect(ci, o, lx, 5, 1, 3, dark, flip, 16)
	# 尾
	_rect(ci, o, 0, 1, 1, 3, dark, flip, 16)


static func _draw_bird(ci: CanvasItem, o: Vector2, flip: bool, tint: Callable) -> void:
	var body: Color = tint.call(Color("3a3048"))
	var ol: Color = tint.call(OUTLINE)
	var beak: Color = tint.call(Color("e0a030"))
	_rect(ci, o, 1, 1, 11, 4, ol, flip, 14)
	_rect(ci, o, 2, 2, 9, 2, body, flip, 14)
	_rect(ci, o, 11, -1, 3, 3, ol, flip, 14)
	_rect(ci, o, 12, 0, 1, 1, body, flip, 14)
	_rect(ci, o, 13, 0, 1, 1, beak, flip, 14)
	_rect(ci, o, 4, 5, 1, 2, beak, flip, 14)
	_rect(ci, o, 8, 5, 1, 2, beak, flip, 14)


static func _draw_job_extra(ci: CanvasItem, o: Vector2, u: Unit, look: Dictionary, flip: bool, tint: Callable) -> void:
	var metal: Color = tint.call(Color("dfe6f2"))
	var wood: Color = tint.call(Color("8a5a32"))
	var accent: Color = tint.call(look["accent"])
	match u.job:
		"sword":
			_rect(ci, o, 11, 2, 1, 7, metal, flip)  # 劍身
			_rect(ci, o, 10, 9, 3, 1, accent, flip)  # 護手
		"lance":
			_rect(ci, o, 11, -4, 1, 18, wood, flip, 12)
			_rect(ci, o, 11, -6, 1, 2, metal, flip, 12)
			_px(ci, o, 10, -4, metal, flip)
		"cavalry":
			_rect(ci, o, 11, -3, 1, 14, wood, flip, 12)
			_rect(ci, o, 11, -5, 1, 2, metal, flip, 12)
		"flier":
			_rect(ci, o, 11, 0, 1, 11, wood, flip, 12)
			_px(ci, o, 11, -1, metal, flip)
		"archer":
			for y in range(5, 14):
				var dx := 0 if y in [5, 13] else (1 if y in [6, 12] else 2)
				_px(ci, o, 10 + dx, y, wood, flip)
			_rect(ci, o, 10, 6, 1, 7, tint.call(Color("e8e8e8")), flip)
		"healer":
			_rect(ci, o, 11, 1, 1, 13, wood, flip, 12)
			_rect(ci, o, 10, -1, 3, 2, accent, flip, 12)
			_px(ci, o, 11, -2, tint.call(Color("80e0ff")), flip)
	if u.is_boss:
		# 角盔
		_px(ci, o, 2, -1, accent, flip)
		_px(ci, o, 1, -2, accent, flip)
		_px(ci, o, 9, -1, accent, flip)
		_px(ci, o, 10, -2, accent, flip)
