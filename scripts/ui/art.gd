extends RefCounted
## 本游戏的全部图形都在这里用几何形状画出来。

const INK := Color("14121a")

static func _poly(c: CanvasItem, points: Array, color: Color, outline := true) -> void:
	var p := PackedVector2Array(points)
	c.draw_colored_polygon(p, color)
	if outline:
		p.append(p[0])
		c.draw_polyline(p, INK, 2.0, true)

static func _dot(c: CanvasItem, pos: Vector2, r: float, color: Color) -> void:
	c.draw_circle(pos, r, color)
	c.draw_arc(pos, r, 0, TAU, 32, INK, 2.0, true)

static func _v(list: Array) -> Array:
	var out: Array = []
	for i in range(0, list.size(), 2):
		out.append(Vector2(list[i], list[i + 1]))
	return out

## 首领级的大型立绘，需要更靠上摆放并略微缩小。
const BIG := ["dragon", "witch", "king", "spider", "serpent", "eye"]

## 原点在脚底中央，单位大约高 140。
static func creature(c: CanvasItem, kind: String, base: Color) -> void:
	var dark := base.darkened(0.35)
	var light := base.lightened(0.25)
	var eye := Color("ffd84d")
	match kind:
		"spider":
			for side in [-1.0, 1.0]:
				for i in 4:
					var leg := PackedVector2Array([Vector2(side * 16, -62), Vector2(side * (48 + i * 20), -128 + i * 16), Vector2(side * (62 + i * 24), 0)])
					c.draw_polyline(leg, INK, 11.0, true)
					c.draw_polyline(leg, dark, 6.0, true)
			_dot(c, Vector2(20, -82), 50, base)
			_poly(c, _v([20, -118, 36, -84, 20, -50, 4, -84]), Color("ff5a6a"))
			_dot(c, Vector2(-30, -62), 32, dark)
			for p in [[-48, -74, 6.0], [-30, -78, 6.0], [-55, -58, 4.0], [-16, -68, 4.0]]:
				c.draw_circle(Vector2(p[0], p[1]), p[2], eye)
			_poly(c, _v([-54, -44, -46, -16, -38, -42]), Color("e9e4d4"))
			_poly(c, _v([-30, -38, -20, -14, -16, -42]), Color("e9e4d4"))
		"serpent":
			var body := PackedVector2Array(_v([92, -8, 60, -2, 10, -6, -36, -20, -50, -46, -26, -66, 24, -64, 52, -82, 44, -108, 8, -118, -26, -122, -44, -146]))
			c.draw_polyline(body, INK, 36.0, true)
			c.draw_polyline(body, base, 30.0, true)
			c.draw_polyline(body, light, 8.0, true)
			for p in body.slice(1, 11):
				_poly(c, [p + Vector2(-7, -14), p + Vector2(2, -32), p + Vector2(9, -14)], Color("d8f2ff"))
			_poly(c, _v([-34, -168, -72, -174, -112, -148, -80, -146, -104, -128, -60, -126, -28, -134, -20, -154]), base)
			_poly(c, _v([-42, -168, -20, -196, -26, -160]), Color("d8f2ff"))
			_dot(c, Vector2(-64, -156), 7, eye)
			_poly(c, _v([-100, -146, -94, -132, -88, -146]), Color.WHITE)
			_poly(c, _v([-112, -146, -130, -140, -120, -146, -130, -152]), Color("e85c6a"))
		"eye":
			for i in 5:
				var x := -48 + i * 24
				var tail := PackedVector2Array([Vector2(x * 0.7, -70), Vector2(x, -42), Vector2(x * 0.8 + 10, -22), Vector2(x * 1.2, -4)])
				c.draw_polyline(tail, INK, 12.0, true)
				c.draw_polyline(tail, dark, 7.0, true)
			for i in 9:
				var a := PI * 0.85 + i * PI * 1.3 / 8.0
				var dir := Vector2.from_angle(a)
				var side := dir.orthogonal() * 9.0
				var center := Vector2(0, -112)
				_poly(c, [center + dir * 56 + side, center + dir * (86 if i % 2 == 0 else 74), center + dir * 56 - side], dark)
			_dot(c, Vector2(0, -112), 62, base)
			_dot(c, Vector2(-6, -112), 42, Color("f4ecdc"))
			_dot(c, Vector2(-16, -112), 24, Color("e8a02a"))
			_poly(c, _v([-16, -134, -10, -112, -16, -90, -22, -112]), INK)
			c.draw_circle(Vector2(-24, -122), 6, Color.WHITE)
		"ranger":
			_poly(c, _v([-24, -100, -50, -16, -20, -24, -10, -96]), dark)
			_poly(c, _v([-34, -100, -24, -108, -12, -58, -24, -52]), Color("7a5136"))
			for x in [-32, -27, -22]:
				_poly(c, _v([x, -104, x - 6, -126, x + 1, -122, x + 4, -104]), Color("e85c4a"))
			_poly(c, _v([-18, -46, -24, 0, -6, 0, 0, -42]), Color("5a4030"))
			_poly(c, _v([2, -42, 12, 0, 30, 0, 18, -46]), Color("5a4030"))
			_poly(c, _v([-24, -96, 20, -96, 18, -40, -20, -40]), base)
			_poly(c, _v([-22, -56, 19, -56, 19, -46, -21, -46]), Color("7a5136"))
			_dot(c, Vector2(0, -112), 16, Color("e0ac84"))
			_poly(c, _v([-24, -100, -20, -132, 0, -142, 20, -130, 20, -114, 6, -124, -8, -118, -10, -98]), dark)
			_dot(c, Vector2(8, -111), 2.5, INK)
			# 弓和拉弦
			c.draw_arc(Vector2(16, -76), 46, -1.25, 1.25, 24, INK, 9.0, true)
			c.draw_arc(Vector2(16, -76), 46, -1.25, 1.25, 24, Color("b07a44"), 6.0, true)
			var tip_up := Vector2(16, -76) + Vector2.from_angle(-1.25) * 46
			var tip_down := Vector2(16, -76) + Vector2.from_angle(1.25) * 46
			c.draw_polyline(PackedVector2Array([tip_up, Vector2(14, -82), tip_down]), Color("e8e4d8"), 1.5, true)
			c.draw_line(Vector2(14, -82), Vector2(70, -82), Color("c79a62"), 3.0, true)
			_poly(c, _v([68, -88, 82, -82, 68, -76]), Color("d9dee5"))
			_poly(c, _v([6, -92, 30, -86, 28, -76, 4, -80]), base)
		"wisp":
			_poly(c, _v([0, -132, 24, -116, 30, -80, 22, -38, 36, -14, 10, -28, 2, 0, -10, -30, -34, -12, -22, -46, -30, -80, -24, -116]), base)
			_poly(c, _v([0, -116, 14, -96, 10, -62, 0, -44, -10, -62, -14, -96]), light, false)
			for x in [-9, 9]:
				_dot(c, Vector2(x, -100), 5, Color.WHITE)
				c.draw_circle(Vector2(x, -100), 2, INK)
			_dot(c, Vector2(-44, -68), 8, light)
			_dot(c, Vector2(46, -82), 8, light)
		"beetle":
			for x in [-34, -6, 24]:
				_poly(c, _v([x, -30, x - 14, 0, x - 3, 0, x + 12, -30]), dark)
			_poly(c, _v([-52, -26, -46, -70, -18, -96, 24, -96, 50, -68, 56, -26]), base)
			c.draw_line(Vector2(4, -96), Vector2(8, -26), INK, 2.0, true)
			for p in [[-30, -84], [-4, -96], [24, -92]]:
				_poly(c, _v([p[0] - 8, p[1] + 4, p[0], p[1] - 24, p[0] + 9, p[1] + 2]), Color("d8f2ff"))
			_dot(c, Vector2(-54, -40), 18, dark)
			_poly(c, _v([-64, -52, -88, -74, -56, -58]), Color("d8f2ff"))
			_dot(c, Vector2(-60, -42), 4, eye)
		"lantern":
			c.draw_line(Vector2(0, -156), Vector2(0, -134), Color("9a9aa4"), 4.0, true)
			for x in [-18, 0, 18]:
				_poly(c, _v([x - 4, -26, x - 10, -4, x - 2, -12, x + 2, 0, x + 6, -26]), dark)
			_poly(c, _v([-30, -112, 30, -112, 40, -40, -40, -40]), Color("2c2438"))
			_poly(c, _v([0, -104, 18, -76, 14, -54, 0, -46, -14, -54, -18, -76]), Color("9cff8a"), false)
			_dot(c, Vector2(-7, -68), 4, INK)
			_dot(c, Vector2(7, -68), 4, INK)
			for x in [-20, 20]:
				c.draw_line(Vector2(x * 0.9, -112), Vector2(x * 1.2, -40), base, 5.0, true)
			_poly(c, _v([-38, -112, -20, -134, 20, -134, 38, -112]), base)
			_poly(c, _v([-46, -40, 46, -40, 30, -24, -30, -24]), base)
		"witch":
			_poly(c, _v([-24, -126, -64, -100, -42, -60, -30, -96]), dark)
			_poly(c, _v([24, -126, 64, -100, 42, -60, 30, -96]), dark)
			_poly(c, _v([-20, -122, 20, -122, 66, 0, -66, 0]), base)
			_poly(c, _v([-7, -116, 7, -116, 22, 0, -22, 0]), Color("d8f2ff"))
			_poly(c, _v([-38, -148, -18, -122, -4, -118, -22, -156]), Color("e9eef8"))
			_dot(c, Vector2(0, -138), 18, Color("cfe0f0"))
			_dot(c, Vector2(-7, -138), 3, Color("2a6fd0"))
			_dot(c, Vector2(7, -138), 3, Color("2a6fd0"))
			_poly(c, _v([-24, -150, -28, -186, -12, -164, 0, -196, 12, -164, 28, -186, 24, -150]), Color("9fdcff"))
			_poly(c, _v([-58, 0, -68, -132, -62, -133, -50, 0]), Color("7a8aa8"))
			_poly(c, _v([-66, -170, -54, -150, -66, -128, -78, -150]), Color("9fdcff"))
			for p in [[56, -150], [72, -116], [48, -176]]:
				_poly(c, _v([p[0], p[1] - 14, p[0] + 7, p[1], p[0], p[1] + 14, p[0] - 7, p[1]]), Color("d8f2ff"))
		"king":
			_dot(c, Vector2(0, -146), 44, Color("e8702a"))
			c.draw_circle(Vector2(7, -150), 37, Color("1a1024"))
			_poly(c, _v([-34, -116, 34, -116, 72, 0, 36, -10, 14, 0, -14, -10, -38, 0, -74, 0]), base)
			_poly(c, _v([-10, -108, 10, -108, 18, -20, -18, -20]), Color("1a1024"))
			_poly(c, _v([-62, -110, -28, -128, -22, -102, -52, -86]), Color("8a7a9a"))
			_poly(c, _v([62, -110, 28, -128, 22, -102, 52, -86]), Color("8a7a9a"))
			_dot(c, Vector2(0, -136), 20, Color("2a1a36"))
			for x in [-8, 8]:
				c.draw_circle(Vector2(x, -138), 4, Color("ff5a3c"))
			_poly(c, _v([-24, -152, -28, -184, -12, -166, 0, -190, 12, -166, 28, -184, 24, -152]), Color("d7a94b"))
			_poly(c, _v([-72, -14, -78, -176, -62, -192, -58, -170, -62, -14]), Color("b8aacb"))
			_poly(c, _v([-86, -54, -48, -54, -48, -44, -86, -44]), Color("d7a94b"))
			_dot(c, Vector2(0, -78), 8, Color("ff5a3c"))
		"mage":
			_poly(c, _v([-30, -92, -44, 0, 36, 0, 24, -92]), base)
			_poly(c, _v([-6, -90, -12, 0, 8, 0, 6, -90]), dark)
			_poly(c, _v([-24, -58, 20, -58, 21, -48, -25, -48]), Color("d7a94b"))
			_poly(c, _v([30, 0, 36, -118, 43, -118, 38, 0]), Color("6a4a32"))
			_dot(c, Vector2(40, -130), 12, Color("7de8ff"))
			c.draw_circle(Vector2(36, -134), 4, Color.WHITE)
			_poly(c, _v([14, -84, 40, -72, 36, -60, 10, -68]), base)
			_dot(c, Vector2(-2, -108), 16, Color("e8b98f"))
			_poly(c, _v([-32, -112, -10, -122, -20, -162, 8, -130, 14, -120, 30, -114, 26, -108, -28, -106]), dark)
			_poly(c, _v([-16, -122, 12, -122, 13, -115, -18, -115]), Color("d7a94b"), false)
			_dot(c, Vector2(7, -104), 2.5, INK)
			_poly(c, _v([-10, -97, 2, -74, 12, -96]), Color("d8d4e0"))
		"hero":
			_poly(c, _v([-30, -95, -55, -8, -5, -20, 0, -90]), Color("8c2f39"))
			_poly(c, _v([-22, -45, -26, 0, -8, 0, -4, -40]), dark)
			_poly(c, _v([4, -40, 8, 0, 26, 0, 22, -45]), dark)
			_poly(c, _v([-28, -95, 24, -95, 20, -40, -22, -40]), base)
			_dot(c, Vector2(-2, -112), 18, Color("e8b98f"))
			_poly(c, _v([-22, -114, -16, -136, 8, -140, 20, -122, 18, -110, -2, -120]), light)
			_dot(c, Vector2(7, -110), 2.5, INK)
			_poly(c, _v([-34, -92, -48, -150, -40, -154, -26, -96]), Color("cfd6dd"))
			_poly(c, _v([10, -88, 50, -92, 46, -48, 30, -28, 14, -48]), Color("3f6d9e"))
			_poly(c, _v([30, -78, 38, -64, 30, -46, 22, -64]), Color("e6c35c"))
		"beast":
			for x in [-40, -18, 16, 36]:
				_poly(c, _v([x, -40, x - 6, 0, x + 10, 0, x + 12, -40]), dark)
			_poly(c, _v([-55, -45, -40, -78, 20, -80, 48, -55, 30, -30, -40, -30]), base)
			_poly(c, _v([-55, -45, -86, -70, -70, -42]), dark)
			_poly(c, _v([-30, -76, -20, -102, -8, -79, 4, -105, 14, -79]), dark)
			_poly(c, _v([30, -76, 66, -82, 82, -52, 56, -36, 34, -46]), light)
			_poly(c, _v([48, -48, 52, -32, 58, -48, 64, -32, 70, -50]), Color.WHITE)
			_dot(c, Vector2(60, -65), 4, eye)
		"soldier":
			_poly(c, _v([-20, -45, -26, 0, -8, 0, -2, -42]), dark)
			_poly(c, _v([4, -42, 10, 0, 28, 0, 20, -45]), dark)
			_poly(c, _v([-28, -96, 26, -96, 20, -40, -22, -40]), base)
			_dot(c, Vector2(0, -112), 17, Color("c99a74"))
			_poly(c, _v([-20, -112, -12, -136, 14, -136, 20, -112, 6, -120, -8, -120]), Color("6b6f76"))
			_dot(c, Vector2(-7, -109), 2.5, INK)
			_poly(c, _v([-30, -70, -76, -112, -68, -118, -22, -80]), Color("aeb4bb"))
			_poly(c, _v([-38, -68, -20, -88, -16, -82, -34, -62]), Color("5a4030"))
			_poly(c, _v([-28, -60, 22, -60, 20, -50, -26, -50]), Color("5a4030"))
		"skeleton":
			for x in [-14, 10]:
				_poly(c, _v([x, -50, x - 4, 0, x + 6, 0, x + 8, -50]), base)
			_poly(c, _v([-4, -96, 6, -96, 6, -48, -4, -48]), base)
			for i in 3:
				var y := -90 + i * 13
				_poly(c, _v([-24, y, 26, y, 22, y + 6, -20, y + 6]), base)
			_dot(c, Vector2(0, -115), 19, base)
			_dot(c, Vector2(-8, -117), 5, INK)
			_dot(c, Vector2(8, -117), 5, INK)
			c.draw_circle(Vector2(-8, -117), 2, Color("7dffb0"))
			c.draw_circle(Vector2(8, -117), 2, Color("7dffb0"))
			_poly(c, _v([28, -30, 36, -124, 44, -116, 36, -30]), Color("8b7a68"))
		"bat":
			var wing := _v([-14, -80, -78, -118, -66, -86, -74, -60, -48, -72, -38, -50, -14, -62])
			_poly(c, wing, dark)
			_poly(c, wing.map(func(p): return Vector2(-p.x, p.y)), dark)
			_dot(c, Vector2(0, -72), 24, base)
			_poly(c, _v([-20, -86, -22, -112, -5, -95]), base)
			_poly(c, _v([20, -86, 22, -112, 5, -95]), base)
			_dot(c, Vector2(-9, -76), 4, eye)
			_dot(c, Vector2(9, -76), 4, eye)
			_poly(c, _v([-8, -60, -4, -48, 0, -57, 4, -48, 8, -60]), Color.WHITE)
		"mushroom":
			_poly(c, _v([-24, 0, -18, -75, 18, -75, 24, 0]), Color("d9cdb4"))
			_poly(c, _v([-62, -70, -46, -116, 0, -134, 46, -116, 62, -70, 0, -82]), base)
			for p in [Vector2(-30, -100), Vector2(6, -116), Vector2(34, -92)]:
				_dot(c, p, 7, light)
			_dot(c, Vector2(-9, -52), 4, INK)
			_dot(c, Vector2(9, -52), 4, INK)
		"brute":
			_poly(c, _v([-36, -50, -44, 0, -14, 0, -6, -46]), dark)
			_poly(c, _v([8, -46, 16, 0, 46, 0, 36, -50]), dark)
			_poly(c, _v([-58, -118, 58, -118, 32, -44, -32, -44]), base)
			_poly(c, _v([-70, -130, -36, -126, -44, -96, -72, -104]), Color("70757d"))
			_poly(c, _v([70, -130, 36, -126, 44, -96, 72, -104]), Color("70757d"))
			_dot(c, Vector2(0, -130), 22, light)
			_poly(c, _v([-22, -124, 22, -124, 16, -106, -16, -106]), Color("5b6068"))
			_dot(c, Vector2(-8, -136), 3.5, eye)
			_dot(c, Vector2(8, -136), 3.5, eye)
			_poly(c, _v([-64, -100, -88, -20, -76, -16, -54, -94]), Color("5a4030"))
			_poly(c, _v([-104, -34, -70, -18, -80, 4, -112, -12]), Color("70757d"))
		"golem":
			_poly(c, _v([-42, -46, -46, 0, -12, 0, -10, -46]), dark)
			_poly(c, _v([10, -46, 12, 0, 46, 0, 42, -46]), dark)
			_poly(c, _v([-50, -126, 46, -130, 54, -48, -48, -44]), base)
			_poly(c, _v([-78, -112, -50, -118, -52, -36, -80, -40]), dark)
			_poly(c, _v([78, -112, 50, -118, 52, -36, 80, -40]), dark)
			_poly(c, _v([-24, -156, 22, -158, 26, -126, -26, -124]), light)
			_poly(c, _v([-14, -146, 14, -146, 12, -139, -12, -139]), Color("7de8ff"), false)
			_poly(c, _v([0, -108, 14, -90, 0, -70, -14, -90]), Color("7de8ff"))
		"dragon":
			_poly(c, _v([-20, -110, -130, -200, -110, -140, -132, -120, -88, -112, -84, -82, -20, -70]), dark)
			_poly(c, _v([20, -110, 100, -205, 100, -148, 130, -136, 92, -116, 100, -86, 30, -72]), dark)
			_poly(c, _v([40, -40, 120, -26, 140, -58, 128, -8, 40, -6]), base)
			for x in [-46, 30]:
				_poly(c, _v([x, -44, x - 12, 0, x + 26, 0, x + 22, -44]), dark)
			_poly(c, _v([-50, -40, -44, -100, 0, -118, 46, -96, 52, -40, 0, -24]), base)
			_poly(c, _v([-24, -38, -20, -92, 0, -104, 20, -92, 24, -38]), Color("e89a4a"))
			_poly(c, _v([-40, -96, -70, -150, -46, -164, -14, -112]), base)
			_poly(c, _v([-30, -170, -76, -178, -116, -146, -106, -134, -70, -144, -40, -140]), light)
			_poly(c, _v([-48, -172, -30, -212, -34, -170]), Color("e8dcc0"))
			_poly(c, _v([-34, -166, -2, -194, -26, -154]), Color("e8dcc0"))
			_dot(c, Vector2(-66, -162), 5, eye)
			_poly(c, _v([-102, -138, -96, -124, -90, -136, -82, -128, -76, -142]), Color.WHITE)

