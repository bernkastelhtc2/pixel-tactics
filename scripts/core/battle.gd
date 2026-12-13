class_name Battle
extends RefCounted
## 戰鬥狀態與行動結算。行動回傳事件陣列，畫面層按順序播放。

const PHASE_PLAYER := 0
const PHASE_ENEMY := 1

var map: BattleMap
var units: Array = []
var turn: int = 1
var phase: int = PHASE_PLAYER
var result: String = ""  # "" / "win" / "lose"


func _init(p_map: BattleMap, p_units: Array) -> void:
	map = p_map
	units = p_units


func unit_at(p: Vector2i) -> Unit:
	for u in units:
		if u.alive() and u.pos == p:
			return u
	return null


func team_units(team: int) -> Array:
	return units.filter(func(u): return u.alive() and u.team == team)


func reachable(u: Unit) -> Dictionary:
	return map.reachable(u, units)


func move_unit(u: Unit, dest: Vector2i) -> bool:
	if dest == u.pos:
		return true
	if not reachable(u).has(dest):
		return false
	u.facing = Rules.dir_of(u.pos, dest)
	u.pos = dest
	return true


## 從角色目前位置，可以用（技能或普攻）選中的目標格。
func targets_for(u: Unit, use_skill: bool) -> Array:
	var out: Array = []
	if use_skill and not u.skill_ready():
		return out
	var rng := Rules.attack_range(u, map, use_skill)
	var heal := Rules.skill_kind(u, use_skill) == "heal"
	for p in map.tiles_in_range(u.pos, rng.x, rng.y):
		var t := unit_at(p)
		if t == null:
			continue
		if heal:
			if not t.is_enemy_of(u) and t.hp < t.max_hp:
				out.append(p)
		elif t.is_enemy_of(u):
			out.append(p)
	return out


## 執行攻擊、技能或治療。回傳事件陣列。
func perform(u: Unit, target: Unit, use_skill: bool) -> Array:
	var events: Array = []
	if target != u:
		u.facing = Rules.dir_of(u.pos, target.pos)
	var pv := Rules.preview(u, target, map, use_skill)
	if use_skill:
		u.skill_cd = int(u.skill.get("cooldown", 0))
		events.append({"type": "skill", "unit": u, "name": u.skill.get("name", "")})
	if pv.has("heal"):
		target.hp += pv["heal"]
		events.append({"type": "heal", "unit": target, "amount": pv["heal"]})
	else:
		_damage(target, pv["damage"], events, pv)
		if target.alive() and pv["push"] > 0:
			_push(u, target, events)
	u.acted = true
	_check_result()
	return events


func wait(u: Unit, facing: Vector2i) -> void:
	u.facing = facing
	u.acted = true


func _damage(t: Unit, amount: int, events: Array, info: Dictionary = {}) -> void:
	t.hp = maxi(0, t.hp - amount)
	var ev := {"type": "damage", "unit": t, "amount": amount}
	ev.merge(info)
	events.append(ev)
	if not t.alive():
		events.append({"type": "death", "unit": t})


func _push(attacker: Unit, t: Unit, events: Array) -> void:
	var d := Rules.dir_of(attacker.pos, t.pos)
	var dest := t.pos + d
	var blocked := not map.in_bounds(dest) or map.is_wall(dest) or unit_at(dest) != null
	if not blocked and map.is_void(dest):
		if t.is_boss:
			blocked = true
		else:
			var from := t.pos
			t.pos = dest
			t.hp = 0
			events.append({"type": "push", "unit": t, "from": from, "to": dest})
			events.append({"type": "fall_out", "unit": t})
			events.append({"type": "death", "unit": t})
			return
	if not blocked and map.height_at(dest) - map.height_at(t.pos) >= BattleMap.MAX_CLIMB:
		blocked = true
	if blocked:
		events.append({"type": "bump", "unit": t})
		_damage(t, Rules.impact_damage(t), events)
		return
	var drop := map.height_at(t.pos) - map.height_at(dest)
	var from2 := t.pos
	t.pos = dest
	events.append({"type": "push", "unit": t, "from": from2, "to": dest})
	if drop > 0:
		events.append({"type": "fall", "unit": t, "levels": drop})
		_damage(t, Rules.impact_damage(t, drop), events)


func all_acted(team: int) -> bool:
	for u in team_units(team):
		if not u.acted:
			return false
	return true


func start_phase(p_phase: int) -> void:
	phase = p_phase
	if phase == PHASE_PLAYER:
		turn += 1
	var team := Unit.PLAYER if phase == PHASE_PLAYER else Unit.ENEMY
	for u in team_units(team):
		u.acted = false
		u.skill_cd = maxi(0, u.skill_cd - 1)


func _check_result() -> void:
	if result != "":
		return
	var enemies := team_units(Unit.ENEMY)
	var boss_dead := false
	for u in units:
		if u.is_boss and not u.alive():
			boss_dead = true
	if enemies.is_empty() or boss_dead:
		result = "win"
	elif team_units(Unit.PLAYER).is_empty():
		result = "lose"
