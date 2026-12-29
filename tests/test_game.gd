extends SceneTree
## 运行: godot --headless --path . --script tests/test_game.gd

const Data = preload("res://scripts/core/data.gd")
const RunState = preload("res://scripts/core/run_state.gd")
const Combat = preload("res://scripts/core/combat.gd")
const MapScreen = preload("res://scripts/ui/map_screen.gd")
const CombatScreen = preload("res://scripts/ui/combat_screen.gd")

const TEST_SAVE := "user://test_save.dat"

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_test_rules()
	_test_save()
	_test_levels()
	_test_equipment()
	_test_mage()
	_test_acts()
	_test_ranger()
	_test_dungeon()
	_test_red_gear()
	_test_difficulty()
	_test_control_balance()
	_test_full_runs(300)
	_test_full_runs(300, false)
	_test_full_runs(300, true, "mage")
	_test_full_runs(300, false, "mage")
	_test_full_runs(300, true, "ranger")
	_test_full_runs(300, false, "ranger")
	await _test_ui()
	RunState.delete_save(TEST_SAVE)
	print("全部通过" if failures == 0 else "失败 %d 项" % failures)
	quit(1 if failures > 0 else 0)

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)

func _fight(enemies: Array, hand: Array, seed_value := 1) -> Combat:
	var run := RunState.new()
	run.start(seed_value)
	run.relics = []
	var c := Combat.new()
	c.setup(run, enemies)
	c.hand = hand.map(func(id): return {"id": id})
	return c

func _test_rules() -> void:
	var c := _fight(["deserter"], ["sunder", "slash"])
	var e: Dictionary = c.enemies[0]
	var hp: int = e.hp
	c.play_card(0, e)
	c.play_card(0, e)
	check(hp - e.hp == 9 + 9, "易伤应让后续攻击 +50%")
	check(c.energy == 0, "能量应按费用扣除")

	c = _fight(["deserter"], ["wrath_blow"])
	check(not c.can_play(0), "怒气不足时不能打出")

	c = _fight(["deserter"], ["guard"])
	c.enemies[0].moves = [[["atk", 8]]]
	c.play_card(0)
	c.end_turn()
	check(c.player.hp == 75 - 3, "格挡应抵消伤害")
	check(c.rage == 1, "被攻击应获得怒气")
	check(c.player.block == 0 and c.energy == 3 and c.hand.size() == 5, "新回合应重置格挡、能量并抽牌")

	c = _fight(["deserter"], [])
	c.enemies[0].moves = [[["vuln", 1]], [["atk", 8]]]
	c.enemies[0].move = 0
	c.end_turn()
	c.end_turn()
	check(c.player.hp == 75 - 12, "敌人施加的易伤应在下一次攻击生效")
	check(c.player.vuln == 0, "易伤应随回合衰减")

	c = _fight(["deserter"], ["slash"])
	c.enemies[0].hp = 3
	c.play_card(0, c.enemies[0])
	check(c.result == "win" and c.run.hp == 75, "击杀全部敌人应获胜")

	# 动画依赖事件里的前后数值和出手方
	c = _fight(["deserter"], [])
	c.enemies[0].moves = [[["atk", 8, 2]]]
	c.player.block = 10
	c.events.clear()
	c.end_turn()
	var hits: Array = c.events
	check(hits.size() == 2 and hits[0].kind == "blocked" and hits[1].kind == "hit", "两段攻击应依次为格挡、受伤")
	check(hits[0].block_before == 10 and hits[0].block == 2 and hits[1].hp_before == 75 and hits[1].hp == 69, "事件应记录前后数值")
	check(hits[0].source == c.enemies[0].uid and hits[0].group != hits[1].group, "事件应记录出手方并分段")

	for id in Data.CARDS:
		for up in [false, true]:
			check(Data.describe(Data.card({"id": id, "up": up})) != "", "卡牌描述为空: " + id)

func _test_save() -> void:
	var a := RunState.new()
	a.start(7)
	a.move_to(a.reachable_rows()[0])
	a.save(TEST_SAVE)
	var b := RunState.new()
	check(b.load_save(TEST_SAVE), "应能读取存档")
	check(a.map == b.map and a.deck == b.deck and a.row == b.row, "读档内容应一致")
	check(a.rng.randi() == b.rng.randi(), "读档后随机序列应一致")

