extends Control
## 界面流程：标题 → 地图 → 战斗 / 营地 / 商队 / 奇遇 / 宝箱 → 结局。

const Data = preload("res://scripts/core/data.gd")
const RunState = preload("res://scripts/core/run_state.gd")
const Combat = preload("res://scripts/core/combat.gd")
const Art = preload("res://scripts/ui/art.gd")
const UI = preload("res://scripts/ui/ui.gd")
const CardView = preload("res://scripts/ui/card_view.gd")
const CombatScreen = preload("res://scripts/ui/combat_screen.gd")
const MapScreen = preload("res://scripts/ui/map_screen.gd")
const GameAudio = preload("res://scripts/ui/audio.gd")
const EquipmentPanel = preload("res://scripts/ui/equipment_panel.gd")
const Fx = preload("res://scripts/ui/fx.gd")

const LEVEL_UP_DELAY := 0.7  # 等胜利音效过去一些再放升级

var save_path := RunState.SAVE_PATH
var run
var screen: Control
var audio: Node
var _top: Control
var _hp_label: Label
var _modal: Control
var _gear_changed := false
var _refresh := Callable()  # 换装或卖装备后重绘当前界面

func _ready() -> void:
	theme = UI.theme()
	audio = GameAudio.new()
	add_child(audio)
	get_tree().node_added.connect(_on_node_added)
	show_title()

func _on_node_added(node: Node) -> void:
	if node is Button:
		node.pressed.connect(audio.play.bind("click"))

# 弹窗打开时，快捷键不应穿透到下面的战斗界面
func _input(event: InputEvent) -> void:
	if _modal and event is InputEventKey:
		if event.pressed and event.keycode == KEY_ESCAPE:
			close_modal()
		get_viewport().set_input_as_handled()

func show_sound_settings() -> void:
	close_modal()
	_modal = UI.overlay(self, 0.93)
	UI.label(_modal, "声音设置", Rect2(0, 180, 1280, 50), 32, Color("f0d488"))
	var sliders: Array[HSlider] = []
	for i in 2:
		UI.label(_modal, ["音乐", "音效"][i], Rect2(360, 280 + i * 70, 100, 30), 22)
		var slider := HSlider.new()
		slider.position = Vector2(480, 286 + i * 70)
		slider.size = Vector2(400, 20)
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = [audio.music_volume, audio.sfx_volume][i]
		_modal.add_child(slider)
		sliders.append(slider)
	for slider in sliders:
		slider.value_changed.connect(func(_v): audio.set_volumes(sliders[0].value, sliders[1].value))
	sliders[1].drag_ended.connect(func(_changed): audio.play("hit"))
	UI.button(_modal, "返回", Rect2(565, 460, 150, 46), close_modal)

# ---------- 通用 ----------

func _set_screen(node: Control, with_top := true) -> void:
	_gear_changed = false
	_refresh = Callable()
	close_modal()
	for old in [screen, _top]:
		if old:
			remove_child(old)
			old.queue_free()
	_top = null
	screen = node
	add_child(screen)
	if with_top:
		_build_top()

func _blank(title: String) -> Control:
	var c := Control.new()
	c.set_anchors_preset(PRESET_FULL_RECT)
	var theme_index: int = run.act if run else 0
	c.draw.connect(func():
		Art.backdrop(c, c.size, theme_index)
		c.draw_rect(Rect2(0, 0, c.size.x, c.size.y), Color(0.05, 0.04, 0.08, 0.55)))
	if title != "":
		UI.label(c, title, Rect2(0, 70, 1280, 50), 34, Color("f0d488"))
	return c

