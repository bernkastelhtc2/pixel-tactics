class_name Hud
extends CanvasLayer
## 介面：回合資訊、角色資料、行動選單、傷害預覽、朝向選擇、結果畫面。

signal action_chosen(action: String)  # "attack" / "skill" / "wait" / "cancel"
signal facing_chosen(dir: Vector2i)
signal end_turn_pressed
signal restart_pressed

const FS := 24  # 像素字體 12px 的兩倍，保持清晰

var font: Font
var turn_label: Label
var end_turn_btn: Button
var info_panel: PanelContainer
var info_label: RichTextLabel
var action_box: VBoxContainer
var skill_btn: Button
var attack_btn: Button
var facing_box: GridContainer
var preview_panel: PanelContainer
var preview_label: RichTextLabel
var hint_label: Label
var banner: Label
var result_panel: PanelContainer
var result_label: Label


func build(f: Font) -> void:
	font = f
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var theme := Theme.new()
	theme.default_font = font
	theme.default_font_size = FS
	theme.set_stylebox("normal", "Button", _box(Color("2a2442"), Color("8f86c0")))
	theme.set_stylebox("hover", "Button", _box(Color("3c3460"), Color("f0d070")))
	theme.set_stylebox("pressed", "Button", _box(Color("1c1830"), Color("f0d070")))
	theme.set_stylebox("disabled", "Button", _box(Color("1e1b2c"), Color("4a4566")))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_color("font_disabled_color", "Button", Color("6a6488"))
	theme.set_stylebox("panel", "PanelContainer", _box(Color(0.08, 0.06, 0.14, 0.88), Color("6a5fa0")))
	root.theme = theme

	# 頂部
	turn_label = Label.new()
	turn_label.position = Vector2(20, 14)
	_outline(turn_label)
	root.add_child(turn_label)

	end_turn_btn = Button.new()
	end_turn_btn.text = "結束回合"
	end_turn_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	end_turn_btn.offset_left = -180
	end_turn_btn.offset_top = 12
	end_turn_btn.offset_right = -20
	end_turn_btn.pressed.connect(func(): end_turn_pressed.emit())
	root.add_child(end_turn_btn)

	var restart_btn := Button.new()
	restart_btn.text = "重新開始"
	restart_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	restart_btn.offset_left = -360
	restart_btn.offset_top = 12
	restart_btn.offset_right = -200
	restart_btn.pressed.connect(func(): restart_pressed.emit())
	root.add_child(restart_btn)

	# 左下：角色資料
	info_panel = PanelContainer.new()
	info_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	info_panel.offset_left = 16
	info_panel.offset_top = -230
	info_panel.offset_right = 380
	info_panel.offset_bottom = -16
	info_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	info_label = _rich()
	info_label.custom_minimum_size = Vector2(330, 0)
	info_panel.add_child(info_label)
	info_panel.visible = false
	root.add_child(info_panel)

	# 右下：行動選單
	action_box = VBoxContainer.new()
	action_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	action_box.offset_left = -260
	action_box.offset_top = -250
	action_box.offset_right = -20
	action_box.offset_bottom = -20
	action_box.alignment = BoxContainer.ALIGNMENT_END
	action_box.add_theme_constant_override("separation", 8)
	attack_btn = _action_button("攻擊", "attack")
	skill_btn = _action_button("技能", "skill")
	_action_button("待機", "wait")
	_action_button("取消", "cancel")
	action_box.visible = false
	root.add_child(action_box)

	# 右下：朝向選擇（菱形排列，對應等角畫面方向）
	facing_box = GridContainer.new()
	facing_box.columns = 2
	facing_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	facing_box.offset_left = -300
	facing_box.offset_top = -170
	facing_box.offset_right = -20
	facing_box.offset_bottom = -20
	facing_box.add_theme_constant_override("h_separation", 8)
	facing_box.add_theme_constant_override("v_separation", 8)
	_facing_button("◤ 左上", Vector2i(-1, 0))
	_facing_button("右上 ◥", Vector2i(0, -1))
	_facing_button("◣ 左下", Vector2i(0, 1))
	_facing_button("右下 ◢", Vector2i(1, 0))
	facing_box.visible = false
	root.add_child(facing_box)

	# 右上：傷害預覽
	preview_panel = PanelContainer.new()
	preview_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	preview_panel.offset_left = -400
	preview_panel.offset_top = 70
	preview_panel.offset_right = -20
	preview_panel.offset_bottom = 80
	preview_label = _rich()
	preview_label.custom_minimum_size = Vector2(340, 0)
	preview_panel.add_child(preview_label)
	preview_panel.visible = false
	root.add_child(preview_panel)

	# 底部中央提示
	hint_label = Label.new()
	hint_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint_label.offset_left = -300
	hint_label.offset_right = 300
	hint_label.offset_top = -56
	hint_label.offset_bottom = -20
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(hint_label)
	hint_label.add_theme_color_override("font_color", Color("e8e0ff"))
	root.add_child(hint_label)

	# 階段橫幅
	banner = Label.new()
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	banner.offset_left = -400
	banner.offset_right = 400
	banner.offset_top = -60
	banner.offset_bottom = 0
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_font_size_override("font_size", 48)
	_outline(banner, 10)
	banner.modulate.a = 0.0
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(banner)

	# 結果畫面
	result_panel = PanelContainer.new()
	result_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	result_panel.offset_left = -220
	result_panel.offset_right = 220
	result_panel.offset_top = -110
	result_panel.offset_bottom = 110
	var rv := VBoxContainer.new()
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_theme_constant_override("separation", 24)
	result_label = Label.new()
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.add_theme_font_size_override("font_size", 48)
	rv.add_child(result_label)
	var again := Button.new()
	again.text = "再玩一次"
	again.pressed.connect(func(): restart_pressed.emit())
	rv.add_child(again)
	result_panel.add_child(rv)
	result_panel.visible = false
	root.add_child(result_panel)