func _test_levels() -> void:
	var run := RunState.new()
	run.start(16)
	run.relics = []
	run.hp = 70
	check(run.gain_xp(Data.xp_to_next(1) + Data.xp_to_next(2) + 3) == 2 and run.level == 3 and run.xp == 3, "经验应可一次连升多级")
	check(run.max_hp == 77 and run.hp == 72, "每级生命上限和生命 +1")
	run.add_loot(run.make_item(1, "weapon"))
	var c := _new_combat(run, ["kazan"])
	check(c.player.atk == 3 and c.player.def == 2, "攻防应为等级加装备")
	check(Data.level_bonus("attack", 2) == 0 and Data.level_bonus("attack", 30) == 14 and Data.level_bonus("defense", 30) == 29, "攻击力每 2 级 +1，防御力每级 +1")
	check(Data.level_up_text(2, 1, " ") == "防御力 +1 生命上限 +1" and Data.level_up_text(3, 1, " ") == "攻击力 +1 防御力 +1 生命上限 +1", "升级提示应只列出实际增加的属性")
	var king: Dictionary = c.enemies[0]
	var mult := Data.level_mult(3)
	check(king.max_hp == roundi(170 * Data.ACTS[0].hp_mult * mult.x) and king.max_hp > roundi(170 * Data.ACTS[0].hp_mult), "敌人血量应随等级提高")
	check(king.moves[3][0][1] == roundi(18 * mult.y) and king.moves[3][0][1] > 18, "敌人攻击应随等级提高")

	run.save(TEST_SAVE)
	var loaded := RunState.new()
	check(loaded.load_save(TEST_SAVE) and loaded.level == 3 and loaded.xp == 3, "等级和经验应随存档保存")

	# 等级系统之前的存档没有等级字段
	var file := FileAccess.open(TEST_SAVE, FileAccess.READ)
	var old: Dictionary = file.get_var()
	file.close()
	old.erase("level")
	old.erase("xp")
	for case in [[0, -1, 1], [2, 10, 21]]:  # [章节, 楼层, 应补到的等级]
		old.act = case[0]
		old.floor_index = case[1]
		file = FileAccess.open(TEST_SAVE, FileAccess.WRITE)
		file.store_var(old)
		file.close()
		var legacy := RunState.new()
		check(legacy.load_save(TEST_SAVE) and legacy.level == case[2], "旧存档应按进度补发等级")
		check(legacy.max_hp == old.max_hp + case[2] - 1 and legacy.hp == old.hp + case[2] - 1, "补发等级时应补上生命")

	run.gain_xp(100000)
	check(run.level == Data.MAX_LEVEL and run.xp == 0 and run.max_hp == 75 + 29, "最高 30 级")
	check(run.gain_xp(50) == 0 and run.roll_loot(["ash_bat"]).xp == 0, "满级后不再获得经验")

func _test_equipment() -> void:
	var run := RunState.new()
	run.start(5)
	run.relics = []
	var sword := run.make_item(4, "weapon")
	var mail := run.make_item(1, "armor")
	var ring := run.make_item(1, "trinket")
	check(run.add_loot(sword) and run.add_loot(mail) and run.add_loot(ring), "空部位应自动穿戴")
	check(run.stat("attack") == 4 and run.stat("defense") == 3 and run.stat("regen") == 3, "属性应为全身装备之和")

	run.hp = 50
	var c := Combat.new()
	c.setup(run, ["deserter"])
	check(c.player.hp == 53, "回合开始应自动回血")
	var e: Dictionary = c.enemies[0]
	var before: int = e.hp
	c.hand = [{"id": "twin_cut"}]
	c.play_card(0, e)
	check(before - e.hp == (4 + 4) * 2, "攻击力应加到每一段攻击上")
	check(c.damage_to(10, e, c.player) == 7 and c.damage_to(2, e, c.player) == 1, "防御力应减伤且至少受 1 点")
	var defense: int = c.player.def
	c.player.def = 99
	check(c.damage_to(10, e, c.player) == 5 and c.damage_to(5, e, c.player) == 3, "防御力每段最多挡掉一半")
	c.player.def = defense
	c.player.hp = c.player.max_hp - 1
	c.enemies[0].moves = [[["block", 1]]]
	c.end_turn()
	check(c.player.hp == c.player.max_hp, "自动回复不应超过生命上限")

	var weak_sword := run.make_item(0, "weapon")
	check(not run.add_loot(weak_sword), "部位占用时应放进背包")
	var gold := run.gold
	check(run.sell(sword) == 0 and run.gold == gold, "穿着的装备不能直接卖")
	run.equip(weak_sword)
	check(run.stat("attack") == 1 and sword in run.bag, "换装后旧装备回到背包")
	check(run.sell(sword) == 240 and run.gold == gold + 240 and run.bag.is_empty(), "卖出应按品质给金币")

	run.save(TEST_SAVE)
	var loaded := RunState.new()
	check(loaded.load_save(TEST_SAVE) and loaded.equipment == run.equipment, "装备应随存档保存")
	var file := FileAccess.open(TEST_SAVE, FileAccess.READ)
	var old: Dictionary = file.get_var()
	file.close()
	old.erase("bag")
	old.erase("equipment")
	file = FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_var(old)
	file.close()
	check(RunState.new().load_save(TEST_SAVE), "没有装备字段的旧存档应能读取")

	var best := {}
	var full := RunState.new()
	full.start(6, "mage")
	for slot in Data.SLOTS:
		check(full.add_loot(full.make_item(1, slot)), "五个部位应能各穿一件")
	check(full.equipment.size() == 5 and full.stat("defense") == 4 and full.stat("regen") == 4, "帽子加回复、盾牌加防御")
	for tier in Data.LOOT:
		var sum := 0.0
		var weights: Array = Data.LOOT[tier].rarity
		var total := 0.0
		for i in weights.size():
			sum += i * weights[i]
			total += weights[i]
		best[tier] = sum / total * Data.LOOT[tier].chance
	check(best.weak < best.normal and best.normal < best.elite, "越强的怪物掉落期望应越好")
	var loot := run.roll_loot(["ironjaw"])
	check(loot.items.size() == 1 and loot.items[0].rarity >= 1 and loot.gold >= 55, "精英必掉绿色以上装备")