func _build_top() -> void:
	if _top:
		remove_child(_top)
		_top.queue_free()
	_top = ColorRect.new()
	_top.color = Color(0.06, 0.05, 0.09, 0.92)
	_top.size = Vector2(1280, 52)
	_top.z_index = 8
	add_child(_top)
	var hp_text := "生命 %d / %d" % [run.hp, run.max_hp]
	if screen is CombatScreen:
		hp_text = "生命 %d / %d" % [screen.combat.player.hp, run.max_hp]
	_hp_label = UI.label(_top, hp_text, Rect2(16, 10, 170, 32), 19, Color("ff8a80"), false)
	UI.button(_top, "属性装备 %d" % run.bag.size(), Rect2(932, 8, 122, 36), show_equipment, 16)
	UI.button(_top, "声音", Rect2(1062, 8, 78, 36), show_sound_settings, 16)
	UI.label(_top, "金币 %d" % run.gold, Rect2(190, 10, 120, 32), 19, Color("ffd58a"), false)
	UI.label(_top, "第%d章 %d/%d" % [run.act + 1, run.floor_index + 1, run.map.size()], Rect2(320, 10, 135, 32), 17, Color("b9b4a6"), false)
	var level_text := "等级 %d（满级）" % run.level
	if run.level < Data.MAX_LEVEL:
		level_text = "等级 %d · 经验 %d/%d" % [run.level, run.xp, Data.xp_to_next(run.level)]
	UI.label(_top, level_text, Rect2(470, 10, 220, 32), 17, Color("c9a6ff"), false)
	UI.button(_top, "遗物 %d" % run.relics.size(), Rect2(838, 8, 86, 36), show_relics, 16)
	UI.button(_top, "牌组 %d" % run.deck.size(), Rect2(1150, 8, 116, 36),
		func(): show_cards("当前牌组", run.deck), 16)

func show_relics() -> void:
	close_modal()
	_modal = UI.overlay(self, 0.95)
	UI.label(_modal, "遗物（%d）" % run.relics.size(), Rect2(0, 20, 1280, 44), 32, Color("f0d488"))
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(100, 90)
	scroll.size = Vector2(1100, 540)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_modal.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)
	for id in run.relics:
		var r: Dictionary = Data.RELICS[id]
		var entry := Panel.new()
		entry.custom_minimum_size = Vector2(530, 86)
		entry.mouse_filter = MOUSE_FILTER_PASS
		entry.add_theme_stylebox_override("panel", UI.box(Color("221e2e"), Color("a9946a")))
		grid.add_child(entry)
		UI.label(entry, r.name, Rect2(18, 8, 494, 30), 20, Color("f0d488"), false)
		UI.label(entry, r.desc, Rect2(18, 42, 494, 34), 16, Color("efe8da"), false)
	UI.button(_modal, "返回", Rect2(565, 652, 150, 46), close_modal)

func close_modal() -> void:
	if _modal:
		remove_child(_modal)
		_modal.queue_free()
		_modal = null
	# 顶栏等弹窗关掉后再重建，否则新顶栏会盖在弹窗上面接收点击
	if _gear_changed:
		_gear_changed = false
		_build_top()
		if _refresh.is_valid():
			_refresh.call()

func show_equipment() -> void:
	close_modal()
	var panel := EquipmentPanel.new()
	panel.setup(run, screen is CombatScreen)
	panel.closed.connect(close_modal)
	panel.sold.connect(audio.play.bind("coin"))
	panel.changed.connect(func():
		_gear_changed = true
		# 只有地图界面是存档点
		if screen is MapScreen:
			run.save(save_path))
	_modal = panel
	add_child(panel)

## 网格展示卡牌；传入 on_pick 时可以点选。
func show_cards(title: String, cards: Array, on_pick := Callable(), cancellable := true) -> void:
	close_modal()
	_modal = UI.overlay(self, 0.95)
	UI.label(_modal, title, Rect2(0, 16, 1280, 40), 26, Color("f0d488"))
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(120, 76)
	scroll.size = Vector2(1060, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_modal.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 24)
	scroll.add_child(grid)
	for inst in cards:
		var view := CardView.create(inst)
		view.mouse_filter = MOUSE_FILTER_PASS
		if on_pick.is_valid():
			view.chosen.connect(func():
				close_modal()
				on_pick.call(inst))
		grid.add_child(view)
	if cards.is_empty():
		UI.label(_modal, "这里没有牌。", Rect2(0, 300, 1280, 40), 20)
	if cancellable:
		UI.button(_modal, "返回", Rect2(565, 652, 150, 46), close_modal)

# ---------- 标题 ----------