## 卡牌与地图用的小图标，size 为半径。
static func icon(c: CanvasItem, kind: String, at: Vector2, size: float) -> void:
	var s := size
	var at_v := func(list: Array) -> Array: return _v(list).map(func(p): return at + p * s)
	match kind:
		"arrow", "pierce", "heavy", "volley":
			var head := Color({"arrow": "d9dee5", "pierce": "6ff6ff", "heavy": "ffb03c", "volley": "d8ffb0"}[kind])
			var shafts: Array = [0.0] if kind != "volley" else [-0.55, 0.0, 0.55]
			for dx in shafts:
				var o := at + Vector2(dx * s, absf(dx) * 0.3 * s)
				var turn := 0.0 if kind == "volley" else PI / 4
				var p := func(list: Array) -> Array: return _v(list).map(func(v): return o + v.rotated(turn) * s)
				var w := 0.2 if kind == "heavy" else 0.09
				_poly(c, p.call([-w, -0.5, w, -0.5, w, 0.75, -w, 0.75]), Color("c79a62"))
				_poly(c, p.call([0, -1.05, w + 0.22, -0.5, -w - 0.22, -0.5]), head)
				_poly(c, p.call([-w, 0.45, -w - 0.26, 0.95, -w, 0.8]), Color("e85c4a"))
				_poly(c, p.call([w, 0.45, w + 0.26, 0.95, w, 0.8]), Color("e85c4a"))
		"fire":
			_poly(c, at_v.call([0.1, -1, 0.3, -0.45, 0.55, -0.6, 0.75, 0.15, 0.6, 0.7, 0, 1, -0.6, 0.7, -0.75, 0.1, -0.4, -0.45, -0.25, -0.05]), Color("e2562a"), false)
			_poly(c, at_v.call([0.05, -0.3, 0.38, 0.35, 0.28, 0.75, 0, 0.88, -0.3, 0.72, -0.35, 0.35]), Color("ffd24d"), false)
		"frost":
			_poly(c, at_v.call([0, -1, 0.38, -0.3, 0.25, 0.55, 0, 1, -0.25, 0.55, -0.38, -0.3]), Color("8fd8ff"))
			_poly(c, at_v.call([-0.55, -0.35, -0.9, 0.2, -0.5, 0.7, -0.3, 0.15]), Color("5aa8e0"))
			_poly(c, at_v.call([0.55, -0.35, 0.9, 0.2, 0.5, 0.7, 0.3, 0.15]), Color("5aa8e0"))
			_poly(c, at_v.call([0, -0.65, 0.12, -0.2, 0, 0.4, -0.12, -0.2]), Color("e8fbff"), false)
		"attack":
			_poly(c, at_v.call([0.75, -1, 0.95, -0.8, -0.2, 0.45, -0.45, 0.2]), Color("d9dee5"))
			_poly(c, at_v.call([-0.75, 0.05, -0.55, -0.1, 0.1, 0.55, -0.05, 0.75]), Color("d7a94b"))
			_poly(c, at_v.call([-0.45, 0.3, -0.3, 0.45, -0.7, 0.9, -0.9, 0.7]), Color("7a5136"))
		"skill":
			_poly(c, at_v.call([-0.8, -0.8, 0, -1, 0.8, -0.8, 0.65, 0.3, 0, 1, -0.65, 0.3]), Color("4f80b5"))
			_poly(c, at_v.call([0, -0.55, 0.3, -0.05, 0, 0.55, -0.3, -0.05]), Color("e6c35c"))
		"power":
			_poly(c, at_v.call([0, -1, 0.35, -0.3, 0.55, -0.6, 0.8, 0.25, 0.45, 0.85, 0, 1, -0.45, 0.85, -0.8, 0.25, -0.45, -0.45, -0.25, -0.1]), Color("e8703a"))
			_poly(c, at_v.call([0, -0.1, 0.35, 0.45, 0, 0.85, -0.35, 0.45]), Color("ffd84d"), false)
		"status":
			_dot(c, at, s * 0.7, Color("6b5a75"))
			_dot(c, at + Vector2(-0.25, -0.15) * s, s * 0.15, Color("c9b6d6"))
			_dot(c, at + Vector2(0.25, 0.25) * s, s * 0.2, Color("c9b6d6"))