func _mage_fight(enemies: Array, hand: Array) -> Combat:
	var run := RunState.new()
	run.start(1, "mage")
	run.relics = []
	var c := Combat.new()
	c.setup(run, enemies)
	c.hand = hand.map(func(id): return {"id": id})
	c.events.clear()
	return c

func _test_mage() -> void:
	var c := _mage_fight(["deserter"], ["m_kindling", "m_dart"])
	var e: Dictionary = c.enemies[0]
	e.moves = [[["block", 30]]]
	e.hp = 40
	c.play_card(0, e)
	c.play_card(0, e)
	check(e.burn == 7 + 3, "灼烧应能叠加")
	e.block = 99
	var hp: int = e.hp
	c.end_turn()
	check(hp - e.hp == 10 and e.burn == 9, "灼烧应无视格挡结算，然后减 1 层")

	c = _mage_fight(["deserter"], [])
	e = c.enemies[0]
	e.moves = [[["atk", 8]]]
	e.control = "freeze"
	var move: int = e.move
	c.end_turn()
	check(c.player.hp == c.player.max_hp and e.move == move and e.control == "", "冰冻应跳过行动并顺延招式")
	c.hand = [{"id": "m_stillness"}]
	c.energy = 3
	c.play_card(0)
	check(e.control == "", "刚解冻的敌人不能立刻再冻住")
	c.end_turn()
	check(c.player.hp < c.player.max_hp, "解冻后应正常行动")

	c = _mage_fight(["footman", "footman"], ["m_stillness"])
	c.play_card(0)
	check(c.enemies.all(func(x): return x.control == "freeze"), "全体冰冻应命中所有敌人")

	c = _mage_fight(["footman", "footman"], ["m_flamewave"])
	c.play_card(0)
	check(c.enemies.all(func(x): return x.burn == 3 and x.hp < x.max_hp), "群体火焰应伤害并灼烧全部敌人")
	for x in c.enemies:
		x.hp = 1
	c.end_turn()
	check(c.result == "win", "灼烧击杀全部敌人应获胜")

	# 单体元素法术画光束，群体法术不画
	c = _mage_fight(["footman", "footman"], ["m_kindling", "m_flamewave"])
	c.play_card(0, c.enemies[1])
	check(c.events[0].kind == "cast" and c.events[0].element == "fire" and c.events[0].target.uid == c.enemies[1].uid, "单体法术应先记录施法目标")
	c.events.clear()
	c.play_card(0)
	check(not c.events.any(func(ev): return ev.kind == "cast"), "群体法术不应记录单体施法")

	var run := RunState.new()
	run.start(9, "mage")
	for i in 40:
		for card in run.card_choices(3):
			check(Data.CARDS[card.id].get("class", "warrior") == "mage", "法师奖励不应出现其他职业的牌")
	run.save(TEST_SAVE)
	var loaded := RunState.new()
	check(loaded.load_save(TEST_SAVE) and loaded.hero == "mage" and loaded.max_hp == Data.HEROES.mage.hp, "职业应随存档保存")
	c = Combat.new()
	c.setup(run, ["footman", "footman"])
	check(c.enemies.all(func(x): return x.burn == 1), "余烬手札应在开场点燃全部敌人")

