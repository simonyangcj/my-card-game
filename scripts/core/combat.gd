extends RefCounted
## 纯战斗规则，不依赖任何界面节点。

const Data = preload("res://scripts/core/data.gd")

const MAX_HAND := 10
const MAX_RAGE := 10

var run
var player: Dictionary
var enemies: Array = []
var draw_pile: Array = []
var discard_pile: Array = []
var exhaust_pile: Array = []
var hand: Array = []
var energy := 0
var max_energy := 3
var rage := 0
var turn := 0
var result := ""  # "" / "win" / "lose"
## 供界面播放动画和音效。同一 group 的事件同时发生；source 是出手单位的 uid（-1 表示无）。
var events: Array = []
var _group := 0
var _element := ""  # 正在结算的法术属性，供界面选特效

func setup(p_run, enemy_ids: Array) -> void:
	run = p_run
	max_energy = 3 + run.stat("energy")
	var hero: Dictionary = Data.HEROES[run.hero]
	player = {"uid": 0, "name": hero.name, "hp": run.hp, "max_hp": run.max_hp, "block": 0, "str": 0, "weak": 0, "vuln": 0, "powers": {},
		"atk": run.total_stat("attack"), "def": run.total_stat("defense"), "regen": run.total_stat("regen"), "aim": 0}
	var mult := _enemy_mult()
	for id in enemy_ids:
		var def: Dictionary = Data.ENEMIES[id]
		var hp: int = roundi(run.rng.randi_range(def.hp[0], def.hp[1]) * mult.x)
		var start := 0
		if not def.get("tier") in ["elite", "boss", "dungeon"]:
			start = run.rng.randi_range(0, def.moves.size() - 1)
		enemies.append({"uid": enemies.size() + 1, "id": id, "name": def.name, "art": def.art, "color": def.color, "hp": hp, "max_hp": hp,
			"block": 0, "str": 0, "weak": 0, "vuln": 0, "burn": 0, "mark": 0, "control": "", "immune": false, "moves": _scaled_moves(def.moves, mult.y), "move": start})
	for inst in run.deck:
		draw_pile.append(inst.duplicate())
	_shuffle(draw_pile)

	if run.has_relic("veteran_badge"):
		_gain_rage(2)
	if run.has_relic("bronze_charm"):
		player.block += 8
	if run.has_relic("whetstone"):
		player.str += 1
	if run.has_relic("wyrm_scale"):
		player.powers["thorns"] = 2
	if run.has_relic("ember_tome"):
		_group += 1
		for e in enemies:
			_add_burn(e, 1)
	if run.has_relic("hawk_ring"):
		_group += 1
		for e in enemies:
			_add_mark(e, 2)
	_start_turn()

## x 是敌人血量倍率，y 是攻击倍率。
func _enemy_mult() -> Vector2:
	var chapter: Dictionary = Data.ACTS[run.act]
	var mult := Vector2(chapter.hp_mult, chapter.atk_mult) * Data.level_mult(run.level)
	if not run.dungeon.is_empty():
		mult *= Vector2(Data.DUNGEON_MULT.hp, Data.DUNGEON_MULT.atk)
	return mult

func _scaled_moves(moves: Array, atk_mult: float) -> Array:
	var out := moves.duplicate(true)
	for move in out:
		for act in move:
			if act[0] == "atk":
				act[1] = roundi(act[1] * atk_mult)
	return out

func alive_enemies() -> Array:
	return enemies.filter(func(e): return e.hp > 0)

func can_play(index: int) -> bool:
	if result != "" or index < 0 or index >= hand.size():
		return false
	var def := Data.card(hand[index])
	return def.type != "status" and def.cost <= energy and def.get("rage_cost", 0) <= rage

static func needs_target(def: Dictionary) -> bool:
	for fx in def.fx:
		if fx[0] in ["dmg", "dmg_block", "dmg_exec", "rage_dmg", "vuln", "weak", "burn", "freeze", "stun", "bind", "burn_double", "dmg_burn", "dmg_shatter", "pierce", "dmg_mark", "mark"]:
			return true
	return false

