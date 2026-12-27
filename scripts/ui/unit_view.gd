extends Control
## 一个战斗单位：立绘、血条、格挡、状态；敌人还显示意图。

signal chosen

const Art = preload("res://scripts/ui/art.gd")
const UI = preload("res://scripts/ui/ui.gd")

const SIZE := Vector2(220, 300)

var unit: Dictionary
var art := "hero"
var color := Color("8f9bb0")
var highlight := false
var intent_text := ""
var intent_tip := ""
var intent_label: Label

# 动画播放期间血条显示的值可能落后于规则状态
var shown_hp := 0
var shown_block := 0
var _trail_hp := 0.0
var _hp_label: Label
var _block_label: Label
var _home := Vector2.ZERO
var _time := 0.0
var _motion: Tween

func _ready() -> void:
	size = SIZE
	_home = position
	_time = unit.uid * 1.7
	UI.label(self, unit.name, Rect2(0, 270, 220, 24), 16).mouse_filter = MOUSE_FILTER_IGNORE
	_hp_label = UI.label(self, "", Rect2(30, 226, 160, 20), 14)
	_hp_label.mouse_filter = MOUSE_FILTER_IGNORE
	_block_label = UI.label(self, "", Rect2(6, 220, 32, 32), 16)
	_block_label.mouse_filter = MOUSE_FILTER_IGNORE
	_trail_hp = unit.hp
	set_shown(unit.hp, unit.block)

	var tags: Array[String] = []
	var tips: Array[String] = []
	if unit.str != 0:
		tags.append("力%d" % unit.str)
		tips.append("力量：每次攻击伤害 +%d。" % unit.str)
	if unit.vuln > 0:
		tags.append("易%d" % unit.vuln)
		tips.append("易伤：受到的攻击伤害 +50%%，剩 %d 回合。" % unit.vuln)
	if unit.weak > 0:
		tags.append("弱%d" % unit.weak)
		tips.append("虚弱：攻击伤害 -25%%，剩 %d 回合。" % unit.weak)
	for key in unit.get("powers", {}):
		var names := {"momentum": "攻守", "fury": "暗燃", "thorns": "荆棘", "bulwark": "壁垒", "ritual": "统帅", "kindle": "火", "chill": "霜", "wildfire": "燎原", "tracker": "猎", "steady": "稳"}
		tags.append("%s%d" % [names[key], unit.powers[key]])
		tips.append(preload("res://scripts/core/data.gd").POWER_TEXT[key] % unit.powers[key] + "。")
	if unit.get("aim", 0) > 0:
		tags.append("蓄%d" % unit.aim)
		tips.append("蓄势：下一张攻击牌每段伤害 +%d。" % unit.aim)
	if unit.get("mark", 0) > 0:
		tags.append("印%d" % unit.mark)
		tips.append("猎印：被攻击牌命中时每段额外受到 %d 点伤害。" % unit.mark)
	if unit.get("burn", 0) > 0:
		tags.append("灼%d" % unit.burn)
		tips.append("灼烧：行动前受到 %d 点伤害，然后层数减 1。" % unit.burn)
	if unit.get("control", "") != "":
		var control: Dictionary = preload("res://scripts/core/data.gd").CONTROLS[unit.control]
		tags.append(control.tag)
		tips.append("%s：下一回合不能行动。" % control.name)
	elif unit.get("immune", false):
		tips.append("刚摆脱控制：这一回合内无法再次控制。")
	UI.label(self, "  ".join(tags), Rect2(0, 250, 220, 22), 15, Color("ffd58a")).mouse_filter = MOUSE_FILTER_IGNORE

	if intent_text != "":
		intent_label = UI.label(self, intent_text, Rect2(0, 0, 220, 30), 19, Color("ffc0a8"))
		intent_label.mouse_filter = MOUSE_FILTER_IGNORE
		tips.insert(0, "下一步：" + intent_tip)
	tooltip_text = "\n".join(tips)

func set_shown(hp: int, block: int) -> void:
	shown_hp = hp
	shown_block = block
	_trail_hp = maxf(_trail_hp, hp)
	_hp_label.text = "%d / %d" % [hp, unit.max_hp]
	_block_label.text = str(block) if block > 0 else ""

func _process(delta: float) -> void:
	_time += delta
	_trail_hp = move_toward(_trail_hp, shown_hp, delta * unit.max_hp * 0.6)
	queue_redraw()