func _test_acts() -> void:
	for chapter in Data.ACTS:
		for pool in [chapter.easy, chapter.hard]:
			for group in pool:
				check(group.all(func(id): return Data.ENEMIES[id].tier in ["weak", "normal"]), "普通遭遇只应含普通怪: %s" % str(group))
		for group in chapter.elite:
			check(Data.ENEMIES[group[0]].tier == "elite", "精英分级错误")
		check(Data.ENEMIES[chapter.boss[0]].tier == "boss", "首领分级错误")

	var run := RunState.new()
	run.start(4)
	run.next_act()
	run.save(TEST_SAVE)
	var loaded := RunState.new()
	check(loaded.load_save(TEST_SAVE) and loaded.act == 1, "章节应随存档保存")
	check(loaded.encounter_for("boss") == Data.ACTS[1].boss, "读档后应遇到本章首领")

	var expected: Array = []
	for chapter in Data.ACTS:
		var weights: Array = Data.LOOT.normal.rarity
		var sum := 0.0
		var total := 0.0
		for i in weights.size():
			sum += i * weights[i] * chapter.loot_mult[i]
			total += weights[i] * chapter.loot_mult[i]
		expected.append(sum / total)
	check(expected[0] < expected[1] and expected[1] < expected[2], "后面章节的掉落品质应更好")

func _ranger_fight(enemies: Array, hand: Array) -> Combat:
	var run := RunState.new()
	run.start(1, "ranger")
	run.relics = []
	var c := Combat.new()
	c.setup(run, enemies)
	c.hand = hand.map(func(id): return {"id": id})
	c.energy = 9
	c.events.clear()
	return c

func _test_ranger() -> void:
	var c := _ranger_fight(["deserter"], ["r_falcon", "r_double"])
	var e: Dictionary = c.enemies[0]
	e.moves = [[["block", 1]]]
	c.play_card(0, e)
	var hp: int = e.hp
	c.play_card(c.hand.find({"id": "r_double"}), e)
	check(hp - e.hp == (4 + 3) * 2, "猎印应加到每一段箭上")
	c.end_turn()
	check(e.mark == 2, "猎印应每回合减 1")

	c = _ranger_fight(["deserter"], ["r_focus", "r_dodge", "r_shot", "r_shot"])
	e = c.enemies[0]
	c.play_card(0)
	c.play_card(0)
	check(c.player.aim == 6, "非攻击牌不应消耗蓄势")
	hp = e.hp
	c.play_card(0, e)
	check(hp - e.hp == 12 and c.player.aim == 0, "蓄势应加到下一张攻击牌上然后清零")
	hp = e.hp
	c.play_card(0, e)
	check(hp - e.hp == 6, "蓄势只生效一次")

	c = _ranger_fight(["deserter"], ["r_pierce"])
	e = c.enemies[0]
	e.block = 30
	hp = e.hp
	c.events.clear()
	c.play_card(0, e)
	check(hp - e.hp == 8 and e.block == 30, "穿甲箭应无视格挡")
	check(c.events.size() == 1 and c.events[0].element == "pierce", "箭矢不应触发法师的光束")

	c = _ranger_fight(["ironjaw", "warden"], ["r_spray"])
	var total: int = c.enemies[0].hp + c.enemies[1].hp
	c.play_card(0)
	check(total - c.enemies[0].hp - c.enemies[1].hp == 12 and c.events.size() == 4, "散射应分 4 次随机命中")

	var run := RunState.new()
	run.start(2, "ranger")
	for i in 40:
		for card in run.card_choices(3):
			check(Data.CARDS[card.id].get("class", "warrior") == "ranger", "弓手奖励不应出现其他职业的牌")

