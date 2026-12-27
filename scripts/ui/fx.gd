extends Node2D
## 一次性的打击特效，播完自动销毁。

const DURATION := {"slash": 0.24, "spark": 0.3, "shield": 0.4, "heal": 0.6, "buff": 0.6, "curse": 0.6, "fire": 0.45, "ice": 0.45, "beam": 0.55, "reticle": 0.5}

var kind := "slash"
var color := Color.WHITE
var reach_to := Vector2.ZERO  # 光束终点（相对起点）
var progress := 0.0:
	set(v):
		progress = v
		queue_redraw()

static func spawn(parent: Node, p_kind: String, at: Vector2, p_color: Color) -> void:
	var fx = load("res://scripts/ui/fx.gd").new()
	fx.kind = p_kind
	fx.color = p_color
	fx.position = at
	fx.z_index = 9
	parent.add_child(fx)

## 从 from 射向 to 的光束：先伸过去，停留片刻后淡出。
static func beam(parent: Node, from: Vector2, to: Vector2, p_color: Color) -> void:
	var fx = load("res://scripts/ui/fx.gd").new()
	fx.kind = "beam"
	fx.color = p_color
	fx.position = from
	fx.reach_to = to - from
	fx.z_index = 9
	parent.add_child(fx)

## 从 from 飞到 to 的法术弹。
static func bolt(parent: Node, from: Vector2, to: Vector2, p_color: Color, flight: float) -> void:
	var orb := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 12:
		points.append(Vector2.from_angle(i * TAU / 12) * (14.0 if i % 2 == 0 else 9.0))
	orb.polygon = points
	orb.color = p_color
	orb.position = from
	orb.z_index = 9
	parent.add_child(orb)
	var t := orb.create_tween()
	t.tween_property(orb, "position", to, flight)
	t.parallel().tween_property(orb, "rotation", TAU, flight)
	t.tween_callback(orb.queue_free)

func _ready() -> void:
	var t := create_tween()
	t.tween_property(self, "progress", 1.0, DURATION[kind])
	t.tween_callback(queue_free)

func _draw() -> void:
	var c := Color(color, 1.0 - progress * progress)
	match kind:
		"reticle":  # 从大到小收拢的准星
			var r := 70.0 - 40.0 * minf(1.0, progress * 2.0)
			draw_arc(Vector2.ZERO, r, 0, TAU, 40, c, 3.0, true)
			for i in 4:
				var dir := Vector2.from_angle(i * PI / 2 + (1.0 - progress) * 1.5)
				draw_line(dir * (r - 12), dir * (r + 14), c, 4.0)
		"beam":
			var head := reach_to * minf(1.0, progress / 0.3)
			var fade := 1.0 - clampf((progress - 0.55) / 0.45, 0.0, 1.0)
			draw_line(Vector2.ZERO, head, Color(color, 0.35 * fade), 26.0, true)
			draw_line(Vector2.ZERO, head, Color(color, fade), 4.0 + 7.0 * fade, true)
			draw_line(Vector2.ZERO, head, Color(1, 1, 1, 0.85 * fade), 3.0 * fade, true)
			var side := reach_to.orthogonal().normalized()
			for i in 8:
				var at := head * ((i + 0.5) / 8.0) + side * sin(progress * 25.0 + i * 2.3) * 14.0
				draw_circle(at, 3.5 * fade, Color(color, fade))
			draw_circle(head, 15.0 * fade, Color(color, fade))
			draw_circle(head, 7.0 * fade, Color(1, 1, 1, fade))
		"fire":
			for i in 14:
				var spread := Vector2.from_angle(i * TAU / 14) * (12.0 + 48.0 * progress)
				var rise := Vector2(0, -50.0 * progress * (1.0 if i % 3 else 1.6))
				var tone := color.lerp(Color("ffe07a"), (i % 4) / 4.0)
				draw_circle(spread * Vector2(1, 0.7) + rise, (11.0 - i % 3 * 2.0) * (1.0 - progress) + 1.0, Color(tone, c.a))
		"ice":
			for i in 10:
				var dir := Vector2.from_angle(i * TAU / 10 + 0.2)
				var tip := dir * (25.0 + 55.0 * minf(1.0, progress * 1.6))
				var side := dir.orthogonal() * 6.0 * (1.0 - progress) 
				if side.length() > 0.5:
					draw_colored_polygon(PackedVector2Array([tip, tip * 0.55 + side, tip * 0.25, tip * 0.55 - side]), c)
		"slash":
			var from := Vector2(55, -65)
			var head := from.lerp(Vector2(-55, 65), minf(1.0, progress * 1.8))
			var tail := from.lerp(Vector2(-55, 65), maxf(0.0, progress * 1.8 - 0.8))
			if head.distance_to(tail) > 2:
				var side := (head - tail).orthogonal().normalized() * 9.0 * (1.0 - progress)
				var mid := (head + tail) / 2
				draw_colored_polygon(PackedVector2Array([tail, mid + side, head, mid - side * 0.3]), c)
		"spark":
			for i in 9:
				var dir := Vector2.from_angle(i * TAU / 9 + 0.3)
				var reach := 20.0 + 55.0 * progress * (1.0 if i % 2 else 0.7)
				draw_line(dir * reach * 0.55, dir * reach, c, 4.0 * (1.0 - progress) + 1.0)
		"shield":
			var r := 45.0 + 30.0 * progress
			draw_arc(Vector2.ZERO, r, 0, TAU, 40, c, 6.0 * (1.0 - progress) + 1.0, true)
			var s := 1.0 + progress * 0.4
			var points := PackedVector2Array([Vector2(-24, -26), Vector2(0, -32), Vector2(24, -26), Vector2(18, 10), Vector2(0, 30), Vector2(-18, 10)])
			for i in points.size():
				points[i] *= s
			draw_colored_polygon(points, Color(color, 0.45 * (1.0 - progress)))
		"heal", "buff":
			for i in 6:
				var p := Vector2(-50 + i * 20, 50 - 90 * progress - (i % 3) * 18)
				if kind == "heal":
					draw_rect(Rect2(p - Vector2(2, 7), Vector2(4, 14)), c)
					draw_rect(Rect2(p - Vector2(7, 2), Vector2(14, 4)), c)
				else:
					draw_polyline(PackedVector2Array([p + Vector2(-7, 6), p, p + Vector2(7, 6)]), c, 3.0)
		"curse":
			for i in 7:
				var a := i * TAU / 7 + progress * 4.0
				draw_circle(Vector2(cos(a) * 55, sin(a) * 25 + 40 - 70 * progress), 6.0 * (1.0 - progress) + 1.0, c)
