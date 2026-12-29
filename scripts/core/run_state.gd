extends RefCounted
## 一局游戏的持久状态：生命、金币、牌组、遗物、地图和存档。

const Data = preload("res://scripts/core/data.gd")

const SAVE_PATH := "user://save.dat"
const FLOORS := 12  # 不含首领层
const ROWS := 5

var rng := RandomNumberGenerator.new()
var hp := 75
var max_hp := 75
var gold := 80
var deck: Array = []
var relics: Array = []
var map: Array = []  # map[floor] = {row: {type, next:[row]}}
var floor_index := -1
var row := -1
var remove_cost := 60
var seen_events: Array = []
var hero := "warrior"
var act := 0  # 当前章节，从 0 开始
# 副本里还没打的遭遇。只存在内存里：中途退出会回到进入副本之前。
var dungeon: Array = []
var dungeon_total := 0
var bag: Array = []  # 未穿戴的装备
var equipment: Dictionary = {}  # 部位 -> 装备
var level := 1
var xp := 0  # 当前等级内已积累的经验

func start(seed_value := -1, hero_id := "warrior") -> void:
	if seed_value < 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	hero = hero_id
	var def: Dictionary = Data.HEROES[hero]
	hp = def.hp
	max_hp = def.hp
	for id in def.deck:
		deck.append({"id": id, "up": false})
	relics = [def.relic]
	_generate_map()

func has_relic(id: String) -> bool:
	return id in relics

func add_relic(id: String) -> void:
	relics.append(id)
	if id == "giant_belt":
		max_hp += 12
		hp += 12

func random_relic(exclude: Array = []) -> String:
	var pool: Array = Data.RELICS.keys().filter(
		func(id): return Data.RELICS[id].get("pool", true) and not id in relics and not id in exclude)
	if pool.is_empty():
		return ""
	return pool[rng.randi_range(0, pool.size() - 1)]

## 装备提供的某项属性总和。
func stat(key: String) -> int:
	var total := 0
	for item in equipment.values():
		total += item.get(key, 0)
	return total

## 等级提供的某项属性。
func level_stat(key: String) -> int:
	return Data.level_bonus(key, level)

## 等级加装备的属性总值。
func total_stat(key: String) -> int:
	return level_stat(key) + stat(key)

## 获得经验，返回升了几级。满级后经验不再累积。
func gain_xp(amount: int) -> int:
	if level >= Data.MAX_LEVEL:
		return 0
	var before := level
	xp += amount
	while level < Data.MAX_LEVEL and xp >= Data.xp_to_next(level):
		xp -= Data.xp_to_next(level)
		level += 1
		max_hp += 1
		hp += 1
	if level == Data.MAX_LEVEL:
		xp = 0
	return level - before

func make_item(rarity: int, slot := "") -> Dictionary:
	if slot == "":
		slot = Data.SLOTS.keys()[rng.randi_range(0, Data.SLOTS.size() - 1)]
	var quality: Dictionary = Data.RARITIES[rarity]
	var names: Array = Data.HERO_ITEM_NAMES.get(hero, {}).get(slot, Data.ITEM_NAMES[slot])[rarity]
	var item := {"name": names[rng.randi_range(0, names.size() - 1)], "slot": slot, "rarity": rarity,
		"attack": 0, "defense": 0, "regen": 0, "energy": quality.get("energy", 0)}
	var main: String = Data.MAIN_STAT[slot]
	item[main] = quality.main
	var others: Array = Data.STATS.keys().filter(func(k): return k != main)
	if rng.randi_range(0, 1) == 1:
		others.reverse()
	for i in quality.subs:
		item[others[i]] += 1
	return item

## 拿到新装备；对应部位空着就直接穿上。返回是否已穿上。
func add_loot(item: Dictionary) -> bool:
	if equipment.has(item.slot):
		bag.append(item)
		return false
	equipment[item.slot] = item
	return true