func _test_dungeon() -> void:
	for s in 40:
		var run := RunState.new()
		run.start(s + 100)
		var floors: Array = []
		for f in run.map.size():
			for node in run.map[f].values():
				if node.type == "dungeon":
					floors.append(f)
					check(run.map[f].size() >= 2, "副本所在层应还有别的路")
		check(floors.size() >= 1 and floors.size() <= 2 and floors.all(func(f): return f in [3, 4, 5, 7, 8, 9]), "地图应放 1～2 个副本 seed=%d" % s)

	var lengths := {}
	var run := RunState.new()
	run.start(8)
	for i in 60:
		run.start_dungeon()
		lengths[run.dungeon.size()] = true
		check(run.dungeon.back() == Data.ACTS[0].dungeon.boss, "最后一场应是副本首领")
		check(run.dungeon.slice(0, -1).all(func(group): return group in Data.ACTS[0].hard), "前面应是普通遭遇")
	check(lengths.keys().all(func(n): return n >= 3 and n <= 5) and lengths.size() == 3, "副本应为 3～5 场")

	for chapter in Data.ACTS.size():
		run.act = chapter
		check(Data.ENEMIES[Data.ACTS[chapter].dungeon.boss[0]].tier == "dungeon", "副本首领分级错误")
		for i in 60:
			var loot := run.roll_loot(Data.ACTS[chapter].dungeon.boss)
			check(loot.items.size() == 1 and loot.items[0].rarity >= 1, "副本首领必掉绿色以上装备")

	# 旧存档的地图没有副本，读档时补在还没走到的楼层
	run.start(9)
	for layer in run.map:
		for node in layer.values():
			if node.type == "dungeon":
				node.type = "fight"
	run.floor_index = 5
	run.row = run.map[5].keys()[0]
	run.save(TEST_SAVE)
	var loaded := RunState.new()
	check(loaded.load_save(TEST_SAVE) and loaded._has_dungeon(), "旧存档应补上副本")
	for f in 6:
		check(loaded.map[f] == run.map[f], "走过的楼层不应改变")

## 红色装备：固定 +1 行动点；掉率按怪物等级独立判定。
func _test_red_gear() -> void:
	var run := RunState.new()
	run.start(11)
	run.relics = []
	var sword := run.make_item(Data.RED, "weapon")
	check(sword.energy == 1 and sword.attack == 5, "红色武器应 +1 行动点、攻击 +5")
	run.add_loot(sword)
	var c := Combat.new()
	c.setup(run, ["deserter"])
	check(c.energy == 4 and c.max_energy == 4, "一件红装应有 4 点行动点")
	run.add_loot(run.make_item(Data.RED, "helmet"))
	c = Combat.new()
	c.setup(run, ["deserter"])
	c.end_turn()
	check(c.energy == 5, "两件红装应叠加，新回合同样生效")

	var old := run.make_item(1, "armor")
	old.erase("energy")  # 旧存档里的装备没有这个字段
	run.add_loot(old)
	check(run.stat("energy") == 2 and Data.item_stats_text(old) != "", "旧装备应能正常结算")

	var rates := {"ash_bat": 0.01, "bandit": 0.01, "ironjaw": 0.02, "kazan": 0.03, "crypt_spider": 0.0}
	for act in [0, 2]:
		run.act = act
		for id in rates:
			var reds := 0
			for i in 20000:
				run.bag.clear()
				for item in run.roll_loot([id]).items:
					if item.rarity == Data.RED:
						reds += 1
			check(absf(reds / 20000.0 - rates[id]) <= rates[id] * 0.2, "红装掉率 %s 第%d章: %d/20000" % [id, act + 1, reds])

## 调平衡时可以覆盖它来试不同的敌人强度。
func _new_combat(run: RunState, enemy_ids: Array) -> Combat:
	var c := Combat.new()
	c.setup(run, enemy_ids)
	return c

## 第一章首领血量按本章倍率、招式保持原值，后两章和副本按倍率加强。
func _test_difficulty() -> void:
	var run := RunState.new()
	run.start(12)
	var base: Dictionary = Data.ENEMIES.kazan
	var c := _new_combat(run, ["kazan"])
	check(c.enemies[0].max_hp == roundi(base.hp[0] * Data.ACTS[0].hp_mult) and c.enemies[0].moves == base.moves, "第一章首领血量应按倍率、招式不变")
	run.act = 2
	c = _new_combat(run, ["eclipse_king"])
	var king: Dictionary = c.enemies[0]
	check(king.max_hp == roundi(380 * Data.ACTS[2].hp_mult) and king.hp == king.max_hp, "第三章血量应按倍率提高")
	check(king.moves[3][0][1] == roundi(32 * 1.25) and Data.ENEMIES.eclipse_king.moves[3][0][1] == 32, "攻击按倍率提高且不改原始数据")
	run.act = 0
	run.dungeon = [["crypt_spider"]]
	c = _new_combat(run, ["crypt_spider"])
	check(c.enemies[0].max_hp > Data.ENEMIES.crypt_spider.hp[0] and c.enemies[0].moves[1][0][1] == roundi(13 * 1.1), "副本怪物应加强")

