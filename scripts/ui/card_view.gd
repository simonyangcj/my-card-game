extends Control

signal chosen

const Data = preload("res://scripts/core/data.gd")
const Art = preload("res://scripts/ui/art.gd")
const UI = preload("res://scripts/ui/ui.gd")

const SIZE := Vector2(150, 210)
const RARITY_COLOR := {"starter": "8d8a96", "common": "b9b4a6", "uncommon": "5fb4e0", "rare": "e8b84a", "status": "77617f"}
const TYPE_COLOR := {"attack": "4a2a30", "skill": "25364a", "power": "3d3252", "status": "2e2a30"}
const TYPE_NAME := {"attack": "攻击", "skill": "战技", "power": "光环", "status": "状态"}
const ELEMENT_COLOR := {"fire": "4d2a20", "frost": "1f3a52", "arrow": "2f3d28", "pierce": "1f4446", "heavy": "4a3820", "volley": "33421f"}
const ELEMENT_NAME := {"fire": "火焰", "frost": "寒冰", "arrow": "箭术", "pierce": "穿透", "heavy": "重箭", "volley": "箭雨"}

var def: Dictionary
var playable := true
var selected := false
var lift := 0.0  # 悬停时上移的距离
var _home := Vector2.ZERO

static func create(inst: Dictionary, modify := Callable()) -> Control:
	var view = load("res://scripts/ui/card_view.gd").new()
	view.def = Data.card(inst)
	view.size = SIZE
	view.custom_minimum_size = SIZE
	view.pivot_offset = Vector2(SIZE.x / 2, SIZE.y)
	UI.label(view, view.def.name, Rect2(26, 6, 118, 26), 17).mouse_filter = MOUSE_FILTER_IGNORE
	var type_text: String = TYPE_NAME[view.def.type]
	if view.def.get("class", "") == "mage":
		type_text = ELEMENT_NAME.get(view.def.get("element", ""), "奥术") + " · " + ("法术" if view.def.type != "power" else "光环")
	elif view.def.get("class", "") == "ranger" and view.def.has("element"):
		type_text = ELEMENT_NAME[view.def.element] + " · 攻击"
	UI.label(view, type_text, Rect2(0, 98, 150, 18), 12, Color("b9b4a6")).mouse_filter = MOUSE_FILTER_IGNORE
	view.tooltip_text = Data.keyword_help(view.def)
	var text := Data.describe(view.def, modify)
	UI.label(view, text, Rect2(10, 118, 130, 86), 14 if text.length() < 36 else 12).mouse_filter = MOUSE_FILTER_IGNORE
	if view.def.cost >= 0:
		UI.label(view, str(view.def.cost), Rect2(-6, -6, 36, 36), 22).mouse_filter = MOUSE_FILTER_IGNORE
	return view

func _ready() -> void:
	mouse_entered.connect(_hover.bind(true))
	mouse_exited.connect(_hover.bind(false))

func _hover(on: bool) -> void:
	if on:
		_home = position
		position.y -= lift
		scale = Vector2(1.12, 1.12)
		z_index = 5
	else:
		position = _home
		scale = Vector2.ONE
		z_index = 0

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		chosen.emit()

func _draw() -> void:
	var border := Color("ffe27a") if selected else Color(RARITY_COLOR[def.rarity])
	draw_style_box(UI.box(Color(ELEMENT_COLOR.get(def.get("element", ""), TYPE_COLOR[def.type])), border, 10), Rect2(Vector2.ZERO, SIZE))
	draw_rect(Rect2(10, 34, 130, 64), Color("17141f"))
	Art.icon(self, def.get("element", def.type), Vector2(75, 66), 27)
	if def.cost >= 0:
		draw_circle(Vector2(12, 12), 17, Color("c96a2b"))
		draw_arc(Vector2(12, 12), 17, 0, TAU, 24, Color("ffe0a8"), 2.0, true)
	if not playable:
		draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0, 0, 0, 0.35))