## 结算一场胜利：按每只怪物的等级发金币和经验、掷装备。
func roll_loot(enemy_ids: Array) -> Dictionary:
	var earned := 0
	var experience := 0
	var items: Array = []
	var chapter: Dictionary = Data.ACTS[act]
	for id in enemy_ids:
		experience += Data.XP[Data.ENEMIES[id].tier]
		var table: Dictionary = Data.LOOT[Data.ENEMIES[id].tier]
		earned += rng.randi_range(table.gold[0], table.gold[1])
		var rarity := -1
		if rng.randf() < table.red:
			rarity = Data.RED
		elif rng.randf() < table.chance:
			var weights := PackedFloat32Array()
			for i in table.rarity.size():
				weights.append(table.rarity[i] * chapter.loot_mult[i])
			rarity = rng.rand_weighted(weights)
		if rarity >= 0:
			var item := make_item(rarity)
			add_loot(item)
			items.append(item)
	earned = int(earned * chapter.gold_mult)
	if has_relic("lucky_coin"):
		earned = earned * 3 / 2
	gold += earned
	if level >= Data.MAX_LEVEL:
		experience = 0
	return {"gold": earned, "items": items, "xp": experience, "levels": gain_xp(experience)}

func is_last_act() -> bool:
	return act >= Data.ACTS.size() - 1

## 进入下一章：伤势痊愈，换一张新地图。
func next_act() -> void:
	act += 1
	hp = max_hp
	floor_index = -1
	row = -1
	_generate_map()

func equip(item: Dictionary) -> void:
	if not item in bag:
		return
	bag.erase(item)
	unequip(item.slot)
	equipment[item.slot] = item

func unequip(slot: String) -> void:
	if equipment.has(slot):
		bag.append(equipment[slot])
		equipment.erase(slot)

## 只能卖背包里的装备。返回卖得的金币。
func sell(item: Dictionary) -> int:
	if not item in bag:
		return 0
	bag.erase(item)
	var price: int = Data.RARITIES[item.rarity].price
	gold += price
	return price

func heal(n: int) -> void:
	hp = clampi(hp + n, 0, max_hp)

func upgrade_random() -> String:
	var options := deck.filter(func(c): return Data.can_upgrade(c))
	if options.is_empty():
		return ""
	var c: Dictionary = options[rng.randi_range(0, options.size() - 1)]
	c.up = true
	return Data.card(c).name

## 返回 n 张互不相同的奖励牌。
func card_choices(n: int, rare_bonus := 0.0) -> Array:
	var out: Array = []
	var ids: Array = []
	while out.size() < n:
		var roll := rng.randf()
		var rarity := "common"
		if roll < 0.08 + rare_bonus:
			rarity = "rare"
		elif roll < 0.42 + rare_bonus:
			rarity = "uncommon"
		var pool: Array = Data.CARDS.keys().filter(func(id):
			var card: Dictionary = Data.CARDS[id]
			return card.rarity == rarity and card.get("class", "warrior") == hero and not id in ids)
		if pool.is_empty():
			continue
		var id: String = pool[rng.randi_range(0, pool.size() - 1)]
		ids.append(id)
		out.append({"id": id, "up": false})
	return out

func encounter_for(type: String) -> Array:
	var chapter: Dictionary = Data.ACTS[act]
	if type == "boss":
		return chapter.boss
	var pool: Array = chapter.easy if floor_index < 3 else chapter.hard
	if type == "elite":
		pool = chapter.elite
	return pool[rng.randi_range(0, pool.size() - 1)]

func next_event() -> Dictionary:
	if seen_events.size() >= Data.EVENTS.size():
		seen_events.clear()
	var pool: Array = range(Data.EVENTS.size()).filter(func(i): return not i in seen_events)
	var pick: int = pool[rng.randi_range(0, pool.size() - 1)]
	seen_events.append(pick)
	return Data.EVENTS[pick]

func reachable_rows() -> Array:
	var next_floor := floor_index + 1
	if next_floor >= map.size():
		return []
	if floor_index < 0:
		return map[0].keys()
	return map[floor_index][row].next

func move_to(r: int) -> String:
	assert(r in reachable_rows())
	floor_index += 1
	row = r
	return map[floor_index][row].type