## 三个角色的控制与削弱手段应对等。
func _test_control_balance() -> void:
	var control := {"warrior": "stun", "mage": "freeze", "ranger": "bind"}
	for hero in control:
		var found := {}
		for card in Data.CARDS.values():
			if card.get("class", "warrior") != hero:
				continue
			for fx in card.fx:
				found[fx[0]] = true
		for kind in [control[hero], control[hero] + "_all", "weak", "weak_all", "vuln"]:
			check(found.has(kind), "%s 缺少效果 %s" % [hero, kind])

	for kind in ["stun", "bind"]:
		var run := RunState.new()
		run.start(14, "warrior" if kind == "stun" else "ranger")
		run.relics = []
		var c := _new_combat(run, ["deserter"])
		var e: Dictionary = c.enemies[0]
		c._try_control(e, kind, 100)
		check(e.control == kind, "应能施加" + kind)
		var hp: int = c.player.hp
		var move: int = e.move
		c.end_turn()
		check(c.player.hp == hp and e.move == move and e.control == "", kind + " 应跳过一回合")
		c._try_control(e, kind, 100)
		check(e.control == "", kind + " 恢复后应短暂免疫")

	var run := RunState.new()
	run.start(15)
	var landed := 0
	for i in 400:
		var c := _new_combat(run, ["kazan"])
		c._try_control(c.enemies[0], "stun", 100)
		landed += 1 if c.enemies[0].control != "" else 0
	check(landed > 150 and landed < 250, "首领应只吃一半控制几率: %d/400" % landed)

## 在当前界面里按下指定文字的按钮。
func _press(screen: Node, text: String) -> void:
	for child in screen.get_children():
		if child is Button and child.text == text:
			child.pressed.emit()
			return
	check(false, "找不到按钮: " + text)

## 简单的自动出牌机器人：跑完整局，检查规则不会卡死，并给出难度参考。
func _test_full_runs(count: int, wear := true, hero := "warrior") -> void:
	var cleared := [0, 0, 0]
	var entered := 0
	var finished := 0
	for s in count:
		var run := RunState.new()
		run.start(s + 1, hero)
		while true:
			var rows := run.reachable_rows()
			var type := run.move_to(rows[run.rng.randi_range(0, rows.size() - 1)])
			if type in ["fight", "elite", "boss"]:
				var c := _new_combat(run, run.encounter_for(type))
				_bot(c)
				check(c.result != "", "战斗未结束 seed=%d" % s)
				if c.result != "win":
					break
				if type == "boss":
					cleared[run.act] += 1
					if run.is_last_act():
						break
				if type != "fight":
					var relic := run.random_relic()
					if relic != "":
						run.add_relic(relic)
				for item in run.roll_loot(c.enemies.map(func(e): return e.id)).items:
					if item in run.bag and item.rarity > run.equipment[item.slot].rarity:
						run.equip(item)
				if not wear:
					run.equipment.clear()
				run.deck.append(run.card_choices(3, 1.0 if type == "boss" else 0.0)[0])
				if type == "boss":
					run.next_act()
			elif type == "rest":
				if run.hp < run.max_hp * 0.6:
					run.heal(int(run.max_hp * 0.3))
				else:
					run.upgrade_random()
			elif type == "treasure":
				var relic := run.random_relic()
				if relic != "":
					run.add_relic(relic)
			elif type == "dungeon" and run.hp >= run.max_hp * 0.7:
				entered += 1
				run.start_dungeon()
				var died := false
				while not run.dungeon.is_empty() and not died:
					var c := _new_combat(run, run.dungeon[0])
					_bot(c)
					if c.result != "win":
						died = true
						break
					for item in run.roll_loot(c.enemies.map(func(e): return e.id)).items:
						if item in run.bag and item.rarity > run.equipment[item.slot].rarity:
							run.equip(item)
					if not wear:
						run.equipment.clear()
					run.deck.append(run.card_choices(3)[0])
					run.advance_dungeon()
				if died:
					break
				finished += 1
	print("机器人 %s%s %d 局：通过第一章 %d，第二章 %d，第三章 %d（进副本 %d 次，打通 %d 次）" % [
		Data.HEROES[hero].name, "" if wear else "（不穿装备）", count, cleared[0], cleared[1], cleared[2], entered, finished])

