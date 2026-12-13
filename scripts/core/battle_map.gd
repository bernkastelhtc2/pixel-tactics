class_name BattleMap
extends RefCounted
## 格子地圖：地形與高度，移動範圍計算。

const PLAIN := "."
const GRASS := "g"
const WATER := "w"
const ROCK := "r"
const CLIFF := "c"
const MAX_CLIMB := 2  # 一步最多爬升的高度

const TERRAIN_NAMES := {
	PLAIN: "平地", GRASS: "草叢", WATER: "淺水", ROCK: "岩石", CLIFF: "懸崖",
}
const DEF_BONUS := {GRASS: 0.2, WATER: -0.1}

var width: int
var height: int
var _terrain: Array = []  # Array[String]，每行一字串
var _heights: Array = []  # Array[Array[int]]


func _init(terrain_rows: Array, height_rows: Array) -> void:
	_terrain = terrain_rows
	height = terrain_rows.size()
	width = String(terrain_rows[0]).length()
	for row in height_rows:
		var r: Array = []
		for ch in String(row):
			r.append(int(ch))
		_heights.append(r)


func in_bounds(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < width and p.y < height


func terrain_at(p: Vector2i) -> String:
	return String(_terrain[p.y])[p.x]


func height_at(p: Vector2i) -> int:
	if terrain_at(p) == CLIFF:
		return -1
	return _heights[p.y][p.x]


func is_wall(p: Vector2i) -> bool:
	return terrain_at(p) == ROCK


func is_void(p: Vector2i) -> bool:
	return terrain_at(p) == CLIFF


func can_stand(p: Vector2i) -> bool:
	return in_bounds(p) and not is_wall(p) and not is_void(p)


func def_bonus(p: Vector2i) -> float:
	return DEF_BONUS.get(terrain_at(p), 0.0)


## 從 from 走到相鄰格 to 的消耗；-1 = 不可通行。
func step_cost(from: Vector2i, to: Vector2i, u: Unit) -> int:
	if not in_bounds(to) or is_wall(to):
		return -1
	if u.flying:
		return 1
	if is_void(to):
		return -1
	var dh := height_at(to) - height_at(from)
	if dh > MAX_CLIMB:
		return -1
	var base := 1
	match terrain_at(to):
		GRASS:
			base = 3 if u.job == "cavalry" else 2
		WATER:
			base = 2
	return base + maxi(dh, 0)


const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## 回傳 {Vector2i: 消耗}，只含可停留的格（包括原地）。
func reachable(u: Unit, units: Array, parents_out: Dictionary = {}) -> Dictionary:
	var occupied := {}
	for o in units:
		if o != u and o.alive():
			occupied[o.pos] = o
	var best := {u.pos: 0}
	var frontier: Array = [u.pos]
	while not frontier.is_empty():
		# 取出消耗最小的格
		var bi := 0
		for i in frontier.size():
			if best[frontier[i]] < best[frontier[bi]]:
				bi = i
		var cur: Vector2i = frontier[bi]
		frontier.remove_at(bi)
		for d in DIRS:
			var nxt: Vector2i = cur + d
			var c := step_cost(cur, nxt, u)
			if c < 0:
				continue
			var blocker: Unit = occupied.get(nxt)
			if blocker != null and blocker.is_enemy_of(u):
				continue
			var total: int = best[cur] + c
			if total > u.move:
				continue
			if not best.has(nxt) or total < best[nxt]:
				best[nxt] = total
				parents_out[nxt] = cur
				if not frontier.has(nxt):
					frontier.append(nxt)
	var result := {}
	for p in best:
		if p == u.pos or (can_stand(p) and not occupied.has(p)):
			result[p] = best[p]
	return result


## 由 reachable() 的 parents 還原路徑（含起點與終點）。
static func path_from(parents: Dictionary, start: Vector2i, dest: Vector2i) -> Array:
	var path: Array = [dest]
	var cur := dest
	while cur != start and parents.has(cur):
		cur = parents[cur]
		path.push_front(cur)
	return path


## 回傳從 center 出發，曼哈頓距離在 [rmin, rmax] 內的格。
func tiles_in_range(center: Vector2i, rmin: int, rmax: int) -> Array:
	var out: Array = []
	for dy in range(-rmax, rmax + 1):
		for dx in range(-rmax, rmax + 1):
			var dist := absi(dx) + absi(dy)
			if dist < rmin or dist > rmax:
				continue
			var p := center + Vector2i(dx, dy)
			if in_bounds(p):
				out.append(p)
	return out
