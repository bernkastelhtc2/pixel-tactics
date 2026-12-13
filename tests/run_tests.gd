extends SceneTree
## 無頭測試：godot --headless --script tests/run_tests.gd

var _fails := 0
var _count := 0


func _init() -> void:
	for m in get_method_list():
		var n: String = m["name"]
		if n.begins_with("test_"):
			_count += 1
			call(n)
	print("%d tests, %d failures" % [_count, _fails])
	quit(1 if _fails > 0 else 0)


func check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		printerr("FAIL: ", msg)


func eq(a, b, msg: String) -> void:
	check(a == b, "%s: expected %s, got %s" % [msg, str(b), str(a)])


func approx(a: float, b: float, msg: String) -> void:
	check(absf(a - b) < 0.0001, "%s: expected %s, got %s" % [msg, str(b), str(a)])


# ---------- helpers ----------

func flat_map(w: int, h: int, overrides: Dictionary = {}, heights: Dictionary = {}) -> BattleMap:
	var t: Array = []
	var hs: Array = []
	for y in h:
		var row := ""
		var hrow := ""
		for x in w:
			row += overrides.get(Vector2i(x, y), ".")
			hrow += str(heights.get(Vector2i(x, y), 0))
		t.append(row)
		hs.append(hrow)
	return BattleMap.new(t, hs)


func mk(job: String, pos: Vector2i, team: int = Unit.PLAYER, extra: Dictionary = {}) -> Unit:
	var d := {"name": job, "job": job, "team": team, "hp": 50, "atk": 30, "def": 12, "mag": 20, "res": 10, "pos": pos}
	d.merge(extra, true)
	return Unit.create(d)


# ---------- rules ----------

func test_counter_mult() -> void:
	approx(Rules.counter_mult("sword", "lance"), 1.3, "劍剋槍")
	approx(Rules.counter_mult("lance", "sword"), 0.7, "槍被劍剋")
	approx(Rules.counter_mult("lance", "cavalry"), 1.3, "槍剋騎")
	approx(Rules.counter_mult("cavalry", "sword"), 1.3, "騎剋劍")
	approx(Rules.counter_mult("archer", "flier"), 1.3, "弓剋飛")
	approx(Rules.counter_mult("assassin", "healer"), 1.3, "刺客剋治療")
	approx(Rules.counter_mult("sword", "archer"), 1.0, "無相剋")


func test_height_mult() -> void:
	approx(Rules.height_mult(1), 1.1, "高一級")
	approx(Rules.height_mult(3), 1.3, "高三級封頂")
	approx(Rules.height_mult(5), 1.3, "高五級封頂")
	approx(Rules.height_mult(-1), 0.9, "低一級")
	approx(Rules.height_mult(-2), 0.81, "低兩級")
	approx(Rules.height_mult(0), 1.0, "同高")


func test_attack_side() -> void:
	var dpos := Vector2i(5, 5)
	var f := Vector2i(1, 0)
	eq(Rules.attack_side(Vector2i(6, 5), dpos, f), "front", "正面")
	eq(Rules.attack_side(Vector2i(4, 5), dpos, f), "back", "背面")
	eq(Rules.attack_side(Vector2i(5, 6), dpos, f), "side", "側面")
	eq(Rules.attack_side(Vector2i(2, 5), dpos, f), "back", "遠距背面")


func test_damage_basic_and_counter() -> void:
	var m := flat_map(5, 5)
	var a := mk("sword", Vector2i(1, 1))
	var d := mk("archer", Vector2i(2, 1), Unit.ENEMY, {"facing": Vector2i(-1, 0)})
	eq(Rules.preview(a, d, m, false)["damage"], 18, "30攻-12防")
	var l := mk("lance", Vector2i(2, 1), Unit.ENEMY, {"facing": Vector2i(-1, 0)})
	eq(Rules.preview(a, l, m, false)["damage"], 23, "劍打槍 18x1.3")


func test_damage_back_and_height() -> void:
	var m := flat_map(5, 5, {}, {Vector2i(1, 1): 1})
	var a := mk("sword", Vector2i(1, 1))
	var d := mk("archer", Vector2i(2, 1), Unit.ENEMY, {"facing": Vector2i(1, 0)})
	# 18 x 1.1(高) x 1.3(背) = 25.74
	eq(Rules.preview(a, d, m, false)["damage"], 26, "高處背擊")