## 装备图标。kind: sword / staff / bow / helmet / hat / hood / armor / robe / shield / ring。
## size 为半径，tint 是品质颜色。
static func gear(c: CanvasItem, kind: String, at: Vector2, size: float, tint: Color) -> void:
	var at_v := func(list: Array) -> Array: return _v(list).map(func(p): return at + p * size)
	var gold := Color("d7a94b")
	var wood := Color("8a5f3c")
	match kind:
		"helmet":
			_poly(c, at_v.call([-0.12, -0.98, 0.12, -0.98, 0.2, -0.65, -0.2, -0.65]), gold)
			_poly(c, at_v.call([-0.75, 0.15, -0.68, -0.42, -0.35, -0.72, 0.35, -0.72, 0.68, -0.42, 0.75, 0.15, 0.55, 0.85, 0.2, 0.6, -0.2, 0.6, -0.55, 0.85]), tint)
			_poly(c, at_v.call([-0.55, -0.1, 0.55, -0.1, 0.5, 0.12, 0.1, 0.12, 0.08, 0.5, -0.08, 0.5, -0.1, 0.12, -0.5, 0.12]), Color("14121a"), false)
		"hat":
			_poly(c, at_v.call([-0.6, 0.45, -0.25, -0.35, 0.45, -0.95, 0.3, -0.3, 0.6, 0.45]), tint)
			_poly(c, at_v.call([-0.98, 0.55, -0.6, 0.4, 0.6, 0.4, 0.98, 0.55, 0.55, 0.78, -0.55, 0.78]), tint.darkened(0.25))
			_poly(c, at_v.call([-0.52, 0.18, 0.52, 0.18, 0.59, 0.42, -0.59, 0.42]), gold, false)
		"hood":
			_poly(c, at_v.call([0, -0.98, 0.65, -0.55, 0.85, 0.25, 0.75, 0.9, 0.35, 0.65, -0.35, 0.65, -0.75, 0.9, -0.85, 0.25, -0.65, -0.55]), tint)
			_poly(c, at_v.call([0, -0.55, 0.4, -0.2, 0.42, 0.35, 0, 0.6, -0.42, 0.35, -0.4, -0.2]), Color("14121a"), false)
			c.draw_line(at + Vector2(0.45, -0.6) * size, at + Vector2(0.95, -0.95) * size, Color("e85c4a"), 3.0, true)
		"shield":
			_poly(c, at_v.call([-0.85, -0.75, 0, -0.95, 0.85, -0.75, 0.72, 0.25, 0, 0.98, -0.72, 0.25]), tint)
			_poly(c, at_v.call([-0.55, -0.5, 0, -0.65, 0.55, -0.5, 0.46, 0.15, 0, 0.62, -0.46, 0.15]), tint.darkened(0.35), false)
			_poly(c, at_v.call([0, -0.4, 0.25, -0.05, 0, 0.35, -0.25, -0.05]), gold)
		"sword":
			_poly(c, at_v.call([0.95, -0.95, 0.85, -0.45, -0.1, 0.45, -0.45, 0.1, 0.45, -0.85]), tint.lightened(0.35))
			_poly(c, at_v.call([-0.75, -0.05, -0.55, -0.2, 0.2, 0.55, 0.05, 0.75]), gold)
			_poly(c, at_v.call([-0.45, 0.2, -0.2, 0.45, -0.6, 0.85, -0.85, 0.6]), wood)
			_dot(c, at + Vector2(-0.78, 0.78) * size, size * 0.17, gold)
		"bow":
			var center := at + Vector2(-0.35, 0.35) * size
			c.draw_arc(center, size * 1.05, -PI * 0.62, PI * 0.12, 24, INK, size * 0.26, true)
			c.draw_arc(center, size * 1.05, -PI * 0.62, PI * 0.12, 24, tint, size * 0.16, true)
			var a := center + Vector2.from_angle(-PI * 0.62) * size * 1.05
			var b := center + Vector2.from_angle(PI * 0.12) * size * 1.05
			c.draw_line(a, b, Color("e8e4d8"), 1.5, true)
			c.draw_line(at + Vector2(-0.8, 0.8) * size, at + Vector2(0.7, -0.7) * size, wood, size * 0.14, true)
			_poly(c, at_v.call([0.95, -0.95, 0.75, -0.45, 0.45, -0.75]), tint.lightened(0.35))
		"staff":
			_poly(c, at_v.call([-0.9, 0.75, -0.75, 0.9, 0.3, -0.15, 0.15, -0.3]), wood)
			c.draw_arc(at + Vector2(0.4, -0.45) * size, size * 0.52, 0.15, PI * 1.35, 20, gold, size * 0.14, true)
			_dot(c, at + Vector2(0.4, -0.45) * size, size * 0.34, tint)
			c.draw_circle(at + Vector2(0.3, -0.55) * size, size * 0.1, Color.WHITE)
		"armor":
			_poly(c, at_v.call([-0.55, -0.75, -0.25, -0.9, 0, -0.6, 0.25, -0.9, 0.55, -0.75, 0.6, 0.15, 0.42, 0.75, 0, 0.98, -0.42, 0.75, -0.6, 0.15]), tint)
			for side in [-1.0, 1.0]:  # 肩甲
				_poly(c, at_v.call([side * 0.98, -0.25, side * 0.95, -0.7, side * 0.65, -0.92, side * 0.35, -0.65, side * 0.55, -0.25]), tint.lightened(0.35))
			c.draw_line(at + Vector2(0, -0.6) * size, at + Vector2(0, 0.98) * size, INK, 2.0, true)
			c.draw_polyline(PackedVector2Array(at_v.call([-0.52, 0.3, 0, 0.52, 0.52, 0.3])), gold, 3.0, true)
		"robe":
			_poly(c, at_v.call([-0.3, -0.95, 0, -0.65, 0.3, -0.95, 0.95, -0.1, 0.65, 0.15, 0.4, -0.2, 0.75, 0.95, -0.75, 0.95, -0.4, -0.2, -0.65, 0.15, -0.95, -0.1]), tint)
			_poly(c, at_v.call([-0.5, 0.15, 0.5, 0.15, 0.53, 0.35, -0.53, 0.35]), gold, false)
			c.draw_line(at + Vector2(0, -0.65) * size, at + Vector2(0, 0.95) * size, INK, 2.0, true)
		"ring":
			var center := at + Vector2(0, 0.25) * size
			c.draw_arc(center, size * 0.58, 0, TAU, 32, INK, size * 0.34, true)
			c.draw_arc(center, size * 0.58, 0, TAU, 32, gold, size * 0.2, true)
			_poly(c, at_v.call([-0.22, -0.95, 0.22, -0.95, 0.46, -0.6, 0, -0.1, -0.46, -0.6]), tint)
			c.draw_line(at + Vector2(-0.2, -0.75) * size, at + Vector2(0.05, -0.75) * size, Color.WHITE, 2.0, true)

