extends SceneTree
## 截取打击动画进行中的几帧，用来检查特效。需要图形环境。
## 运行: godot --path . --script tests/anim_shots.gd -- /tmp/shots

const TEST_SAVE := "user://shot_save.dat"

var out := "user://shots"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))

func _run() -> void:
	var main = load("res://main.tscn").instantiate()
	main.save_path = TEST_SAVE
	root.add_child(main)
	main.audio.music_volume = 0.0
	main.audio.sfx_volume = 0.0
	main.new_run(3)
	main.run.floor_index = 4
	main.start_combat(["bandit", "archer", "shambler"], "fight")
	await _wait(1.0)
	var s = main.screen
	s.combat.hand = [{"id": "sweep"}, {"id": "slash"}, {"id": "guard"}]
	s.combat.energy = 3
	s.refresh()
	s.click_card(0)
	await _wait(0.17)
	await _shot("a_sweep")
	await _wait(0.6)
	s.click_card(1)
	await _wait(0.1)
	await _shot("b_guard")
	await _wait(0.6)
	for e in s.combat.enemies:
		e.moves = [[["atk", 14]]]
	s.end_turn()
	await _wait(0.17)
	await _shot("c_enemy_turn")
	await _wait(2.0)
	await _shot("d_after")
	main.queue_free()
	await _wait(0.3)
	DirAccess.remove_absolute(TEST_SAVE)
	quit()