func test_min_damage_one() -> void:
	var m := flat_map(5, 5)
	var a := mk("sword", Vector2i(1, 1), Unit.PLAYER, {"atk": 5})
	var d := mk("archer", Vector2i(2, 1), Unit.ENEMY, {"def": 40, "facing": Vector2i(-1, 0)})
	eq(Rules.preview(a, d, m, false)["damage"], 1, "最低 1")


func test_grass_defense() -> void:
	var m := flat_map(5, 5, {Vector2i(2, 1): "g"})
	var a := mk("sword", Vector2i(1, 1))
	var d := mk("archer", Vector2i(2, 1), Unit.ENEMY, {"facing": Vector2i(-1, 0)})
	# 防 12 x 1.2 = 14.4 -> 14；30-14=16
	eq(Rules.preview(a, d, m, false)["damage"], 16, "草叢防禦")


func test_archer_high_ground_range() -> void:
	var m := flat_map(5, 5, {}, {Vector2i(0, 0): 2})
	var a := mk("archer", Vector2i(0, 0))
	eq(Rules.attack_range(a, m, false), Vector2i(2, 5), "高處弓手射程 +1")
	a.pos = Vector2i(1, 1)
	eq(Rules.attack_range(a, m, false), Vector2i(2, 4), "平地弓手")


# ---------- map ----------

func test_reachable_flat() -> void:
	var m := flat_map(7, 7)
	var u := mk("sword", Vector2i(3, 3), Unit.PLAYER, {"move": 2})
	eq(m.reachable(u, [u]).size(), 13, "移動 2 菱形 13 格")


func test_reachable_grass_and_wall() -> void:
	var m := flat_map(5, 1, {Vector2i(1, 0): "g", Vector2i(3, 0): "r"})
	var u := mk("sword", Vector2i(0, 0), Unit.PLAYER, {"move": 4})
	var r := m.reachable(u, [u])
	eq(r.get(Vector2i(1, 0)), 2, "草叢消耗 2")
	eq(r.get(Vector2i(2, 0)), 3, "穿過草叢")
	check(not r.has(Vector2i(3, 0)), "岩石不可走")
	check(not r.has(Vector2i(4, 0)), "被岩石擋住")


func test_cavalry_grass_cost() -> void:
	var m := flat_map(3, 1, {Vector2i(1, 0): "g"})
	var u := mk("cavalry", Vector2i(0, 0))
	eq(m.reachable(u, [u]).get(Vector2i(1, 0)), 3, "騎士草叢消耗 3")


func test_steep_climb_blocked() -> void:
	var m := flat_map(3, 1, {}, {Vector2i(1, 0): 3})
	var u := mk("sword", Vector2i(0, 0), Unit.PLAYER, {"move": 9})
	check(not m.reachable(u, [u]).has(Vector2i(1, 0)), "落差 3 不可爬")
	var m2 := flat_map(3, 1, {}, {Vector2i(1, 0): 2})
	eq(m2.reachable(u, [u]).get(Vector2i(1, 0)), 3, "爬 2 級消耗 1+2")


func test_enemy_blocks_ally_passes() -> void:
	var m := flat_map(4, 1)
	var u := mk("sword", Vector2i(0, 0), Unit.PLAYER, {"move": 3})
	var ally := mk("lance", Vector2i(1, 0))
	var r := m.reachable(u, [u, ally])
	check(not r.has(Vector2i(1, 0)), "不可停在友軍格")
	check(r.has(Vector2i(2, 0)), "可穿過友軍")
	var foe := mk("lance", Vector2i(1, 0), Unit.ENEMY)
	r = m.reachable(u, [u, foe])
	check(not r.has(Vector2i(2, 0)), "敵人擋路")