func play_card(index: int, target: Dictionary = {}) -> bool:
	if not can_play(index):
		return false
	var def := Data.card(hand[index])
	if needs_target(def) and (target.is_empty() or target.hp <= 0):
		return false
	var inst: Dictionary = hand.pop_at(index)
	energy -= def.cost
	rage -= def.get("rage_cost", 0)
	if def.type == "attack" and player.powers.has("momentum"):
		_group += 1
		_gain_block(player, player.powers.momentum)
	_element = def.get("element", "")
	# 单体元素法术先记一次施法，界面据此画光束
	if _element in ["fire", "frost"] and needs_target(def):
		_group += 1
		_emit(target, "cast", "", "ffffff", player.uid)
	# 蓄势只作用于下一张攻击牌；这张牌自己给的蓄势留到以后
	var aimed: int = player.aim
	for fx in def.fx:
		_apply(fx, target)
		if result != "":
			break
	if def.type == "attack":
		player.aim -= aimed
	_element = ""
	if def.get("exhaust", false):
		exhaust_pile.append(inst)
	elif def.type != "power":
		discard_pile.append(inst)
	_check_end()
	return true

## 按力量、装备攻击力、蓄势与虚弱修正后的基础攻击值（不含目标猎印、易伤和防御）。
func attack_value(base: int, attacker: Dictionary) -> int:
	var v: float = base + attacker.str + attacker.get("atk", 0) + attacker.get("aim", 0)
	if attacker.weak > 0:
		v *= 0.75
	return maxi(0, int(v))

func damage_to(base: int, attacker: Dictionary, defender: Dictionary) -> int:
	var v := attack_value(base, attacker) + int(defender.get("mark", 0))
	if defender.vuln > 0:
		v = int(v * 1.5)
	# 防御力逐段减伤，但每段最多挡掉一半，避免装备叠高后打不动
	if v > 0 and defender.get("def", 0) > 0:
		v = maxi((v + 1) / 2, v - defender.def)
	return v

func current_move(enemy: Dictionary) -> Array:
	return enemy.moves[enemy.move % enemy.moves.size()]

func end_turn() -> void:
	if result != "":
		return
	if player.powers.has("bulwark"):
		_group += 1
		_gain_block(player, player.powers.bulwark)
	for inst in hand:
		var def := Data.card(inst)
		if def.has("end_turn_damage"):
			_group += 1
			_hurt(player, def.end_turn_damage)
	discard_pile.append_array(hand)
	hand.clear()
	_check_end()
	if result != "":
		return

	# 灼烧在敌人行动前结算：无视格挡，结算后层数减 1
	_group += 1
	for e in alive_enemies():
		if e.burn > 0:
			var before := [e.hp, e.block]
			var amount: int = e.burn
			e.hp = maxi(0, e.hp - amount)
			e.burn -= 1
			_emit(e, "burn", "-%d" % amount, "ff9a3c", -1, amount, before)
	_check_end()
	if result != "":
		return

	# 敌人本回合新施加的减益不立即衰减
	var had_weak: bool = player.weak > 0
	var had_vuln: bool = player.vuln > 0
	for e in alive_enemies():
		e.block = 0
	for e in alive_enemies():
		if e.control != "":
			# 本回合不行动，原定招式顺延；恢复后的下一回合内不会再被控制
			_group += 1
			_emit(e, "controlled", "%s中" % Data.CONTROLS[e.control].name, Data.CONTROLS[e.control].color)
			e.control = ""
			e.immune = true
		else:
			e.immune = false
			for act in current_move(e):
				_enemy_act(e, act)
				if result != "" or e.hp <= 0:
					break
			if result != "":
				return
			e.move += 1
		e.weak = maxi(0, e.weak - 1)
		e.vuln = maxi(0, e.vuln - 1)
		e.mark = maxi(0, e.mark - 1)
	if had_weak:
		player.weak -= 1
	if had_vuln:
		player.vuln -= 1
	_check_end()
	if result == "":
		_start_turn()

func _start_turn() -> void:
	turn += 1
	if turn > 1:
		player.block = 0
	energy = max_energy
	if run.has_relic("war_drum") and turn % 3 == 0:
		energy += 1
	var missing: int = player.max_hp - player.hp
	if player.regen > 0 and missing > 0:
		_group += 1
		_heal(mini(player.regen, missing))
	if player.powers.has("ritual"):
		player.str += player.powers.ritual
	if player.powers.has("fury"):
		_gain_rage(player.powers.fury)
	if player.powers.has("wildfire"):
		_group += 1
		for e in alive_enemies():
			_add_burn(e, player.powers.wildfire)
	if player.powers.has("steady"):
		_group += 1
		_add_aim(player.powers.steady)
	var n := 5
	if turn == 1 and run.has_relic("scout_pack"):
		n += 2
	_draw(n)

