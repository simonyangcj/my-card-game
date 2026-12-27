extends ColorRect
## 装备与背包弹窗。战斗中只能查看。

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

	UI.label(self, "装备", Rect2(0, 20, 1280, 44), 32, Color("f0d488"))
	UI.label(self, "金币 %d" % run.gold, Rect2(1060, 28, 180, 30), 20, Color("ffd58a"))
	var summary := "攻击力 +%d    防御力 %d    自动回复 %d" % [run.stat("attack"), run.stat("defense"), run.stat("regen")]
	if run.stat("energy") > 0:
		summary += "    行动点 +%d" % run.stat("energy")
	UI.label(self, summary, Rect2(0, 72, 1280, 30), 22)
	var hint := "攻击力：每段攻击伤害增加。防御力：每段受到的攻击伤害减少（最多减一半）。自动回复：每回合开始时回血。"
	if read_only:
		hint = "战斗中无法更换或出售装备。"
	UI.label(self, hint, Rect2(0, 100, 1280, 26), 15, Color("b9b4a6"))

	var y := 134
	for slot in Data.SLOTS:
		_add_slot(slot, y)
		y += 102

	UI.label(self, "背包（%d）" % run.bag.size(), Rect2(560, 140, 660, 30), 20)
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(560, 176)
	_scroll.size = Vector2(660, 460)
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
	_frame(self, Rect2(60, y, 460, 96), border)
	UI.gear_icon(self, Rect2(72, y + 12, 72, 72), slot, run.hero, border, not item)
	UI.label(self, Data.SLOTS[slot], Rect2(158, y + 6, 60, 24), 15, Color("b9b4a6"), false)
	if not item:
		UI.label(self, "（空）", Rect2(158, y + 40, 300, 32), 20, Color("77737f"), false)
		return
	UI.label(self, Data.RARITIES[item.rarity].name, Rect2(214, y + 6, 180, 24), 14, border, false)
	UI.label(self, item.name, Rect2(158, y + 32, 250, 30), 20, border, false)
	UI.label(self, Data.item_stats_text(item), Rect2(158, y + 64, 356, 26), 16, Color("efe8da"), false)
	if not read_only:
		UI.button(self, "卸下", Rect2(424, y + 14, 82, 36), func():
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
