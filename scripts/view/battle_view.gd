class_name BattleView
extends Node2D
## 等角地圖繪製、點選與動畫。

const TW := 64.0
const TH := 32.0
const HS := 16.0  # 每級高度的像素
const BASE := 10.0  # 地台厚度

const TOP_COLORS := {
	".": Color("8dbb5e"),
	"g": Color("4f8f3e"),
	"w": Color("4a8fcf"),
	"r": Color("8a8494"),
	"c": Color("1a1426"),
}

var battle: Battle
var font: Font

var move_tiles: Dictionary = {}
var attack_tiles: Array = []
var target_tiles: Array = []
var hover_tile: Vector2i = Vector2i(-1, -1)
var selected: Unit = null

var _offsets: Dictionary = {}  # Unit -> Vector2（動畫位移，世界座標）
var _alpha: Dictionary = {}  # Unit -> float
var _flash: Dictionary = {}  # Unit -> bool
var _popups: Array = []  # {text, pos, color, t}
var _time := 0.0


func setup(b: Battle, f: Font) -> void:
	battle = b
	font = f
	_offsets.clear()
	_alpha.clear()
	_flash.clear()
	_popups.clear()
	clear_highlights()


func clear_highlights() -> void:
	move_tiles = {}
	attack_tiles = []
	target_tiles = []
	selected = null
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	for p in _popups:
		p["t"] += delta
	_popups = _popups.filter(func(p): return p["t"] < 1.1)
	queue_redraw()


# ---------- 座標 ----------

func tile_height(p: Vector2i) -> float:
	return float(battle.map.height_at(p))


func tile_top(p: Vector2i) -> Vector2:
	return Vector2((p.x - p.y) * TW / 2.0, (p.x + p.y) * TH / 2.0 - tile_height(p) * HS)


func screen_dir(v: Vector2i) -> Vector2:
	return Vector2((v.x - v.y) * TW / 2.0, (v.x + v.y) * TH / 2.0).normalized()


func _diamond(c: Vector2, shrink: float = 0.0) -> PackedVector2Array:
	var hw := TW / 2.0 - shrink * 2.0
	var hh := TH / 2.0 - shrink
	return PackedVector2Array([c + Vector2(0, -hh), c + Vector2(hw, 0), c + Vector2(0, hh), c + Vector2(-hw, 0)])


func _draw_order() -> Array:
	var tiles: Array = []
	for y in battle.map.height:
		for x in battle.map.width:
			tiles.append(Vector2i(x, y))
	tiles.sort_custom(func(a, b): return a.x + a.y < b.x + b.y or (a.x + a.y == b.x + b.y and a.x < b.x))
	return tiles


## 取得滑鼠（本地座標）下的格子：先看角色身體，再看地面（由前往後）。
func pick(local: Vector2) -> Vector2i:
	var order := _draw_order()
	order.reverse()
	for p in order:
		var u := battle.unit_at(p)
		if u != null:
			var feet := tile_top(p)
			if Rect2(feet + Vector2(-14, -40), Vector2(28, 40)).has_point(local):
				return p
		if battle.map.is_void(p):
			continue
		if Geometry2D.is_point_in_polygon(local, _diamond(tile_top(p))):
			return p
	return Vector2i(-1, -1)


# ---------- 繪製 ----------