func _apply(fx: Array, target: Dictionary) -> void:
	_group += 1
	match fx[0]:
		"dmg":
			for i in (fx[2] if fx.size() > 2 else 1):
				if target.hp > 0:
					_group += 1
					_hit(target, damage_to(fx[1], player, target), player.uid)
		"dmg_all":
			for e in alive_enemies():
				_hit(e, damage_to(fx[1], player, e), player.uid)
		"dmg_block":
			_hit(target, damage_to(player.block, player, target), player.uid)
		"dmg_exec":
			var base: int = fx[1] * (2 if target.hp * 2 < target.max_hp else 1)
			_hit(target, damage_to(base, player, target), player.uid)
		"rage_dmg":
			var spent := rage
			rage = 0
			if spent > 0:
				_hit(target, damage_to(fx[1] * spent, player, target), player.uid)
		"pierce":
			_hit(target, damage_to(fx[1], player, target), player.uid, true)
		"dmg_mark":
			# damage_to 已经算了一份猎印，这里补上剩下的倍数
			_hit(target, damage_to(fx[1] + target.mark * (fx[2] - 1), player, target), player.uid)
		"dmg_random":
			for i in fx[2]:
				var alive := alive_enemies()
				if alive.is_empty():
					break
				var e: Dictionary = alive[run.rng.randi_range(0, alive.size() - 1)]
				_group += 1
				_hit(e, damage_to(fx[1], player, e), player.uid)
		"mark":
			if target.hp > 0:
				_add_mark(target, fx[1])
		"mark_all":
			for e in alive_enemies():
				_add_mark(e, fx[1])
		"aim": _add_aim(fx[1])
		"block": _gain_block(player, fx[1])
		"burn":
			if target.hp > 0:
				_add_burn(target, fx[1])
		"burn_all":
			for e in alive_enemies():
				_add_burn(e, fx[1])
		"burn_double":
			if target.hp > 0 and target.burn > 0:
				target.burn *= 2
				_emit(target, "ignite", "灼烧翻倍", "ff9a3c")
		"freeze", "stun", "bind":
			_try_control(target, fx[0], fx[1])
		"freeze_all", "stun_all", "bind_all":
			for e in alive_enemies():
				_try_control(e, fx[0].trim_suffix("_all"), fx[1])
		"dmg_burn":
			if target.burn > 0:
				_hit(target, damage_to(target.burn * fx[1], player, target), player.uid)
		"dmg_shatter":
			var base: int = fx[1] * (2 if target.control == "freeze" else 1)
			_hit(target, damage_to(base, player, target), player.uid)
		"draw": _draw(fx[1])
		"energy": energy += fx[1]
		"rage": _gain_rage(fx[1])
		"str":
			player.str += fx[1]
			_emit(player, "buff", "力量 +%d" % fx[1], "ffb347")
		"vuln":
			if target.hp > 0:
				target.vuln += fx[1]
				_emit(target, "debuff", "易伤", "d79bff")
		"weak":
			if target.hp > 0:
				target.weak += fx[1]
				_emit(target, "debuff", "虚弱", "d79bff")
		"weak_all":
			for e in alive_enemies():
				e.weak += fx[1]
				_emit(e, "debuff", "虚弱", "d79bff")
		"heal":
			_heal(fx[1])
		"lose_hp": _hurt(player, fx[1])
		"power":
			player.powers[fx[1]] = player.powers.get(fx[1], 0) + fx[2]
			_emit(player, "buff", "光环", "ffb347")
	_check_end()

