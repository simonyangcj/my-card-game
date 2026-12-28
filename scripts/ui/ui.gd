extends RefCounted
## 通用控件构造函数。

const Art = preload("res://scripts/ui/art.gd")

static func theme() -> Theme:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Noto Sans CJK SC", "Noto Sans SC", "Microsoft YaHei", "PingFang SC", "WenQuanYi Micro Hei"])
	# 控件入树前就会排版文字，用的是引擎默认主题的字体。它没有汉字，
	# 每次都要现查系统后备字体（每段十几毫秒），出牌时会明显卡顿。
	ThemeDB.get_default_theme().default_font = font
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 18
	t.set_stylebox("normal", "Button", box(Color("3b3450"), Color("a9946a")))
	t.set_stylebox("hover", "Button", box(Color("52476e"), Color("f0d488")))
	t.set_stylebox("pressed", "Button", box(Color("2c263d"), Color("f0d488")))
	t.set_stylebox("disabled", "Button", box(Color("2b2934"), Color("55525e")))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("panel", "TooltipPanel", box(Color("15131d"), Color("a9946a")))
	return t

static func box(fill: Color, border: Color, radius := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(8)
	return s

static func label(parent: Node, text: String, rect: Rect2, size := 18, color := Color("efe8da"), center := true) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY  # 须在设置尺寸之前，否则长文本会撑宽控件
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("14121a"))
	l.add_theme_constant_override("outline_size", 4)
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l

static func button(parent: Node, text: String, rect: Rect2, on_press: Callable, size := 18) -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b

## 带品质色边框的装备图标，武器、帽子、盔甲的样式随职业变化。空部位传 dim = true。
static func gear_icon(parent: Node, rect: Rect2, slot: String, hero: String, tint: Color, dim := false) -> Control:
	var kind: String = {"weapon": "sword", "helmet": "helmet", "armor": "armor", "shield": "shield", "trinket": "ring"}[slot]
	if hero == "mage":
		kind = {"sword": "staff", "helmet": "hat", "armor": "robe"}.get(kind, kind)
	elif hero == "ranger":
		kind = {"sword": "bow", "helmet": "hood"}.get(kind, kind)
	var icon := Control.new()
	icon.position = rect.position
	icon.size = rect.size
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if dim:
		icon.modulate.a = 0.35
	icon.draw.connect(func():
		icon.draw_style_box(box(Color("17141f"), tint), Rect2(Vector2.ZERO, rect.size))
		Art.gear(icon, kind, rect.size / 2, rect.size.x * 0.36, tint))
	parent.add_child(icon)
	return icon

## 盖住整个屏幕并拦截点击的半透明层。
static func overlay(parent: Node, alpha := 0.88) -> Control:
	var o := ColorRect.new()
	o.color = Color(0.05, 0.04, 0.08, alpha)
	o.set_anchors_preset(Control.PRESET_FULL_RECT)
	o.z_index = 20
	parent.add_child(o)
	return o