const SKIES := [
	{"top": "1b2036", "bottom": "4a3346", "far": "2a2740", "ground": "211c2a", "line": "5b4a5e"},
	{"top": "14233f", "bottom": "5c85a8", "far": "35506e", "ground": "26384e", "line": "bcd8ea"},
	{"top": "0c0716", "bottom": "4a1f4f", "far": "25143a", "ground": "170f22", "line": "7a3f7e"},
]

## theme: 章节序号，决定天色和远景。
static func backdrop(c: CanvasItem, size: Vector2, theme := 0) -> void:
	var sky: Dictionary = SKIES[theme]
	var top := Color(sky.top)
	var bottom := Color(sky.bottom)
	c.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
		PackedColorArray([top, top, bottom, bottom]))
	var moon := Vector2(size.x * 0.78, 120)
	if theme == 2:  # 蚀月
		c.draw_circle(moon, 58, Color("e8702a", 0.9))
		c.draw_circle(moon + Vector2(8, -5), 52, top)
	else:
		c.draw_circle(moon, 46, Color("f2e3c4" if theme == 0 else "e8f4ff", 0.85))
	var far: Array = [Vector2(0, 470)]
	var xs := [0, 120, 260, 380, 520, 640, 790, 900, 1050, 1170, 1280]
	var ys := [330, 230, 320, 190, 300, 260, 340, 210, 310, 240, 320]
	for i in xs.size():
		far.append(Vector2(xs[i], ys[i]))
	far.append(Vector2(size.x, 470))
	c.draw_colored_polygon(PackedVector2Array(far), Color(sky.far))
	match theme:
		0:  # 远处的要塞剪影
			var keep := Color("1d1b2c")
			for r in [Rect2(560, 280, 160, 110), Rect2(540, 240, 40, 150), Rect2(700, 225, 40, 165), Rect2(620, 250, 40, 60)]:
				c.draw_rect(r, keep)
				for i in 3:
					c.draw_rect(Rect2(r.position.x + i * r.size.x / 2.5, r.position.y - 10, r.size.x / 5, 10), keep)
		1:  # 雪峰、松林和飘雪
			for i in [1, 3, 7, 9]:
				var peak := Vector2(xs[i], ys[i])
				c.draw_colored_polygon(PackedVector2Array([peak, peak + Vector2(40, 36), peak + Vector2(8, 28), peak + Vector2(-12, 40), peak + Vector2(-38, 36)]), Color("dcecf8", 0.8))
			for i in 16:
				var x := 30.0 + i * 82 + (i % 3) * 14
				var h := 50.0 + (i * 37 % 40)
				c.draw_colored_polygon(PackedVector2Array([Vector2(x, 388 - h), Vector2(x + h * 0.28, 388), Vector2(x - h * 0.28, 388)]), Color("1a2c42"))
			for i in 70:
				var flake := Vector2(fposmod(sin(i * 12.9898) * 43758.5453, 1280.0), 55.0 + fposmod(sin(i * 78.233) * 24634.6345, 325.0))
				c.draw_circle(flake, 1.0 + i % 3 * 0.7, Color(1, 1, 1, 0.55))
		2:  # 断柱和浮石
			var stone := Color("150b22")
			for r in [Rect2(470, 210, 34, 180), Rect2(560, 270, 34, 120), Rect2(690, 240, 34, 150), Rect2(780, 190, 34, 200)]:
				c.draw_rect(r, stone)
				c.draw_rect(Rect2(r.position.x - 8, r.position.y - 10, r.size.x + 16, 10), stone)
			for p in [Vector2(200, 150), Vector2(420, 110), Vector2(860, 170), Vector2(1140, 210)]:
				c.draw_colored_polygon(PackedVector2Array([p, p + Vector2(34, -8), p + Vector2(58, 6), p + Vector2(30, 34), p + Vector2(10, 22)]), stone)
	c.draw_rect(Rect2(0, 385, size.x, size.y - 385), Color(sky.ground))
	c.draw_line(Vector2(0, 385), Vector2(size.x, 385), Color(sky.line), 3)