func _draw() -> void:
	if battle == null:
		return
	var moving: Array = []
	for p in _draw_order():
		_draw_tile(p)
		var u := battle.unit_at(p)
		if u != null:
			if _offsets.has(u):
				moving.append(u)
			else:
				_draw_unit(u)
	# 已死亡但仍在淡出的角色
	for u in _alpha:
		if not u.alive() and _alpha[u] > 0.0:
			moving.append(u)
	for u in moving:
		_draw_unit(u)
	for p in _popups:
		var k: float = p["t"]
		var pos: Vector2 = p["pos"] + Vector2(0, -28 - k * 28)
		var col: Color = p["color"]
		col.a = clampf(1.6 - k * 1.5, 0, 1)
		var size := 24
		var w := font.get_string_size(p["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		draw_string_outline(font, pos - Vector2(w / 2, 0), p["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(0, 0, 0, col.a))
		draw_string(font, pos - Vector2(w / 2, 0), p["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _draw_tile(p: Vector2i) -> void:
	var m := battle.map
	var t := m.terrain_at(p)
	var top := tile_top(p)
	if t == BattleMap.CLIFF:
		draw_colored_polygon(_diamond(top), TOP_COLORS["c"])
		draw_polyline(_close(_diamond(top)), Color("2e2440"), 1.0)
		# 深淵裡的幾顆星點
		var seed := p.x * 7 + p.y * 13
		for i in 3:
			var sp := top + Vector2(((seed * (i + 3)) % 30) - 15, ((seed * (i + 5)) % 12) - 6)
			draw_rect(Rect2(sp, Vector2(2, 2)), Color(0.5, 0.45, 0.7, 0.5))
		return
	var h := tile_height(p)
	var side_h := h * HS + BASE
	var base_col: Color = TOP_COLORS[t]
	var l := top + Vector2(-TW / 2, 0)
	var b := top + Vector2(0, TH / 2)
	var r := top + Vector2(TW / 2, 0)
	var side_left := Color("7a5a3e") if t != BattleMap.WATER else Color("3a6f9f")
	draw_colored_polygon(PackedVector2Array([l, b, b + Vector2(0, side_h), l + Vector2(0, side_h)]), side_left)
	draw_colored_polygon(PackedVector2Array([b, r, r + Vector2(0, side_h), b + Vector2(0, side_h)]), side_left.darkened(0.25))
	# 側面土層線
	for k in int(h):
		var yy := (k + 1) * HS
		draw_line(l + Vector2(0, yy), b + Vector2(0, yy), side_left.darkened(0.2), 1.0)
		draw_line(b + Vector2(0, yy), r + Vector2(0, yy), side_left.darkened(0.4), 1.0)
	draw_colored_polygon(_diamond(top), base_col)
	_draw_tile_detail(p, top, t, base_col)
	draw_polyline(_close(_diamond(top)), base_col.darkened(0.3), 1.0)
	# 高亮
	if move_tiles.has(p):
		draw_colored_polygon(_diamond(top, 2), Color(0.35, 0.6, 1.0, 0.45))
	if p in attack_tiles:
		draw_colored_polygon(_diamond(top, 2), Color(1.0, 0.3, 0.3, 0.30))
	if p in target_tiles:
		var pulse := 0.45 + 0.25 * sin(_time * 6.0)
		draw_colored_polygon(_diamond(top, 2), Color(1.0, 0.25, 0.2, pulse))
	if selected != null and selected.pos == p:
		draw_polyline(_close(_diamond(top, 1)), Color(1, 1, 1), 2.0)
	if p == hover_tile:
		draw_polyline(_close(_diamond(top, 1)), Color(1, 0.9, 0.3), 2.0)


func _draw_tile_detail(p: Vector2i, top: Vector2, t: String, col: Color) -> void:
	var seed := (p.x * 92821 + p.y * 68917) & 0xffff
	match t:
		".":
			for i in 4:
				var s := (seed >> i) * (i + 1)
				var off := Vector2((s % 34) - 17, ((s / 7) % 14) - 7)
				draw_rect(Rect2(top + off, Vector2(2, 2)), col.lightened(0.15))
		"g":
			for i in 5:
				var s := (seed >> i) * (i + 3)
				var off := Vector2((s % 36) - 18, ((s / 5) % 14) - 7)
				draw_rect(Rect2(top + off + Vector2(0, -4), Vector2(2, 4)), col.darkened(0.3))
				draw_rect(Rect2(top + off + Vector2(2, -6), Vector2(2, 6)), col.lightened(0.2))
		"w":
			var shift := fmod(_time * 6.0 + p.x * 3.0, 16.0) - 8.0
			draw_line(top + Vector2(-12 + shift, -2), top + Vector2(-4 + shift, -2), Color(1, 1, 1, 0.5), 2.0)
			draw_line(top + Vector2(4 - shift, 5), top + Vector2(12 - shift, 5), Color(1, 1, 1, 0.35), 2.0)
		"r":
			# 隆起的岩石
			var rc := Color("6c6676")
			draw_colored_polygon(PackedVector2Array([top + Vector2(-16, 2), top + Vector2(-10, -18), top + Vector2(4, -24), top + Vector2(16, -8), top + Vector2(14, 6), top + Vector2(-4, 10)]), rc)
			draw_colored_polygon(PackedVector2Array([top + Vector2(-10, -18), top + Vector2(4, -24), top + Vector2(16, -8), top + Vector2(2, -6)]), rc.lightened(0.25))
			draw_polyline(PackedVector2Array([top + Vector2(-16, 2), top + Vector2(-10, -18), top + Vector2(4, -24), top + Vector2(16, -8), top + Vector2(14, 6), top + Vector2(-4, 10), top + Vector2(-16, 2)]), Color("2a2430"), 1.5)


func _close(poly: PackedVector2Array) -> PackedVector2Array:
	var out := poly.duplicate()
	out.append(poly[0])
	return out


func _draw_unit(u: Unit) -> void:
	var feet: Vector2 = tile_top(u.pos) + Vector2(0, 4) + _offsets.get(u, Vector2.ZERO)
	var a: float = _alpha.get(u, 1.0)
	if a <= 0.0:
		return
	var sd := screen_dir(u.facing)
	var flip := sd.x < 0
	var phase := float(u.id.hash() % 100) / 15.0
	var bob := 0.0 if u.acted else (1.0 if sin(_time * 3.0 + phase) > 0.6 else 0.0)
	# 隊伍底環
	var ring := Color(0.3, 0.6, 1.0, 0.8 * a) if u.team == Unit.PLAYER else Color(1.0, 0.3, 0.3, 0.8 * a)
	draw_set_transform(feet, 0, Vector2(1, 0.5))
	draw_arc(Vector2.ZERO, 15, 0, TAU, 24, ring, 2.0)
	draw_set_transform(Vector2.ZERO)
	# 朝向箭頭
	var tip: Vector2 = feet + sd * 22 * Vector2(1, 0.5) * 1.6
	var perp := Vector2(-sd.y, sd.x) * 5
	draw_colored_polygon(PackedVector2Array([tip, tip - sd * 8 + perp, tip - sd * 8 - perp]), Color(ring, 0.9 * a))
	Sprites.draw_unit(self, feet, u, flip, bob, _flash.get(u, false), u.acted and u.team == Unit.PLAYER and battle.phase == Battle.PHASE_PLAYER, a)
	# 血條
	var top_y := -42.0 if u.job in ["cavalry", "flier"] else -36.0
	var bar := Rect2(feet + Vector2(-14, top_y), Vector2(28, 4))
	draw_rect(bar.grow(1), Color(0, 0, 0, 0.8 * a))
	var frac := float(u.hp) / float(u.max_hp)
	var hc := Color("4ade80") if frac > 0.5 else (Color("facc15") if frac > 0.25 else Color("ef4444"))
	if u.team == Unit.ENEMY:
		hc = Color("f87171") if frac > 0.25 else Color("ef4444")
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), Color(hc, a))
	if u.is_boss:
		draw_string_outline(font, feet + Vector2(-12, top_y - 4), "首領", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, a))
		draw_string(font, feet + Vector2(-12, top_y - 4), "首領", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.85, 0.3, a))