func _bot(c: Combat) -> void:
	while c.result == "" and c.turn < 100:
		var incoming := 0
		for e in c.alive_enemies():
			for act in c.current_move(e):
				if act[0] == "atk":
					incoming += c.damage_to(act[1], e, c.player) * (act[2] if act.size() > 2 else 1)
		var best := -1
		var best_score := 0.0
		for i in c.hand.size():
			if not c.can_play(i):
				continue
			var score := 0.1
			for fx in Data.card(c.hand[i]).fx:
				match fx[0]:
					"block": score += minf(fx[1], maxi(0, incoming - c.player.block)) * 1.2
					"dmg": score += fx[1] * (fx[2] if fx.size() > 2 else 1)
					"dmg_all": score += fx[1] * c.alive_enemies().size()
					"dmg_block": score += c.player.block
					"dmg_exec": score += fx[1]
					"rage_dmg": score += fx[1] * c.rage
					"str", "power": score += 14
					"pierce": score += fx[1] * 1.1
					"dmg_random": score += fx[1] * fx[2]
					"dmg_mark": score += fx[1] + c.alive_enemies()[0].mark * fx[2]
					"mark": score += fx[1] * 2.0
					"mark_all": score += fx[1] * 2.0 * c.alive_enemies().size()
					"aim": score += fx[1] * 1.5
					"burn": score += fx[1] * 1.8
					"burn_all": score += fx[1] * 1.8 * c.alive_enemies().size()
					"freeze", "stun", "bind": score += fx[1] / 100.0 * incoming
					"freeze_all", "stun_all", "bind_all": score += fx[1] / 100.0 * incoming * 1.2
					"burn_double": score += c.alive_enemies()[0].burn * 1.8
					"dmg_burn": score += fx[1] * c.alive_enemies()[0].burn
					"dmg_shatter": score += fx[1]
					"draw", "energy": score += 4
					"lose_hp": score -= fx[1] if c.player.hp > 20 else 100
					_: score += 3
			score /= maxf(Data.card(c.hand[i]).cost, 0.6)
			if score > best_score:
				best = i
				best_score = score
		if best < 0:
			c.end_turn()
		else:
			var targets := c.alive_enemies()
			targets.sort_custom(func(a, b): return a.hp < b.hp)
			c.play_card(best, targets[0])
		c.events.clear()

