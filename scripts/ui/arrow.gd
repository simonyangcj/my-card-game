extends Node2D
## 一支飞行中的箭：沿弧线飞向目标，带拖尾；普通箭会钉在目标上，穿甲箭会穿过去。

const STICK := 0.28  # 命中后停留时间
const STYLE := {
	"arrow": {"trail": "ffe9b0", "length": 46.0, "width": 3.0, "arc": 40.0},
	"pierce": {"trail": "6ff6ff", "length": 60.0, "width": 4.0, "arc": 0.0},
	"heavy": {"trail": "ffb03c", "length": 72.0, "width": 6.0, "arc": 18.0},
	"volley": {"trail": "d8ffb0", "length": 42.0, "width": 3.0, "arc": 0.0},
}

var style := "arrow"
var from := Vector2.ZERO
var to := Vector2.ZERO
var flight := 0.16
var delay := 0.0
var age := 0.0

static func shoot(parent: Node, p_from: Vector2, p_to: Vector2, p_style: String, p_flight: float, p_delay := 0.0) -> void:
	var a = load("res://scripts/ui/arrow.gd").new()
	a.style = p_style
	a.from = p_from
	a.to = p_to
	a.flight = p_flight
	a.delay = p_delay
	a.z_index = 9
	parent.add_child(a)

func _process(delta: float) -> void:
	age += delta
	if age > delay + flight + STICK:
		queue_free()
	queue_redraw()

func _at(p: float) -> Vector2:
	return from.lerp(to, p) + Vector2(0, -sin(p * PI) * STYLE[style].arc)

func _draw() -> void:
	var t := age - delay
	if t < 0:
		return
	var s: Dictionary = STYLE[style]
	var tint := Color(s.trail)
	var p := t / flight
	var through := style == "pierce"
	var fade := 1.0
	var tip: Vector2
	var dir: Vector2
	if p < 1.0 or through:
		tip = _at(p) if p <= 1.0 else to + (to - from).normalized() * (p - 1.0) * flight * 900.0
		dir = (_at(minf(p, 1.0)) - _at(maxf(0.0, minf(p, 1.0) - 0.05))).normalized()
	else:
		tip = to
		dir = (to - _at(0.95)).normalized().rotated(sin(t * 70.0) * 0.08 * maxf(0.0, 1.0 - (p - 1.0) * 2.0))
	if p >= 1.0:
		fade = 1.0 - clampf((t - flight) / STICK, 0.0, 1.0)

	# 拖尾
	var tail_from := maxf(0.0, p - 0.55)
	var tail_to := minf(p, 1.0)
	for i in 8:
		var a := lerpf(tail_from, tail_to, i / 8.0)
		var b := lerpf(tail_from, tail_to, (i + 1) / 8.0)
		var k := (i + 1) / 8.0 * fade
		draw_line(_at(a), _at(b), Color(tint, 0.75 * k), s.width * 2.2 * k + 1.0, true)
	if through:
		draw_line(from, tip, Color(tint, 0.3 * fade), 16.0 * fade, true)

	if dir == Vector2.ZERO:
		dir = (to - from).normalized()
	var side := dir.orthogonal()
	var back: Vector2 = tip - dir * s.length
	draw_line(back, tip, Color(Color("14121a"), fade), s.width + 2.5, true)
	draw_line(back, tip, Color(Color("c79a62"), fade), s.width, true)
	var head: float = 7.0 + s.width * 1.6
	draw_colored_polygon(PackedVector2Array([tip + dir * head, tip - dir * 3.0 + side * head * 0.55, tip - dir * 3.0 - side * head * 0.55]),
		Color(tint.lightened(0.4), fade))
	for flip in [-1.0, 1.0]:
		var root: Vector2 = back + dir * 12.0
		draw_colored_polygon(PackedVector2Array([root, back - dir * 4.0 + side * 9.0 * flip, back - dir * 6.0]), Color(Color("e85c4a"), fade))