func _draw() -> void:
	if highlight:
		draw_style_box(UI.box(Color(1, 0.85, 0.4, 0.08), Color("ffe27a")), Rect2(Vector2.ZERO, SIZE))
	var scale_base := 0.9 if art in Art.BIG else 0.95
	var breath := sin(_time * 2.2) * 0.014
	var hover := sin(_time * 5.0) * 7.0 if art == "bat" else 0.0
	if art in ["wisp", "lantern"]:
		hover = sin(_time * 2.6) * 6.0 - 6.0
	draw_set_transform(Vector2(110, 216 + hover), 0, Vector2(scale_base * (1.0 - breath * 0.5), scale_base * (1.0 + breath)))
	Art.creature(self, art, color)
	draw_set_transform(Vector2.ZERO)
	if unit.hp > 0:
		if unit.get("mark", 0) > 0:
			var mark := Vector2(166, 70)
			var red := Color("ff6a5a")
			draw_arc(mark, 13, 0, TAU, 24, red, 3.0, true)
			for i in 4:
				var dir := Vector2.from_angle(i * PI / 2)
				draw_line(mark + dir * 8, mark + dir * 20, red, 3.0)
		if unit.get("burn", 0) > 0:
			for i in 3:
				var flicker := 1.0 + sin(_time * 11.0 + i * 2.1) * 0.2
				Art.icon(self, "fire", Vector2(72 + i * 38, 206 - (i % 2) * 6), 11.0 * flicker)
		if unit.get("control", "") == "stun":
			for i in 3:
				var angle := _time * 4.0 + i * TAU / 3
				var star := Vector2(110 + cos(angle) * 40, 66 + sin(angle) * 10)
				for k in 4:
					var ray := Vector2.from_angle(k * PI / 4) * (9.0 if k % 2 == 0 else 5.0)
					draw_line(star - ray, star + ray, Color("ffe27a"), 3.0)
		elif unit.get("control", "") == "bind":
			for i in 4:
				var y := 110.0 + i * 30
				draw_line(Vector2(62, y), Vector2(158, y + 22), Color("9ee07a"), 4.0, true)
				draw_line(Vector2(158, y), Vector2(62, y + 22), Color("5f9a4a"), 4.0, true)
		elif unit.get("control", "") == "freeze":
			var ice := PackedVector2Array([Vector2(62, 222), Vector2(48, 130), Vector2(76, 70), Vector2(112, 86), Vector2(146, 60), Vector2(174, 128), Vector2(160, 222)])
			draw_colored_polygon(ice, Color(0.55, 0.85, 1.0, 0.42))
			ice.append(ice[0])
			draw_polyline(ice, Color(0.85, 0.97, 1.0, 0.9), 2.5, true)
	draw_rect(Rect2(30, 228, 160, 16), Color("2b1719"))
	draw_rect(Rect2(30, 228, 160.0 * _trail_hp / unit.max_hp, 16), Color("f2d38a"))
	draw_rect(Rect2(30, 228, 160.0 * shown_hp / unit.max_hp, 16), Color("b8383d"))
	draw_rect(Rect2(30, 228, 160, 16), Color("6b9fd8") if shown_block > 0 else Color("14121a"), false, 2)
	if shown_block > 0:
		draw_circle(Vector2(22, 236), 16, Color("3d6fa8"))

func _new_motion() -> Tween:
	if _motion:
		_motion.kill()
	position = _home
	_motion = create_tween()
	return _motion

## dir: +1 向右，-1 向左。
func lunge(dir: float) -> void:
	var t := _new_motion()
	t.tween_property(self, "position", _home + Vector2(dir * 70, -8), 0.09).set_ease(Tween.EASE_IN)
	t.tween_property(self, "position", _home, 0.16).set_ease(Tween.EASE_OUT)

func hop() -> void:
	var t := _new_motion()
	t.tween_property(self, "position", _home + Vector2(0, -26), 0.09)
	t.tween_property(self, "position", _home, 0.14)

func recoil(dir: float, strength: float) -> void:
	var t := _new_motion()
	for offset in [1.0, -0.5, 0.3, 0.0]:
		t.tween_property(self, "position", _home + Vector2(dir * strength * offset, 0), 0.045)

func flash(tint: Color) -> void:
	modulate = tint
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.25)

func die() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	if intent_label:
		intent_label.hide()
	var t := create_tween()
	t.tween_interval(0.15)
	t.tween_property(self, "modulate:a", 0.0, 0.45)
	t.parallel().tween_property(self, "position:y", _home.y + 55, 0.45)
	t.tween_callback(hide)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		chosen.emit()