## 实际实例化每个界面并走一遍主要交互。
func _test_ui() -> void:
	var main = load("res://main.tscn").instantiate()
	main.save_path = TEST_SAVE
	RunState.delete_save(TEST_SAVE)
	root.add_child(main)
	await process_frame

	main.new_run(3)
	await process_frame
	main.enter_node(main.run.reachable_rows()[0])
	await process_frame
	var s = main.screen
	check(main.audio.current_music == "combat", "战斗应播放战斗音乐")
	var turn: int = s.combat.turn
	s.end_turn()
	check(s.enemy_animating, "结束回合后应播放敌方动画")
	s.end_turn()
	check(not s.enemy_animating and s.combat.turn == turn + 1, "动画中再次操作只跳过动画，不多结束一回合")
	s.end_turn()
	await create_timer(2.5).timeout
	check(not s.enemy_animating, "敌方动画应能自行播完")
	for view in s._views.values():
		check(view.shown_hp == view.unit.hp and view.shown_block == view.unit.block, "动画结束后血条应与实际一致")
	var guard := 0
	while s.combat.result == "" and guard < 300:
		guard += 1
		var played := false
		for i in s.combat.hand.size():
			if s.combat.can_play(i):
				s.click_card(i)
				if s.selected >= 0:
					s.click_enemy(s.combat.alive_enemies()[0])
				played = true
				break
		if not played:
			s.end_turn()
	check(s.combat.result == "win", "界面操作应能打完第一场战斗")
	await create_timer(3.0).timeout
	check(main.screen != s, "胜利后应进入奖励界面")
	main.start_combat(["ash_bat"], "fight")
	main.run.xp = Data.xp_to_next(main.run.level) - 1
	main._on_combat_finished("win", "fight")
	var banner := func(n): return n is Node2D and n.get("kind") == "levelup"
	check(main.screen.get_children().any(banner), "升级时奖励界面应播放动画")
	main._refresh.call()
	check(not main.screen.get_children().any(banner), "重绘奖励界面不应重播升级动画")
	for track in ["title", "map", "combat", "boss"]:
		main.audio.play_music(track)
	for sound in ["levelup", "fire", "ice", "bow", "arrow_hit", "pierce_hit", "heavy_arrow", "volley", "mark", "click", "card", "swing", "hit", "heavy", "hurt", "block", "shield", "heal", "buff", "debuff", "die", "coin", "turn", "win", "lose"]:
		main.audio.play(sound)
	main.show_sound_settings()
	main.close_modal()
	for rarity in Data.RARITIES.size():
		main.run.add_loot(main.run.make_item(rarity, "weapon"))
	main.show_map()
	main.show_equipment()
	var bag_size: int = main.run.bag.size()
	var item: Dictionary = main.run.bag.back()  # 最高品质
	main._modal._on_sell(item)
	check(main.run.bag.size() == bag_size, "卖高品质装备应先二次确认")
	main._modal._on_sell(item)
	check(main.run.bag.size() == bag_size - 1, "确认后应卖出")
	var reloaded := RunState.new()
	check(reloaded.load_save(TEST_SAVE) and reloaded.bag.size() == bag_size - 1, "地图界面卖装备应立即存档")
	main.close_modal()
	main.show_reward("测试", main.run.card_choices(3), [main.run.bag[0]])
	main.show_equipment()
	main._modal.run.equip(main.run.bag[0])
	main.close_modal()
	main.show_hero_select()
	await process_frame
	main.new_run(3, "mage")
	await process_frame
	main.enter_node(main.run.reachable_rows()[0])
	await process_frame
	s = main.screen
	for i in 300:
		if s.combat.result != "":
			break
		var index := range(s.combat.hand.size()).filter(func(k): return s.combat.can_play(k))
		if index.is_empty():
			s.end_turn()
		else:
			s.click_card(index[0])
			if s.selected >= 0:
				s.click_enemy(s.combat.alive_enemies()[0])
		await process_frame
	check(s.combat.result == "win", "法师应能通过界面打完第一场战斗")
	await create_timer(3.0).timeout

	main.new_run(3, "ranger")
	await process_frame
	main.enter_node(main.run.reachable_rows()[0])
	await process_frame
	s = main.screen
	var hand := ["r_volley", "r_spray", "r_heavy", "r_pierce", "r_falcon"]
	s.combat.hand = hand.map(func(id): return {"id": id})
	s.refresh()
	for i in hand.size():
		if s.combat.result != "":
			break
		s.combat.energy = 3
		s.click_card(0)
		if s.selected >= 0:
			s.click_enemy(s.combat.alive_enemies()[0])
		await create_timer(0.5).timeout  # 让箭飞完
	await create_timer(1.0).timeout

	# 走一遍副本：绕过、进入、连打到首领
	main.new_run(3)
	main.show_dungeon()
	_press(main.screen, "绕过")
	check(main.screen is MapScreen, "绕过后应回到地图")
	main.show_dungeon()
	_press(main.screen, "进入副本")
	var total: int = main.run.dungeon_total
	for i in total:
		check(main.screen is CombatScreen and main.run.dungeon.size() == total - i, "副本应逐场进行")
		var kind := "dungeon_boss" if i == total - 1 else "dungeon"
		main._on_combat_finished("win", kind)
		await process_frame
		_press(main.screen, "都不要")
		await process_frame
	check(main.run.dungeon.is_empty() and main.screen is MapScreen, "打完首领应回到地图")

	main.show_cards("牌组", main.run.deck)
	main.close_modal()
	main.show_rest()
	main.show_shop()
	main.run.gold = 999
	main.show_shop()
	main.show_treasure()
	for event in Data.EVENTS:
		for choice in event.choices:
			main.show_event(event)
			main.resolve_choice(choice)
			main.close_modal()
	main.start_combat(Data.ACTS[0].boss, "boss")
	await process_frame
	# 打赢前两章首领应进入下一章，打赢最终首领才结束
	for chapter in Data.ACTS.size():
		main.new_run(3) if chapter == 0 else main.show_map()
		main.run.hp = 10
		main.start_combat(Data.ACTS[chapter].boss, "boss")
		await process_frame
		main._on_combat_finished("win", "boss")
		await process_frame
		if chapter < Data.ACTS.size() - 1:
			check(main.run.act == chapter + 1 and main.run.hp == main.run.max_hp and main.run.floor_index == -1, "章节首领之后应进入下一章并回满生命")
			check(main.run.reachable_rows().size() > 0, "新章节应有新地图")
		else:
			check(not FileAccess.file_exists(TEST_SAVE), "通关后应删除存档")
	main.new_run(3)
	await process_frame
	main.show_end(false)
	await process_frame
	check(not FileAccess.file_exists(TEST_SAVE), "结局后应删除存档")
	# 遗物再多也只占顶栏一个按钮，详情在单独的列表里
	main.new_run(3)
	for id in Data.RELICS:
		if not main.run.has_relic(id):
			main.run.add_relic(id)
	main.show_map()
	_press(main._top, "遗物 %d" % Data.RELICS.size())
	var listed: int = main._modal.find_children("*", "Panel", true, false).size()
	check(listed == Data.RELICS.size(), "遗物列表应列出全部遗物: %d" % listed)
	main.close_modal()
	check(main._top.get_child_count() <= 8, "顶栏不应再逐个摆放遗物")
	main.show_title()
	await process_frame
	main.queue_free()
	await create_timer(0.3).timeout  # 等音频停止后再退出
