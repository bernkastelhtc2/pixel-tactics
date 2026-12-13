extends SceneTree
## 截圖工具：xvfb-run godot --script tools/shot.gd -- <輸出資料夾>

var main: Node
var out_dir := "/tmp/shots"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run()


func wait(sec: float) -> void:
	await create_timer(sec).timeout


func shot(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(out_dir + "/" + name + ".png")
	print("saved ", name)


func _run() -> void:
	await wait(1.5)
	await shot("01_start")
	# 選卡隆
	main._click(Vector2i(3, 8))
	await wait(0.3)
	await shot("02_move_range")
	main._click(Vector2i(4, 6))
	await wait(1.0)
	await shot("03_action_menu")
	main._on_action("wait")
	await wait(0.2)
	await shot("04_facing")
	main._on_facing(Vector2i(0, -1))
	# 看敵人範圍
	main._click(Vector2i(6, 3))
	await wait(0.3)
	await shot("05_enemy_range")
	main._set_idle()
	main._on_end_turn()
	await wait(6.0)
	await shot("06_after_enemy")
	await wait(4.0)
	await shot("07_later")
	# 卡隆原地使用突刺擊退
	var garon: Unit = main.battle.units[1]
	main._click(garon.pos)
	main._click(garon.pos)
	await wait(0.3)
	main._on_action("skill")
	await wait(0.2)
	var tiles: Array = main.view.target_tiles
	print("garon targets: ", tiles)
	if not tiles.is_empty():
		main._click(tiles[0])
		await wait(0.1)
		await shot("08_preview")
		main._click(tiles[0])
		await wait(0.5)
		await shot("09_hit")
		await wait(1.5)
		await shot("10_after_hit")
	quit()
