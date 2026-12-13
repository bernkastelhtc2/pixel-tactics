class_name BattleAI
extends RefCounted
## 敵方 AI：優先能擊殺的目標，其次最高傷害；無目標則向最近的玩家角色靠近。

const BOSS_AGGRO_RANGE := 5
const KILL_BONUS := 60


## 回傳 {"move_to": Vector2i, "target": Unit 或 null, "use_skill": bool}
static func plan(b: Battle, u: Unit) -> Dictionary:
	var players := b.team_units(Unit.PLAYER)
	var stay := {"move_to": u.pos, "target": null, "use_skill": false}
	if players.is_empty():
		return stay
	if u.is_boss and _nearest_dist(u.pos, players) > BOSS_AGGRO_RANGE:
		return stay

	var reach := b.reachable(u)
	var origin := u.pos
	var best := {}
	var best_score := -1.0
	for tile in reach:
		u.pos = tile
		for use_skill in [true, false]:
			if use_skill and (not u.skill_ready() or u.skill.get("kind") == "heal"):
				continue
			for tp in b.targets_for(u, use_skill):
				var t := b.unit_at(tp)
				if t == null or t == u:
					continue
				var pv := Rules.preview(u, t, b.map, use_skill)
				var score := float(pv["damage"])
				if pv["kill"]:
					score += KILL_BONUS
				score -= reach[tile] * 0.01  # 同分時少走路
				if score > best_score:
					best_score = score
					best = {"move_to": tile, "target": t, "use_skill": use_skill}
	u.pos = origin
	if not best.is_empty():
		return best
	if u.is_boss:
		return stay
	# 沒有可攻擊目標：走到最接近玩家的格
	var best_tile := origin
	var best_dist := _nearest_dist(origin, players)
	for tile in reach:
		var dist := _nearest_dist(tile, players)
		if dist < best_dist:
			best_dist = dist
			best_tile = tile
	return {"move_to": best_tile, "target": null, "use_skill": false}


static func _nearest_dist(p: Vector2i, others: Array) -> int:
	var m := 1 << 30
	for o in others:
		m = mini(m, absi(o.pos.x - p.x) + absi(o.pos.y - p.y))
	return m


static func nearest(p: Vector2i, others: Array) -> Unit:
	var best: Unit = null
	var m := 1 << 30
	for o in others:
		var d := absi(o.pos.x - p.x) + absi(o.pos.y - p.y)
		if d < m:
			m = d
			best = o
	return best
