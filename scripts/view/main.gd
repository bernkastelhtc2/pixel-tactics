extends Node2D
## 戰鬥流程控制：選角 → 移動 → 行動 → 選目標 / 朝向；敵方回合由 AI 執行。

enum State { IDLE, MOVE, ACTION, TARGET, FACING, BUSY, DONE }

const FONT_PATH := "res://fonts/fusion-pixel-12px-tc.ttf"
const MAP_SCALE := 1.75

var battle: Battle
var view: BattleView
var hud: Hud
var font: Font
var state: State = State.IDLE
var active: Unit = null
var use_skill := false
var _orig_pos: Vector2i
var _orig_facing: Vector2i
var _parents: Dictionary = {}
var _preview_tile := Vector2i(-1, -1)  # 觸控：第一下預覽，第二下確認


func _ready() -> void:
	font = load(FONT_PATH)
	RenderingServer.set_default_clear_color(Color("120e1e"))
	view = BattleView.new()
	view.scale = Vector2(MAP_SCALE, MAP_SCALE)
	add_child(view)
	hud = Hud.new()
	add_child(hud)
	hud.build(font)
	hud.action_chosen.connect(_on_action)
	hud.facing_chosen.connect(_on_facing)
	hud.end_turn_pressed.connect(_on_end_turn)
	hud.restart_pressed.connect(_start)
	get_viewport().size_changed.connect(_layout)
	_start()


func _start() -> void:
	battle = Battle.new(LevelData.make_map(), LevelData.make_units())
	view.setup(battle, font)
	hud.show_result("")
	hud.hide_actions()
	hud.show_facing(false)
	hud.show_preview(null, null, {})
	hud.show_unit(null, battle.map)
	_layout()
	_set_idle()
	hud.show_banner("我方階段", Color("7fb2ff"))


func _layout() -> void:
	var vs := get_viewport_rect().size
	# 地圖中心約在 (0, 地圖高度/2)
	var map_center := Vector2(0, (battle.map.width + battle.map.height) * BattleView.TH / 4.0)
	view.position = vs / 2.0 - map_center * MAP_SCALE + Vector2(60, 0)


func _set_idle() -> void:
	state = State.IDLE
	active = null
	view.clear_highlights()
	hud.hide_actions()
	hud.show_facing(false)
	hud.show_preview(null, null, {})
	hud.set_turn(battle.turn, battle.phase)
	hud.hint("點選我方角色行動　·　點敵人查看移動範圍")


# ---------- 輸入 ----------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var p := view.pick(view.get_local_mouse_position())
		view.hover_tile = p
		if state == State.TARGET:
			_update_preview(p)
		elif state == State.IDLE or state == State.MOVE:
			var u := battle.unit_at(p)
			if u != null and state == State.IDLE:
				hud.show_unit(u, battle.map)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_cancel()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_click(view.pick(view.get_local_mouse_position()))


func _click(p: Vector2i) -> void:
	match state:
		State.IDLE:
			_select(p)
		State.MOVE:
			if view.move_tiles.has(p) and active.team == Unit.PLAYER and not active.acted:
				_move_to(p)
			else:
				_set_idle()
				_select(p)
		State.TARGET:
			if p in view.target_tiles:
				if p == _preview_tile:
					_execute(battle.unit_at(p))
				else:
					_update_preview(p)
					hud.hint("再點一次確認　·　右鍵返回")
			elif battle.unit_at(p) == null or not (p in view.attack_tiles):
				_back_to_action()


func _select(p: Vector2i) -> void:
	var u := battle.unit_at(p)
	if u == null:
		hud.show_unit(null, battle.map)
		return
	hud.show_unit(u, battle.map)
	view.selected = u
	_parents = {}
	view.move_tiles = battle.map.reachable(u, battle.units, _parents)
	active = u
	state = State.MOVE
	if u.team == Unit.PLAYER and not u.acted:
		hud.hint("點藍色格子移動（點自己＝原地行動）　·　右鍵取消")
	else:
		hud.hint("敵方移動範圍" if u.team == Unit.ENEMY else "此角色本回合已行動")


func _move_to(p: Vector2i) -> void:
	state = State.BUSY
	_orig_pos = active.pos
	_orig_facing = active.facing
	var path := BattleMap.path_from(_parents, active.pos, p)
	view.move_tiles = {}
	battle.move_unit(active, p)
	await view.animate_path(active, path)
	if p != _orig_pos:
		active.facing = Rules.dir_of(path[path.size() - 2], p)
	_show_action_menu()


func _show_action_menu() -> void:
	state = State.ACTION
	view.selected = active
	view.attack_tiles = []
	view.target_tiles = []
	hud.show_unit(active, battle.map)
	hud.show_preview(null, null, {})
	hud.show_actions(active, not battle.targets_for(active, false).is_empty(), not battle.targets_for(active, true).is_empty())
	hud.hint("選擇行動")


