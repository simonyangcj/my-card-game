extends ColorRect
## 属性、装备与背包弹窗。战斗中只能查看。

signal changed
signal closed
signal sold

const Data = preload("res://scripts/core/data.gd")
const UI = preload("res://scripts/ui/ui.gd")

var run
var read_only := false
var _confirm = null  # 等待二次确认卖出的高品质装备
var _scroll: ScrollContainer

func setup(p_run, p_read_only: bool) -> void:
	run = p_run
	read_only = p_read_only
	color = Color(0.05, 0.04, 0.08, 0.96)
	set_anchors_preset(PRESET_FULL_RECT)
	z_index = 20
	render()

func render() -> void:
	var scrolled := _scroll.scroll_vertical if _scroll else 0
	for child in get_children():
		remove_child(child)
		child.queue_free()

	UI.label(self, "属性与装备", Rect2(0, 8, 1280, 40), 30, Color("f0d488"))
	UI.label(self, "金币 %d" % run.gold, Rect2(1060, 14, 180, 30), 20, Color("ffd58a"))
	_add_attributes()
	var hint := "防御力、生命上限每级 +1，攻击力每 2 级 +1。防御力每段最多减免一半伤害。自动回复：每回合开始时回血。"
	if read_only:
		hint = "战斗中无法更换或出售装备。"
	UI.label(self, hint, Rect2(0, 134, 1280, 22), 14, Color("b9b4a6"))

	var y := 158
	for slot in Data.SLOTS:
		_add_slot(slot, y)
		y += 97

	UI.label(self, "背包（%d）" % run.bag.size(), Rect2(560, 160, 660, 30), 20)
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(560, 194)
	_scroll.size = Vector2(660, 444)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	_scroll.add_child(list)
	var items: Array = run.bag.duplicate()
	items.sort_custom(func(a, b): return a.rarity > b.rarity if a.rarity != b.rarity else a.slot < b.slot)
	for item in items:
		list.add_child(_row(item))
	if items.is_empty():
		UI.label(self, "背包是空的。打倒怪物有机会掉落装备。", Rect2(560, 300, 660, 40), 18, Color("b9b4a6"))
	_scroll.set_deferred("scroll_vertical", scrolled)

	UI.button(self, "返回", Rect2(565, 655, 150, 46), func(): closed.emit())

## 顶部的人物属性：等级、经验、攻防来源，以及当前敌人增强幅度。
func _add_attributes() -> void:
	_frame(self, Rect2(60, 52, 1160, 80), Color("a9946a"))
	var maxed: bool = run.level >= Data.MAX_LEVEL
	UI.label(self, "等级 %d / %d" % [run.level, Data.MAX_LEVEL], Rect2(78, 58, 150, 30), 22, Color("f0d488"), false)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", UI.box(Color("17141f"), Color("55525e"), 4))
	bar.add_theme_stylebox_override("fill", UI.box(Color("c9a6ff"), Color("8a6fb8"), 4))
	bar.position = Vector2(236, 64)
	bar.size = Vector2(240, 18)
	bar.max_value = Data.xp_to_next(run.level)
	bar.value = bar.max_value if maxed else run.xp
	add_child(bar)
	var progress := "已满级" if maxed else "经验 %d / %d" % [run.xp, Data.xp_to_next(run.level)]
	UI.label(self, progress, Rect2(488, 58, 140, 30), 16, Color("efe8da"), false)
	var mult := Data.level_mult(run.level)
	var enemy := UI.label(self, "敌人随你的等级增强：生命 +%d%%，攻击 +%d%%" % [roundi((mult.x - 1) * 100), roundi((mult.y - 1) * 100)],
		Rect2(650, 58, 552, 30), 15, Color("ffc0a8"), false)
	enemy.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var parts: Array[String] = ["生命 %d / %d" % [run.hp, run.max_hp]]
	for key in Data.LEVELS_PER_POINT:
		parts.append("%s +%d（等级 %d，装备 %d）" % [Data.STATS[key], run.total_stat(key), run.level_stat(key), run.stat(key)])
	parts.append("自动回复 %d" % run.stat("regen"))
	if run.stat("energy") > 0:
		parts.append("行动点 +%d" % run.stat("energy"))
	UI.label(self, "    ".join(parts), Rect2(78, 94, 1124, 30), 18, Color("efe8da"), false)

func _frame(parent: Node, rect: Rect2, border: Color) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.mouse_filter = MOUSE_FILTER_PASS
	p.add_theme_stylebox_override("panel", UI.box(Color("221e2e"), border))
	parent.add_child(p)
	return p

func _add_slot(slot: String, y: int) -> void:
	var item = run.equipment.get(slot)
	var border := Color(Data.RARITIES[item.rarity].color) if item else Color("55525e")
	_frame(self, Rect2(60, y, 460, 92), border)
	UI.gear_icon(self, Rect2(72, y + 10, 72, 72), slot, run.hero, border, not item)
	UI.label(self, Data.SLOTS[slot], Rect2(158, y + 4, 60, 24), 15, Color("b9b4a6"), false)
	if not item:
		UI.label(self, "（空）", Rect2(158, y + 38, 300, 32), 20, Color("77737f"), false)
		return
	UI.label(self, Data.RARITIES[item.rarity].name, Rect2(214, y + 4, 180, 24), 14, border, false)
	UI.label(self, item.name, Rect2(158, y + 30, 250, 30), 20, border, false)
	UI.label(self, Data.item_stats_text(item), Rect2(158, y + 61, 356, 26), 16, Color("efe8da"), false)
	if not read_only:
		UI.button(self, "卸下", Rect2(424, y + 12, 82, 36), func():
			run.unequip(slot)
			_after_change(), 15)

func _row(item: Dictionary) -> Control:
	var row := Control.new()
	row.custom_minimum_size = Vector2(640, 68)
	var quality: Dictionary = Data.RARITIES[item.rarity]
	var tint := Color(quality.color)
	_frame(row, Rect2(0, 0, 640, 68), tint)
	UI.gear_icon(row, Rect2(10, 8, 52, 52), item.slot, run.hero, tint)
	UI.label(row, "%s  [%s]" % [item.name, Data.SLOTS[item.slot]], Rect2(74, 6, 220, 30), 18, tint, false)
	UI.label(row, quality.name, Rect2(298, 6, 108, 30), 14, tint, false)
	UI.label(row, Data.item_stats_text(item), Rect2(74, 36, 332, 26), 15, Color("efe8da"), false)
	if read_only:
		return row
	UI.button(row, "装备", Rect2(410, 13, 80, 42), func():
		run.equip(item)
		_after_change(), 16)
	var confirming: bool = is_same(_confirm, item)
	var text := "确认卖出？" if confirming else "卖出 %d金" % quality.price
	UI.button(row, text, Rect2(500, 13, 128, 42), func(): _on_sell(item), 16)
	return row

func _on_sell(item: Dictionary) -> void:
	# 紫色和橙色要点两次，防止手滑
	if item.rarity >= 3 and not is_same(_confirm, item):
		_confirm = item
		render()
		return
	run.sell(item)
	sold.emit()
	_after_change()

func _after_change() -> void:
	_confirm = null
	render()
	changed.emit()