# ---------- 動畫 ----------

func popup(at_unit: Unit, text: String, color: Color) -> void:
	_popups.append({"text": text, "pos": tile_top(at_unit.pos), "color": color, "t": 0.0})


func _tween_offset(u: Unit, from: Vector2, to: Vector2, dur: float) -> void:
	var tw := create_tween()
	tw.tween_method(func(v: Vector2): _offsets[u] = v, from, to, dur)
	await tw.finished


## 沿路徑移動（路徑為格子陣列，含起點）。呼叫前角色 pos 已是終點。
func animate_path(u: Unit, path: Array) -> void:
	if path.size() < 2:
		return
	var dest := u.pos
	for i in range(1, path.size()):
		var a: Vector2i = path[i - 1]
		var b: Vector2i = path[i]
		u.facing = Rules.dir_of(a, b)
		var from := tile_top(a) - tile_top(dest)
		var to := tile_top(b) - tile_top(dest)
		await _tween_offset(u, from, to, 0.12)
	_offsets.erase(u)


func animate_attack(attacker: Unit, target: Unit) -> void:
	var dir := (tile_top(target.pos) - tile_top(attacker.pos)).normalized() * 10.0
	await _tween_offset(attacker, Vector2.ZERO, dir, 0.08)
	await _tween_offset(attacker, dir, Vector2.ZERO, 0.12)
	_offsets.erase(attacker)


func animate_flash(u: Unit) -> void:
	_flash[u] = true
	await get_tree().create_timer(0.12).timeout
	_flash.erase(u)


func animate_push(u: Unit, from: Vector2i, to: Vector2i) -> void:
	await _tween_offset(u, tile_top(from) - tile_top(to), Vector2.ZERO, 0.15)
	_offsets.erase(u)


func animate_fall_out(u: Unit) -> void:
	await _tween_offset(u, Vector2.ZERO, Vector2(0, 60), 0.35)


func animate_death(u: Unit) -> void:
	_alpha[u] = 1.0
	var tw := create_tween()
	tw.tween_method(func(v: float): _alpha[u] = v, 1.0, 0.0, 0.4)
	await tw.finished
