extends Control
## 横向行军地图：从左侧营地一路走到右侧巨龙巢穴。

signal node_chosen(row: int)

const Art = preload("res://scripts/ui/art.gd")
const UI = preload("res://scripts/ui/ui.gd")

const ICONS := {"fight": "战", "elite": "精", "event": "？", "rest": "营", "shop": "商", "treasure": "宝", "boss": "首", "dungeon": "副"}
const NAMES := {"fight": "战斗", "elite": "精英（掉落遗物）", "event": "奇遇", "rest": "营地", "shop": "商队", "treasure": "宝箱", "boss": "首领", "dungeon": "副本（连续战斗，首领必掉装备）"}
const COLORS := {"fight": "7a4a46", "elite": "9c3b6e", "event": "4d6e8c", "rest": "4f7d52", "shop": "9a7b33", "treasure": "b08a2e", "boss": "b5432f", "dungeon": "6a3fb0"}

var run

func setup(p_run) -> void:
	run = p_run
	set_anchors_preset(PRESET_FULL_RECT)

func _pos(floor_i: int, r: int) -> Vector2:
	return Vector2(80 + floor_i * 93, 160 + r * 112)

func _ready() -> void:
	var reachable: Array = run.reachable_rows()
	for f in run.map.size():
		for r in run.map[f]:
			var type: String = run.map[f][r].type
			var open: bool = f == run.floor_index + 1 and r in reachable
			var b := UI.button(self, ICONS[type], Rect2(_pos(f, r) - Vector2(26, 26), Vector2(52, 52)),
				func(): node_chosen.emit(r), 22)
			var border := Color("ffe27a") if open else Color("6b6578")
			if f == run.floor_index and r == run.row:
				border = Color.WHITE
			for state in ["normal", "disabled", "hover", "pressed"]:
				var fill := Color(COLORS[type])
				if state == "hover":
					fill = fill.lightened(0.25)
				elif state == "disabled" and f > run.floor_index:
					fill = fill.darkened(0.25)
				elif state == "disabled" and not (f == run.floor_index and r == run.row):
					fill = Color("35323d")
				b.add_theme_stylebox_override(state, UI.box(fill, border, 26))
			b.disabled = not open
			b.tooltip_text = NAMES[type]
	UI.label(self, "第 %d 章 · %s —— 点击发光边框的节点前进" % [run.act + 1, preload("res://scripts/core/data.gd").ACTS[run.act].name],
		Rect2(240, 66, 800, 32), 22)
	UI.label(self, "战=战斗  精=精英  副=副本  ？=奇遇  营=营地  商=商队  宝=宝箱  首=首领", Rect2(240, 676, 800, 28), 16, Color("b9b4a6"))

func _draw() -> void:
	Art.backdrop(self, size, run.act)
	draw_rect(Rect2(24, 108, 1232, 560), Color(0.06, 0.05, 0.09, 0.78))
	for f in run.map.size() - 1:
		for r in run.map[f]:
			for nr in run.map[f][r].next:
				draw_dashed_line(_pos(f, r), _pos(f + 1, nr), Color("a9946a", 0.65), 3.0, 9.0)