func _on_action(action: String) -> void:
	if state != State.ACTION:
		return
	match action:
		"attack", "skill":
			use_skill = action == "skill"
			_preview_tile = Vector2i(-1, -1)
			state = State.TARGET
			hud.hide_actions()
			var rng := Rules.attack_range(active, battle.map, use_skill)
			view.attack_tiles = battle.map.tiles_in_range(active.pos, rng.x, rng.y)
			view.target_tiles = battle.targets_for(active, use_skill)
			hud.hint("點閃爍的目標" + ("（治療同伴）" if Rules.skill_kind(active, use_skill) == "heal" else "") + "　·　右鍵返回")
		"wait":
			state = State.FACING
			hud.hide_actions()
			hud.show_facing(true)
			hud.hint("選擇朝向（背面受擊 ×1.3，側面 ×1.15）")
		"cancel":
			_cancel()


func _on_facing(dir: Vector2i) -> void:
	if state != State.FACING:
		return
	battle.wait(active, dir)
	_after_player_action()


func _cancel() -> void:
	match state:
		State.MOVE:
			_set_idle()
		State.ACTION:
			# 退回移動前的位置
			active.pos = _orig_pos
			active.facing = _orig_facing
			var u := active
			_set_idle()
			_select(u.pos)
		State.TARGET, State.FACING:
			_back_to_action()


func _back_to_action() -> void:
	hud.show_facing(false)
	_show_action_menu()


func _update_preview(p: Vector2i) -> void:
	_preview_tile = p if p in view.target_tiles else Vector2i(-1, -1)
	view.hover_tile = p
	if p in view.target_tiles:
		var t := battle.unit_at(p)
		hud.show_preview(active, t, Rules.preview(active, t, battle.map, use_skill))
	else:
		hud.show_preview(null, null, {})


func _execute(target: Unit) -> void:
	state = State.BUSY
	view.attack_tiles = []
	view.target_tiles = []
	hud.show_preview(null, null, {})
	await _play_action(active, target, use_skill)
	_after_player_action()


func _after_player_action() -> void:
	hud.show_facing(false)
	if battle.result != "":
		_finish()
		return
	_set_idle()
	if battle.all_acted(Unit.PLAYER):
		await get_tree().create_timer(0.3).timeout
		_on_end_turn()


# ---------- 行動演出 ----------

func _play_action(u: Unit, target: Unit, skill: bool) -> void:
	var events := battle.perform(u, target, skill)
	for ev in events:
		if ev["type"] == "death":
			view._alpha[ev["unit"]] = 1.0
	if target != u:
		await view.animate_attack(u, target)
	for ev in events:
		var t: Unit = ev["unit"]
		match ev["type"]:
			"skill":
				view.popup(u, ev["name"], Color("a0c8ff"))
				await get_tree().create_timer(0.25).timeout
			"damage":
				var col := Color("ffffff")
				if ev.get("counter", 1.0) > 1.0 or ev.get("side", "") == "back":
					col = Color("ffd060")
				view.popup(t, str(ev["amount"]), col)
				await view.animate_flash(t)
				if ev.get("side", "") == "back":
					view.popup(t, "背擊！", Color("ff9a40"))
				await get_tree().create_timer(0.15).timeout
			"heal":
				view.popup(t, "+%d" % ev["amount"], Color("4ade80"))
				await get_tree().create_timer(0.35).timeout
			"push":
				await view.animate_push(t, ev["from"], ev["to"])
			"bump":
				view.popup(t, "撞擊！", Color("ff9a40"))
			"fall":
				view.popup(t, "跌落！", Color("ff9a40"))
			"fall_out":
				view.popup(t, "墜崖！", Color("ff5050"))
				await view.animate_fall_out(t)
			"death":
				await view.animate_death(t)
	if hud.info_panel.visible:
		hud.show_unit(target if target.alive() else u, battle.map)


# ---------- 敵方回合 ----------

func _on_end_turn() -> void:
	if battle.phase != Battle.PHASE_PLAYER or state == State.DONE:
		return
	if state == State.BUSY:
		return
	if state == State.ACTION:
		_cancel()
	state = State.BUSY
	view.clear_highlights()
	hud.hide_actions()
	hud.show_facing(false)
	battle.start_phase(Battle.PHASE_ENEMY)
	hud.set_turn(battle.turn, battle.phase)
	hud.hint("")
	await hud.show_banner("敵方階段", Color("ff7f7f"))
	for e in battle.team_units(Unit.ENEMY):
		if not e.alive() or battle.result != "":
			continue
		var plan := BattleAI.plan(battle, e)
		var parents := {}
		battle.map.reachable(e, battle.units, parents)
		var path := BattleMap.path_from(parents, e.pos, plan["move_to"])
		view.selected = e
		battle.move_unit(e, plan["move_to"])
		await view.animate_path(e, path)
		var tgt: Unit = plan["target"]
		if tgt != null:
			await get_tree().create_timer(0.15).timeout
			await _play_action(e, tgt, plan["use_skill"])
		else:
			var near := BattleAI.nearest(e.pos, battle.team_units(Unit.PLAYER))
			if near != null:
				e.facing = Rules.dir_of(e.pos, near.pos)
			e.acted = true
		view.selected = null
		await get_tree().create_timer(0.2).timeout
	if battle.result != "":
		_finish()
		return
	battle.start_phase(Battle.PHASE_PLAYER)
	_set_idle()
	await hud.show_banner("我方階段", Color("7fb2ff"))


func _finish() -> void:
	state = State.DONE
	view.clear_highlights()
	hud.hide_actions()
	hud.hint("")
	hud.show_result(battle.result)