func test_flier_crosses_cliff() -> void:
	var m := flat_map(3, 1, {Vector2i(1, 0): "c"})
	var f := mk("flier", Vector2i(0, 0))
	var r := m.reachable(f, [f])
	check(r.has(Vector2i(2, 0)), "飛騎越過懸崖")
	check(not r.has(Vector2i(1, 0)), "飛騎不可停在懸崖")
	var s := mk("sword", Vector2i(0, 0))
	check(not m.reachable(s, [s]).has(Vector2i(2, 0)), "步兵過不了懸崖")


# ---------- battle ----------

func pusher(pos: Vector2i) -> Unit:
	return mk("lance", pos, Unit.PLAYER, {"skill": {"name": "突刺", "kind": "phys", "power": 1.0, "push": 1, "cooldown": 2}})


func test_push_into_wall_bumps() -> void:
	var m := flat_map(4, 1, {Vector2i(2, 0): "r"})
	var a := pusher(Vector2i(0, 0))
	var t := mk("archer", Vector2i(1, 0), Unit.ENEMY, {"hp": 100, "facing": Vector2i(-1, 0)})
	var b := Battle.new(m, [a, t])
	b.perform(a, t, true)
	eq(t.pos, Vector2i(1, 0), "撞牆不移動")
	eq(t.hp, 100 - 18 - 10, "撞擊額外 10% 最大 HP")
	eq(a.skill_cd, 2, "技能進入冷卻")


func test_push_into_unit_bumps() -> void:
	var m := flat_map(4, 1)
	var a := pusher(Vector2i(0, 0))
	var t := mk("archer", Vector2i(1, 0), Unit.ENEMY, {"hp": 100, "facing": Vector2i(-1, 0)})
	var o := mk("archer", Vector2i(2, 0), Unit.ENEMY)
	var b := Battle.new(m, [a, t, o])
	b.perform(a, t, true)
	eq(t.pos, Vector2i(1, 0), "撞到角色不重疊")
	eq(t.hp, 72, "撞到角色受撞擊傷害")


func test_push_off_cliff_kills() -> void:
	var m := flat_map(4, 1, {Vector2i(2, 0): "c"})
	var a := pusher(Vector2i(0, 0))
	var t := mk("archer", Vector2i(1, 0), Unit.ENEMY, {"hp": 100, "facing": Vector2i(-1, 0)})
	var b := Battle.new(m, [a, t])
	b.perform(a, t, true)
	check(not t.alive(), "推落懸崖即退場")
	eq(b.result, "win", "全滅勝利")


func test_boss_immune_to_cliff() -> void:
	var m := flat_map(4, 1, {Vector2i(2, 0): "c"})
	var a := pusher(Vector2i(0, 0))
	var t := mk("archer", Vector2i(1, 0), Unit.ENEMY, {"hp": 100, "boss": true, "facing": Vector2i(-1, 0)})
	var b := Battle.new(m, [a, t])
	b.perform(a, t, true)
	check(t.alive(), "首領不會被推落")
	eq(t.pos, Vector2i(1, 0), "首領原地")
	eq(t.hp, 72, "首領受撞擊傷害")


func test_push_fall_damage() -> void:
	var m := flat_map(4, 1, {}, {Vector2i(0, 0): 2, Vector2i(1, 0): 2, Vector2i(2, 0): 0})
	var a := pusher(Vector2i(0, 0))
	var t := mk("archer", Vector2i(1, 0), Unit.ENEMY, {"hp": 100, "facing": Vector2i(-1, 0)})
	var b := Battle.new(m, [a, t])
	b.perform(a, t, true)
	eq(t.pos, Vector2i(2, 0), "被推下")
	eq(t.hp, 100 - 18 - 20, "跌落 2 級 20%")


func test_heal() -> void:
	var m := flat_map(4, 1)
	var h := mk("healer", Vector2i(0, 0), Unit.PLAYER, {"mag": 20, "skill": {"name": "治癒", "kind": "heal", "power": 1.0, "cooldown": 0}})
	var ally := mk("sword", Vector2i(1, 0), Unit.PLAYER, {"hp": 50})
	ally.hp = 40
	var b := Battle.new(m, [h, ally])
	eq(b.targets_for(h, true), [Vector2i(1, 0)], "可治療受傷同伴")
	b.perform(h, ally, true)
	eq(ally.hp, 50, "治療不超過上限")