func _box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_content_margin_all(10)
	s.content_margin_left = 16
	s.content_margin_right = 16
	return s


func _outline(l: Label, size: int = 6) -> void:
	l.add_theme_constant_override("outline_size", size)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1))


func _rich() -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_override("normal_font", font)
	r.add_theme_font_override("bold_font", font)
	r.add_theme_font_size_override("normal_font_size", FS)
	r.add_theme_font_size_override("bold_font_size", FS)
	return r


func _action_button(text: String, action: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(func(): action_chosen.emit(action))
	action_box.add_child(b)
	return b


func _facing_button(text: String, dir: Vector2i) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(130, 56)
	b.pressed.connect(func(): facing_chosen.emit(dir))
	facing_box.add_child(b)


# ---------- 更新 ----------

func set_turn(turn: int, phase: int) -> void:
	var p := "我方階段" if phase == Battle.PHASE_PLAYER else "敵方階段"
	turn_label.text = "斷崖前哨　第 %d 回合 · %s" % [turn, p]
	end_turn_btn.disabled = phase != Battle.PHASE_PLAYER


func show_unit(u: Unit, map: BattleMap) -> void:
	if u == null:
		info_panel.visible = false
		return
	info_panel.visible = true
	var team_col := "#7fb2ff" if u.team == Unit.PLAYER else "#ff7f7f"
	var t := map.terrain_at(u.pos)
	var lines := []
	lines.append("[color=%s]%s[/color]　%s%s" % [team_col, u.name, Jobs.job_name(u.job), "　[color=#f0c040]首領[/color]" if u.is_boss else ""])
	lines.append("HP %d / %d" % [u.hp, u.max_hp])
	lines.append("攻 %d　防 %d　魔 %d　抗 %d" % [u.atk, u.def, u.mag, u.res])
	lines.append("移動 %d　射程 %d-%d　%s" % [u.move, u.range_min, u.range_max, "飛行" if u.flying else ""])
	if not u.skill.is_empty():
		var cd := "可用" if u.skill_cd <= 0 else "冷卻 %d 回合" % u.skill_cd
		lines.append("技能：%s（%s）" % [u.skill["name"], cd])
		if u.skill.has("desc"):
			lines.append("[color=#b0a8d0]%s[/color]" % u.skill["desc"])
	lines.append("[color=#b0a8d0]地形：%s　高度 %d[/color]" % [BattleMap.TERRAIN_NAMES[t], map.height_at(u.pos)])
	info_label.text = "\n".join(lines)


func show_actions(u: Unit, can_attack: bool, can_skill: bool) -> void:
	action_box.visible = true
	attack_btn.disabled = not can_attack
	skill_btn.text = u.skill.get("name", "技能") if not u.skill.is_empty() else "技能"
	if not u.skill.is_empty() and u.skill_cd > 0:
		skill_btn.text += "（%d）" % u.skill_cd
	skill_btn.disabled = not can_skill


func hide_actions() -> void:
	action_box.visible = false


func show_facing(v: bool) -> void:
	facing_box.visible = v


func show_preview(a: Unit, t: Unit, pv: Dictionary) -> void:
	if pv.is_empty():
		preview_panel.visible = false
		return
	preview_panel.visible = true
	var lines := []
	lines.append("%s → %s" % [a.name, t.name])
	if pv.has("heal"):
		lines.append("[color=#4ade80]回復 %d[/color]" % pv["heal"])
	else:
		lines.append("傷害 [color=#ffd060]%d[/color]　（剩 %d）" % [pv["damage"], maxi(0, t.hp - pv["damage"])])
		var cm: float = pv["counter"]
		if cm > 1.0:
			lines.append("[color=#7fff9f]兵種剋制 ×%.1f[/color]" % cm)
		elif cm < 1.0:
			lines.append("[color=#ff8080]被剋制 ×%.1f[/color]" % cm)
		var hm: float = pv["height"]
		if hm > 1.0:
			lines.append("[color=#7fff9f]居高臨下 ×%.2f[/color]" % hm)
		elif hm < 1.0:
			lines.append("[color=#ff8080]仰攻 ×%.2f[/color]" % hm)
		match pv["side"]:
			"back":
				lines.append("[color=#7fff9f]背擊 ×1.3[/color]")
			"side":
				lines.append("[color=#7fff9f]側擊 ×1.15[/color]")
		if pv["push"] > 0:
			lines.append("[color=#a0c8ff]擊退 1 格[/color]")
		if pv["kill"]:
			lines.append("[color=#ff5050]可擊破！[/color]")
	preview_label.text = "\n".join(lines)


func hint(text: String) -> void:
	hint_label.text = text


func show_banner(text: String, color: Color) -> void:
	banner.text = text
	banner.add_theme_color_override("font_color", color)
	var tw := create_tween()
	tw.tween_property(banner, "modulate:a", 1.0, 0.2)
	tw.tween_interval(0.7)
	tw.tween_property(banner, "modulate:a", 0.0, 0.3)
	await tw.finished


func show_result(result: String) -> void:
	result_panel.visible = result != ""
	if result == "win":
		result_label.text = "勝利！"
		result_label.add_theme_color_override("font_color", Color("ffd060"))
	elif result == "lose":
		result_label.text = "敗北……"
		result_label.add_theme_color_override("font_color", Color("ff7070"))