func show_title() -> void:
	run = null
	var c := _blank("")
	var figures := Control.new()
	figures.draw.connect(func():
		figures.draw_set_transform(Vector2(210, 620), 0, Vector2(1.7, 1.7))
		Art.creature(figures, "hero", Color("8f9bb0"))
		figures.draw_set_transform(Vector2(1030, 620), 0, Vector2(1.7, 1.7))
		Art.creature(figures, "dragon", Color("b5432f")))
	c.add_child(figures)
	UI.label(c, "烬冠远征", Rect2(0, 110, 1280, 110), 84, Color("f0d488"))
	UI.label(c, "三位远征者，穿越三重险地，夺回烬冠", Rect2(0, 228, 1280, 36), 20)
	var y := 330
	var probe := RunState.new()
	if probe.load_save(save_path):
		UI.button(c, "继续远征", Rect2(520, y, 240, 56), continue_run, 24)
		y += 72
	UI.button(c, "新的远征", Rect2(520, y, 240, 56), show_hero_select, 24)
	UI.button(c, "声音设置", Rect2(520, y + 72, 240, 56), show_sound_settings, 24)
	UI.button(c, "退出", Rect2(520, y + 144, 240, 56), func(): get_tree().quit(), 24)
	_set_screen(c, false)
	audio.play_music("title")

func show_hero_select() -> void:
	var c := _blank("选择远征者")
	var i := 0
	for id in Data.HEROES:
		var hero: Dictionary = Data.HEROES[id]
		var x := 70 + i * 390
		var figure := Control.new()
		figure.draw.connect(func():
			figure.draw_style_box(UI.box(Color("221e2e"), Color(hero.color), 14), Rect2(x, 150, 360, 440))
			figure.draw_set_transform(Vector2(x + 180, 405), 0, Vector2(1.4, 1.4))
			Art.creature(figure, hero.art, Color(hero.color)))
		c.add_child(figure)
		UI.label(c, hero.name, Rect2(x, 418, 360, 36), 28, Color("f0d488"))
		UI.label(c, "生命 %d · 初始遗物「%s」" % [hero.hp, Data.RELICS[hero.relic].name], Rect2(x, 456, 360, 24), 15, Color("b9b4a6"))
		UI.label(c, hero.desc, Rect2(x + 20, 482, 320, 56), 16)
		UI.button(c, "选择" + hero.name, Rect2(x + 80, 542, 200, 38), func(): new_run(-1, id), 18)
		i += 1
	UI.button(c, "返回", Rect2(565, 640, 150, 46), show_title)
	_set_screen(c, false)

func new_run(seed_value := -1, hero_id := "warrior") -> void:
	run = RunState.new()
	run.start(seed_value, hero_id)
	show_map()

func continue_run() -> void:
	run = RunState.new()
	if run.load_save(save_path):
		show_map()
	else:
		show_hero_select()

# ---------- 地图 ----------

func show_map() -> void:
	run.save(save_path)
	var m := MapScreen.new()
	m.setup(run)
	m.node_chosen.connect(enter_node)
	_set_screen(m)
	audio.play_music("map")

func enter_node(r: int) -> void:
	var type: String = run.move_to(r)
	match type:
		"fight", "elite", "boss": start_combat(run.encounter_for(type), type)
		"rest": show_rest()
		"shop": show_shop()
		"event": show_event(run.next_event())
		"treasure": show_treasure()
		"dungeon": show_dungeon()

# ---------- 副本 ----------

func show_dungeon() -> void:
	var info: Dictionary = Data.ACTS[run.act].dungeon
	var c := _blank("副本 · %s" % info.name)
	UI.label(c, "里面要连续打 3～5 场，最后一场是首领「%s」。\n两场之间只回复 10%% 生命，进去后不能撤退。\n击败首领必定获得一件绿色到橙色的装备。\n\n当前生命 %d / %d" % [
		Data.ENEMIES[info.boss[0]].name, run.hp, run.max_hp], Rect2(240, 160, 800, 240), 21)
	UI.button(c, "进入副本", Rect2(400, 450, 220, 56), enter_dungeon, 21)
	UI.button(c, "绕过", Rect2(660, 450, 220, 56), show_map, 21)
	_set_screen(c)
	_refresh = show_dungeon

func enter_dungeon() -> void:
	run.start_dungeon()
	_next_dungeon_fight()