func test_targets_respect_range_and_cooldown() -> void:
	var m := flat_map(6, 1)
	var a := mk("archer", Vector2i(0, 0), Unit.PLAYER, {"skill": {"name": "穿雲", "kind": "phys", "power": 1.4, "range_bonus": 1, "cooldown": 3}})
	var near := mk("sword", Vector2i(1, 0), Unit.ENEMY)
	var far := mk("sword", Vector2i(5, 0), Unit.ENEMY)
	var b := Battle.new(m, [a, near, far])
	eq(b.targets_for(a, false), [], "弓手打不到貼身和射程外")
	eq(b.targets_for(a, true), [Vector2i(5, 0)], "技能射程 +1")
	a.skill_cd = 1
	eq(b.targets_for(a, true), [], "冷卻中不可用技能")


func test_phase_cycle_cooldown() -> void:
	var m := flat_map(3, 1)
	var a := pusher(Vector2i(0, 0))
	var b := Battle.new(m, [a])
	a.skill_cd = 2
	a.acted = true
	b.start_phase(Battle.PHASE_ENEMY)
	eq(a.skill_cd, 2, "敵方階段不減我方冷卻")
	b.start_phase(Battle.PHASE_PLAYER)
	eq(a.skill_cd, 1, "我方階段開始減冷卻")
	check(not a.acted, "重置已行動")
	eq(b.turn, 2, "回合 +1")


func test_boss_death_wins() -> void:
	var m := flat_map(4, 1)
	var a := mk("sword", Vector2i(0, 0), Unit.PLAYER, {"atk": 200})
	var boss := mk("lance", Vector2i(1, 0), Unit.ENEMY, {"boss": true})
	var other := mk("lance", Vector2i(3, 0), Unit.ENEMY)
	var b := Battle.new(m, [a, boss, other])
	b.perform(a, boss, false)
	eq(b.result, "win", "擊敗首領即勝利")


# ---------- AI ----------

func test_ai_prefers_kill() -> void:
	var m := flat_map(7, 7)
	var e := mk("sword", Vector2i(3, 3), Unit.ENEMY)
	var tough := mk("archer", Vector2i(3, 1), Unit.PLAYER, {"hp": 90})
	var weak := mk("archer", Vector2i(5, 3), Unit.PLAYER, {"hp": 10})
	var b := Battle.new(m, [e, tough, weak])
	var p := BattleAI.plan(b, e)
	eq(p["target"], weak, "選可擊殺目標")
	eq(e.pos, Vector2i(3, 3), "規劃不改變位置")


func test_ai_approaches() -> void:
	var m := flat_map(12, 1)
	var e := mk("sword", Vector2i(11, 0), Unit.ENEMY, {"move": 4})
	var p := mk("archer", Vector2i(0, 0), Unit.PLAYER)
	var b := Battle.new(m, [e, p])
	var plan := BattleAI.plan(b, e)
	eq(plan["target"], null, "無目標")
	eq(plan["move_to"], Vector2i(7, 0), "走近 4 格")


func test_boss_holds_position() -> void:
	var m := flat_map(12, 1)
	var e := mk("lance", Vector2i(11, 0), Unit.ENEMY, {"boss": true})
	var p := mk("archer", Vector2i(0, 0), Unit.PLAYER)
	var b := Battle.new(m, [e, p])
	eq(BattleAI.plan(b, e)["move_to"], Vector2i(11, 0), "首領遠距離不出動")


func test_level_data_valid() -> void:
	var m := LevelData.make_map()
	var us := LevelData.make_units()
	var seen := {}
	for u in us:
		check(m.can_stand(u.pos), "%s 站在可站立格" % u.name)
		check(not seen.has(u.pos), "%s 不重疊" % u.name)
		seen[u.pos] = true


func test_path_through_ally() -> void:
	var m := flat_map(4, 1)
	var u := mk("sword", Vector2i(0, 0), Unit.PLAYER, {"move": 3})
	var ally := mk("lance", Vector2i(1, 0))
	var parents := {}
	m.reachable(u, [u, ally], parents)
	eq(BattleMap.path_from(parents, u.pos, Vector2i(2, 0)), [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], "路徑穿過友軍")