## 生成一个 3～5 场的副本：前面是本章普通遭遇，最后是副本首领。
func start_dungeon() -> void:
	var chapter: Dictionary = Data.ACTS[act]
	dungeon_total = rng.randi_range(3, 5)
	var pool: Array = chapter.hard.duplicate()
	dungeon.clear()
	for i in dungeon_total - 1:
		dungeon.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	dungeon.append(chapter.dungeon.boss)

## 打赢一场后推进。还没打完时回复 10% 生命，返回回复量。
func advance_dungeon() -> int:
	dungeon.pop_front()
	if dungeon.is_empty():
		return 0
	var healed := mini(int(max_hp * 0.1), max_hp - hp)
	heal(healed)
	return healed

## 在 first 层及之后放副本格子：前半段和后半段各一个。只挑同层还有别的路可走的层。
func _add_dungeons(first := 0) -> void:
	for band in [[3, 4, 5], [7, 8, 9]]:
		var floors: Array = band.filter(func(f): return f >= first and map[f].size() >= 2)
		if floors.is_empty():
			continue
		var f: int = floors[rng.randi_range(0, floors.size() - 1)]
		var rows: Array = map[f].keys()
		map[f][rows[rng.randi_range(0, rows.size() - 1)]].type = "dungeon"

func _has_dungeon() -> bool:
	return map.any(func(layer): return layer.values().any(func(node): return node.type == "dungeon"))

func _generate_map() -> void:
	map.clear()
	for f in FLOORS:
		map.append({})
	for path in 4:
		var r := rng.randi_range(0, ROWS - 1) if path > 1 else path * (ROWS - 1)
		for f in FLOORS:
			if not map[f].has(r):
				map[f][r] = {"type": _node_type(f), "next": []}
			if f == FLOORS - 1:
				break
			var nr := clampi(r + rng.randi_range(-1, 1), 0, ROWS - 1)
			# 避免两条路线交叉
			if nr != r and map[f].has(nr) and r in map[f][nr].next:
				nr = r
			if not nr in map[f][r].next:
				map[f][r].next.append(nr)
			r = nr
	for r in map[FLOORS - 1]:
		map[FLOORS - 1][r].next = [2]
	map.append({2: {"type": "boss", "next": []}})
	_add_dungeons()

func _node_type(f: int) -> String:
	if f == 0:
		return "fight"
	if f == 6:
		return "treasure"
	if f == FLOORS - 1:
		return "rest"
	var roll := rng.randf()
	if f >= 4 and roll < 0.14:
		return "elite"
	if f >= 4 and roll < 0.26:
		return "rest"
	if roll < 0.34:
		return "shop"
	if roll < 0.55:
		return "event"
	return "fight"

const _FIELDS := ["hp", "max_hp", "gold", "deck", "relics", "map", "floor_index", "row", "remove_cost", "seen_events"]
const _OPTIONAL_FIELDS := ["bag", "equipment", "hero", "act", "level", "xp"]  # 旧存档里可能没有

func save(path := SAVE_PATH) -> void:
	var d := {"seed": rng.seed, "state": rng.state}
	for k in _FIELDS + _OPTIONAL_FIELDS:
		d[k] = get(k)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_var(d)

func load_save(path := SAVE_PATH) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file:
		return false
	var d = file.get_var()
	if not d is Dictionary or not d.has_all(_FIELDS + ["seed", "state"]):
		return false
	rng.seed = d.seed
	rng.state = d.state
	for k in _FIELDS:
		set(k, d[k])
	for k in _OPTIONAL_FIELDS:
		if d.has(k):
			set(k, d[k])
	if not d.has("level"):  # 等级系统之前的存档：按进度补发，避免老角色从 1 级开始
		gain_xp((act * (FLOORS + 1) + floor_index + 1) * Data.LEGACY_XP_PER_FLOOR)
	if not _has_dungeon():  # 旧存档的地图：在还没走到的楼层补上副本
		_add_dungeons(floor_index + 1)
	return true

static func delete_save(path := SAVE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