func _next_dungeon_fight() -> void:
	var last: bool = run.dungeon.size() == 1
	start_combat(run.dungeon[0], "dungeon_boss" if last else "dungeon")
	UI.label(screen, "%s · 第 %d / %d 战%s" % [Data.ACTS[run.act].dungeon.name, run.dungeon_total - run.dungeon.size() + 1,
		run.dungeon_total, "（首领）" if last else ""], Rect2(16, 60, 380, 28), 18, Color("c9a6ff"), false)

# ---------- 战斗与奖励 ----------

func start_combat(enemy_ids: Array, kind: String) -> void:
	var combat := Combat.new()
	combat.setup(run, enemy_ids)
	var s := CombatScreen.new()
	s.setup(combat)
	s.view_pile.connect(show_cards)
	s.finished.connect(_on_combat_finished.bind(kind))
	s.sfx.connect(audio.play)
	_set_screen(s)
	s.changed.connect(_build_top)
	s.hp_shown.connect(func(hp): _hp_label.text = "生命 %d / %d" % [hp, run.max_hp])
	audio.play_music("boss" if kind in ["boss", "dungeon_boss"] else Data.ACTS[run.act].music)

func _on_combat_finished(result: String, kind: String) -> void:
	if result == "lose":
		show_end(false)
		return
	if kind == "boss" and run.is_last_act():
		show_end(true)
		return
	var relic := ""
	if kind in ["elite", "boss"]:
		relic = run.random_relic()
		if relic != "":
			run.add_relic(relic)
	var loot: Dictionary = run.roll_loot(screen.combat.enemies.map(func(e): return e.id))
	var lines := "获得 %d 金币" % loot.gold
	if loot.xp > 0:
		lines += "、%d 经验" % loot.xp
	if relic != "":
		lines += "，以及遗物「%s」：%s" % [Data.RELICS[relic].name, Data.RELICS[relic].desc]
	if loot.levels > 0:
		lines += "\n升到 %d 级！%s。" % [run.level, Data.level_up_text(run.level, loot.levels, "、")]
	var title := "胜利！"
	var rare_bonus := 0.12 if kind == "elite" else 0.0
	var on_done := show_map
	if kind == "dungeon":
		title = "副本第 %d / %d 战胜利" % [run.dungeon_total - run.dungeon.size() + 1, run.dungeon_total]
		lines += "\n稍作喘息，回复 %d 生命。选牌后进入下一场。" % run.advance_dungeon()
		on_done = _next_dungeon_fight
	elif kind == "dungeon_boss":
		run.advance_dungeon()
		title = "副本通关！"
		lines += "\n「%s」被肃清了。" % Data.ACTS[run.act].dungeon.name
		rare_bonus = 0.3
	elif kind == "boss":
		title = "第 %d 章通关！" % (run.act + 1)
		var outro: String = Data.ACTS[run.act].outro
		run.next_act()
		lines += "\n%s伤势痊愈，前方是%s。" % [outro, Data.ACTS[run.act].name]
		rare_bonus = 1.0  # 首领奖励全是稀有牌
	show_reward(lines, run.card_choices(3, rare_bonus), loot.items, title, on_done)
	audio.play_music("map")
	audio.play("win")
	# 放在这里而不是 show_reward 里：换装后重绘奖励界面时不应重播
	if loot.levels > 0:
		Fx.level_up(screen, run.level, loot.levels, LEVEL_UP_DELAY)
		get_tree().create_timer(LEVEL_UP_DELAY).timeout.connect(audio.play.bind("levelup"))

