extends SceneTree
## 把主要界面截图保存到指定目录，用来检查画面。需要图形环境。
## 运行: godot --path . --script tests/screenshots.gd -- /tmp/shots

const TEST_SAVE := "user://shot_save.dat"

var out := "user://shots"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()

func _shot(name: String) -> void:
	await create_timer(0.8).timeout  # 等发牌动画结束
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))

func _run() -> void:
	var main = load("res://main.tscn").instantiate()
	main.save_path = TEST_SAVE
	root.add_child(main)
	main.audio.music_volume = 0.0
	main.audio.sfx_volume = 0.0
	await _shot("1_title")
	main.new_run(3)
	await _shot("2_map")
	main.run.floor_index = 4
	main.start_combat(["bandit", "archer", "shambler"], "fight")
	await _shot("3_combat")
	main.start_combat(["kazan"], "boss")
	await _shot("4_boss")
	main.start_combat(["mire_stalker", "ash_bat", "footman"], "fight")
	await _shot("5_beasts")
	main.start_combat(["ironjaw", "warden"], "elite")
	await _shot("6_elites")
	main.run.gold = 300
	main.show_shop()
	await _shot("7_shop")
	var drops: Array = [main.run.make_item(0), main.run.make_item(2), main.run.make_item(4)]
	for item in drops:
		main.run.add_loot(item)
	main.show_reward("获得 58 金币", [{"id": "unleash"}, {"id": "momentum"}, {"id": "execute", "up": true}], drops)
	await _shot("8_reward")
	for rarity in [4, 1, 2]:
		main.run.add_loot(main.run.make_item(rarity, ["weapon", "armor", "trinket"][rarity % 3]))
	for rarity in 5:
		main.run.add_loot(main.run.make_item(rarity, "weapon"))
	main.show_equipment()
	await _shot("9_equipment")
	main.close_modal()
	main.start_combat(["bandit", "archer"], "fight")
	await _shot("10_geared_combat")
	main.queue_free()
	await create_timer(0.3).timeout
	DirAccess.remove_absolute(TEST_SAVE)
	quit()