func _enemy_act(e: Dictionary, act: Array) -> void:
	_group += 1
	match act[0]:
		"atk":
			for i in (act[2] if act.size() > 2 else 1):
				_group += 1
				_hit(player, damage_to(act[1], e, player), e.uid)
				_gain_rage(1)
				if player.powers.has("thorns"):
					_group += 1
					_hit(e, player.powers.thorns)
				_check_end()
				if result != "" or e.hp <= 0:
					return
		"block": _gain_block(e, act[1])
		"str":
			e.str += act[1]
			_emit(e, "buff", "力量 +%d" % act[1], "ffb347")
		"vuln":
			player.vuln += act[1]
			_emit(player, "debuff", "易伤", "d79bff", e.uid)
		"weak":
			player.weak += act[1]
			_emit(player, "debuff", "虚弱", "d79bff", e.uid)
		"card":
			for i in act[2]:
				discard_pile.append({"id": act[1]})
			_emit(player, "debuff", "+%s" % Data.CARDS[act[1]].name, "d79bff", e.uid)

func _hit(who: Dictionary, amount: int, source := -1, pierce := false) -> void:
	var before := [who.hp, who.block]
	var blocked := 0 if pierce else mini(who.block, amount)
	who.block -= blocked
	var lost := amount - blocked
	if lost > 0:
		who.hp = maxi(0, who.hp - lost)
		_emit(who, "hit", "-%d" % lost, "ff6b5e", source, lost, before)
	else:
		_emit(who, "blocked", "格挡", "9ecbff", source, 0, before)

## 无视格挡的生命损失。
func _hurt(who: Dictionary, amount: int) -> void:
	var before := [who.hp, who.block]
	who.hp = maxi(0, who.hp - amount)
	_emit(who, "hit", "-%d" % amount, "ff6b5e", -1, amount, before)

func _heal(amount: int) -> void:
	var before := [player.hp, player.block]
	player.hp = mini(player.max_hp, player.hp + amount)
	_emit(player, "heal", "+%d" % amount, "6fdc6f", -1, amount, before)

func _gain_block(who: Dictionary, amount: int) -> void:
	var before := [who.hp, who.block]
	who.block += amount
	_emit(who, "block", "+%d 格挡" % amount, "9ecbff", -1, amount, before)

func _add_mark(e: Dictionary, amount: int) -> void:
	amount += player.powers.get("tracker", 0)
	e.mark += amount
	_emit(e, "mark", "猎印 +%d" % amount, "ff8f7a", -1, amount)

func _add_aim(amount: int) -> void:
	player.aim += amount
	_emit(player, "buff", "蓄势 +%d" % amount, "ffe27a")

func _add_burn(e: Dictionary, amount: int) -> void:
	amount += player.powers.get("kindle", 0)
	e.burn += amount
	_emit(e, "ignite", "灼烧 +%d" % amount, "ff9a3c", -1, amount)

## chance 是百分数。首领只吃一半几率；已被控制、或刚恢复的敌人不会再中招。
func _try_control(e: Dictionary, kind: String, chance: int) -> void:
	if e.hp <= 0 or e.control != "" or e.immune:
		return
	if kind == "freeze":
		chance += player.powers.get("chill", 0)
	if Data.ENEMIES[e.id].tier in ["boss", "dungeon"]:
		chance = mini(chance, 100) / 2
	if run.rng.randi_range(1, 100) <= chance:
		e.control = kind
		_emit(e, "controlled", "%s！" % Data.CONTROLS[kind].name, Data.CONTROLS[kind].color)

func _gain_rage(n: int) -> void:
	rage = mini(MAX_RAGE, rage + n)

func _emit(who: Dictionary, kind: String, text: String, color: String, source := -1, amount := 0, before: Array = []) -> void:
	if before.is_empty():
		before = [who.hp, who.block]
	events.append({"target": who, "kind": kind, "text": text, "color": color, "source": source, "amount": amount, "element": _element,
		"group": _group, "hp_before": before[0], "block_before": before[1], "hp": who.hp, "block": who.block})

func _draw(n: int) -> void:
	for i in n:
		if hand.size() >= MAX_HAND:
			return
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				return
			draw_pile = discard_pile
			discard_pile = []
			_shuffle(draw_pile)
		hand.append(draw_pile.pop_back())

func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j: int = run.rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t

func _check_end() -> void:
	if result != "":
		return
	if player.hp <= 0:
		result = "lose"
	elif alive_enemies().is_empty():
		result = "win"
		if run.has_relic("leech_blade"):
			_group += 1
			_heal(5)
	if result != "":
		run.hp = player.hp