func show_reward(text: String, choices: Array, items: Array = [], title := "胜利！", on_done := Callable()) -> void:
	if not on_done.is_valid():
		on_done = show_map
	var c := _blank(title)
	UI.label(c, text, Rect2(100, 116, 1080, 88), 18)
	UI.label(c, "选择一张牌加入牌组", Rect2(0, 208, 1280, 32), 20, Color("b9b4a6"))
	for i in choices.size():
		var inst: Dictionary = choices[i]
		var view := CardView.create(inst)
		view.position = Vector2(355 + i * 210, 260)
		view.chosen.connect(func():
			run.deck.append(inst)
			on_done.call())
		c.add_child(view)
	UI.button(c, "都不要", Rect2(420, 530, 200, 50), on_done)
	UI.button(c, "整理装备", Rect2(660, 530, 200, 50), show_equipment)
	var width := minf(400.0, 1200.0 / maxi(items.size(), 1))
	for i in items.size():
		var item: Dictionary = items[i]
		var tint := Color(Data.RARITIES[item.rarity].color)
		var worn: bool = is_same(run.equipment.get(item.slot), item)
		var state := "（已穿戴）" if worn else ("" if item in run.bag else "（已卖出）")
		var chip := UI.label(c, "", Rect2(640 - width * items.size() / 2 + width * i + 6, 604, width - 12, 70))
		chip.add_theme_stylebox_override("normal", UI.box(Color("221e2e"), tint))
		chip.tooltip_text = "%s · %s" % [Data.RARITIES[item.rarity].name, Data.SLOTS[item.slot]]
		chip.mouse_filter = MOUSE_FILTER_STOP
		UI.gear_icon(chip, Rect2(10, 11, 48, 48), item.slot, run.hero, tint)
		UI.label(chip, "掉落：%s%s\n%s" % [item.name, state, Data.item_stats_text(item)], Rect2(62, 0, width - 80, 70), 15, tint)
	_set_screen(c)
	_refresh = show_reward.bind(text, choices, items, title, on_done)

func show_treasure() -> void:
	var relic: String = run.random_relic()
	var gold: int = run.rng.randi_range(25, 45)
	run.gold += gold
	var text := "箱子里有 %d 金币。" % gold
	if relic != "":
		run.add_relic(relic)
		text += "\n\n遗物「%s」：%s" % [Data.RELICS[relic].name, Data.RELICS[relic].desc]
	_message("宝箱", text)
	audio.play("coin")

func _message(title: String, text: String) -> void:
	var c := _blank(title)
	UI.label(c, text, Rect2(240, 190, 800, 200), 22)
	UI.button(c, "继续前进", Rect2(540, 450, 200, 54), show_map, 20)
	_set_screen(c)

# ---------- 营地 ----------

func show_rest() -> void:
	var c := _blank("营地")
	UI.label(c, "篝火噼啪作响。今晚只够做一件事。", Rect2(0, 160, 1280, 40), 20)
	var amount: int = int(run.max_hp * 0.3) + (10 if run.has_relic("camp_spice") else 0)
	UI.button(c, "休息（回复 %d 生命）" % amount, Rect2(490, 270, 300, 60), func():
		run.heal(amount)
		show_map(), 21)
	var options: Array = run.deck.filter(func(card): return Data.can_upgrade(card))
	var smith := UI.button(c, "锻造（升级一张牌）", Rect2(490, 350, 300, 60), func():
		show_cards("选择要升级的牌", options, func(card):
			card.up = true
			_message("锻造完成", "「%s」变得更锋利了。" % Data.card(card).name)), 21)
	smith.disabled = options.is_empty()
	_set_screen(c)

# ---------- 商队 ----------

func show_shop() -> void:
	var stock := {"cards": [], "relics": [], "removed": false}
	for inst in run.card_choices(5, 0.05):
		var base: int = {"common": 45, "uncommon": 70, "rare": 125}[Data.CARDS[inst.id].rarity]
		stock.cards.append({"item": inst, "price": base + run.rng.randi_range(-5, 8), "sold": false})
	var picked: Array = []
	for i in 2:
		var id: String = run.random_relic(picked)
		if id != "":
			picked.append(id)
			stock.relics.append({"item": id, "price": run.rng.randi_range(130, 170), "sold": false})
	_render_shop(stock)

func _render_shop(stock: Dictionary) -> void:
	var c := _blank("行脚商队")
	for i in stock.cards.size():
		var entry: Dictionary = stock.cards[i]
		if entry.sold:
			continue
		var view := CardView.create(entry.item)
		view.position = Vector2(175 + i * 195, 140)
		view.playable = run.gold >= entry.price
		view.chosen.connect(func():
			if _buy(entry):
				run.deck.append(entry.item)
				_render_shop(stock))
		c.add_child(view)
		UI.label(c, "%d 金币" % entry.price, Rect2(view.position.x, 356, 150, 30), 18, Color("ffd58a"))
	for i in stock.relics.size():
		var entry: Dictionary = stock.relics[i]
		if entry.sold:
			continue
		var r: Dictionary = Data.RELICS[entry.item]
		var b := UI.button(c, "%s（%d 金币）\n%s" % [r.name, entry.price, r.desc], Rect2(175 + i * 480, 420, 450, 90), func():
			if _buy(entry):
				run.add_relic(entry.item)
				_render_shop(stock), 17)
		b.disabled = run.gold < entry.price
	var remove := UI.button(c, "移除一张牌（%d 金币）" % run.remove_cost, Rect2(330, 540, 300, 54), func():
		show_cards("选择要移除的牌", run.deck, func(card):
			run.gold -= run.remove_cost
			run.remove_cost += 25
			run.deck.erase(card)
			stock.removed = true
			_render_shop(stock)))
	remove.disabled = stock.removed or run.gold < run.remove_cost
	UI.button(c, "离开", Rect2(690, 540, 240, 54), show_map)
	_set_screen(c)
	_refresh = _render_shop.bind(stock)

func _buy(entry: Dictionary) -> bool:
	if entry.sold or run.gold < entry.price:
		return false
	run.gold -= entry.price
	entry.sold = true
	audio.play("coin")
	return true

# ---------- 奇遇 ----------

func show_event(event: Dictionary) -> void:
	var c := _blank(event.title)
	UI.label(c, event.text, Rect2(240, 160, 800, 120), 21)
	for i in event.choices.size():
		var choice: Dictionary = event.choices[i]
		var b := UI.button(c, choice.label, Rect2(340, 320 + i * 72, 600, 56), resolve_choice.bind(choice))
		b.disabled = run.gold < choice.get("cost", 0)
	_set_screen(c)
	_refresh = show_event.bind(event)

func resolve_choice(choice: Dictionary) -> void:
	run.gold -= choice.get("cost", 0)
	var notes: Array[String] = []
	var pick := ""
	for fx in choice.fx:
		match fx[0]:
			"hp":
				run.hp = maxi(1, run.hp + fx[1])
				notes.append("生命 %d。" % fx[1])
			"heal":
				run.heal(fx[1])
				notes.append("回复了生命。")
			"max_hp":
				run.max_hp += fx[1]
				run.hp += fx[1]
				notes.append("最大生命 +%d。" % fx[1])
			"gold":
				run.gold += fx[1]
				notes.append("获得 %d 金币。" % fx[1])
			"relic":
				var id: String = run.random_relic()
				if id != "":
					run.add_relic(id)
					notes.append("获得遗物「%s」。" % Data.RELICS[id].name)
			"add_card":
				run.deck.append({"id": fx[1], "up": false})
				notes.append("牌组加入了「%s」。" % Data.CARDS[fx[1]].name)
			"upgrade_random":
				var name: String = run.upgrade_random()
				if name != "":
					notes.append("「%s」已升级。" % name)
			"upgrade_pick", "remove_pick":
				pick = fx[0]
	if pick == "upgrade_pick":
		var options: Array = run.deck.filter(func(card): return Data.can_upgrade(card))
		show_cards("选择要升级的牌", options, func(card):
			card.up = true
			_message("奇遇", "「%s」已升级。" % Data.card(card).name), options.is_empty())
		if options.is_empty():
			show_map()
	elif pick == "remove_pick":
		show_cards("选择要移除的牌", run.deck, func(card):
			run.deck.erase(card)
			_message("奇遇", "\n".join(notes + ["移除了「%s」。" % Data.card(card).name])), false)
	elif notes.is_empty():
		show_map()
	else:
		_message("奇遇", "\n".join(notes))

# ---------- 结局 ----------

func show_end(win: bool) -> void:
	RunState.delete_save(save_path)
	var c := _blank("蚀月崩落！" if win else "远征失败")
	var hero: Dictionary = Data.HEROES[run.hero]
	var text: String = hero.win if win else hero.lose
	UI.label(c, "%s\n\n第 %d 章进度 %d / %d ，等级 %d，牌组 %d 张，遗物 %d 件" % [text, run.act + 1, run.floor_index + 1, run.map.size(), run.level, run.deck.size(), run.relics.size()],
		Rect2(240, 190, 800, 200), 22)
	UI.button(c, "返回标题", Rect2(540, 450, 200, 54), show_title, 20)
	_set_screen(c, false)
	audio.play_music("")
	audio.play("win" if win else "lose")
