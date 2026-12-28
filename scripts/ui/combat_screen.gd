extends Control

signal finished(result: String)
signal view_pile(title: String, cards: Array)
signal changed
signal hp_shown(value: int)
signal sfx(sound: String)

const Fx = preload("res://scripts/ui/fx.gd")
const Arrow = preload("res://scripts/ui/arrow.gd")
const ARROW_FLIGHT := 0.24
# 双方尽量靠两侧站，让箭矢和法术有足够的飞行距离
const HERO_POS := Vector2(10, 140)
const ENEMY_RIGHT_X := 1040
const ENEMY_SPACING := 200
const ARROW_HIT_SOUND := {"arrow": "arrow_hit", "volley": "arrow_hit", "pierce": "pierce_hit", "heavy": "heavy_arrow"}
const Data = preload("res://scripts/core/data.gd")
const Combat = preload("res://scripts/core/combat.gd")
const Art = preload("res://scripts/ui/art.gd")
const UI = preload("res://scripts/ui/ui.gd")
const CardView = preload("res://scripts/ui/card_view.gd")
const UnitView = preload("res://scripts/ui/unit_view.gd")

var combat
var selected := -1
var _layer: Control
var _views := {}  # 单位 uid -> UnitView
var _card_views: Array = []
var _done := false
var _anim: Tween
var enemy_animating := false  # 敌方回合动画中，任何操作只用于跳过
var _deal_pending := true
var _anim_length := 0.0
var _beamed := false  # 本次行动已用光束表现，不再发射法术弹

func setup(p_combat) -> void:
	combat = p_combat
	set_anchors_preset(PRESET_FULL_RECT)

func _ready() -> void:
	refresh()

func _draw() -> void:
	Art.backdrop(self, size, combat.run.act)

func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed:
		return
	if enemy_animating:
		skip_animation()
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		_select(-1)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	if event.keycode == KEY_E:
		end_turn()
	elif event.keycode == KEY_ESCAPE:
		_select(-1)
	elif event.keycode >= KEY_1 and event.keycode <= KEY_9:
		click_card(event.keycode - KEY_1)

func refresh() -> void:
	if _layer:
		remove_child(_layer)
		_layer.queue_free()
	_layer = Control.new()
	_layer.set_anchors_preset(PRESET_FULL_RECT)
	_layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_layer)

	_views.clear()
	var hero: Dictionary = Data.HEROES[combat.run.hero]
	_add_unit(combat.player, hero.art, Color(hero.color), HERO_POS)
	var count: int = combat.enemies.size()
	for i in count:
		var e: Dictionary = combat.enemies[i]
		var x := ENEMY_RIGHT_X - (count - 1 - i) * ENEMY_SPACING
		# 刚被击杀的敌人还要出现一次，用来播放倒下动画
		if e.hp <= 0 and not combat.events.any(func(ev): return ev.target.uid == e.uid):
			continue
		var view := _add_unit(e, e.art, Color(e.color), Vector2(x, 100 if e.art in Art.BIG else 140), e)
		view.chosen.connect(click_enemy.bind(e))

	_card_views.clear()
	for i in combat.hand.size():
		_add_card(i)

	UI.label(_layer, "能量\n%d / %d" % [combat.energy, combat.max_energy], Rect2(24, 530, 100, 72), 24, Color("ffd58a"))
	var gear: Array[String] = []
	for entry in [["atk", "攻"], ["def", "防"], ["regen", "回复"]]:
		if combat.player[entry[0]] > 0:
			gear.append("%s +%d" % [entry[1], combat.player[entry[0]]])
	if not gear.is_empty():
		UI.label(_layer, "属性  " + "  ".join(gear), Rect2(0, 434, 240, 24), 15, Color("9ee6c0"))
	if combat.run.hero == "warrior":
		var rage := UI.label(_layer, "怒气\n%d / %d" % [combat.rage, Combat.MAX_RAGE], Rect2(24, 450, 100, 72), 20, Color("ff8a70"))
		rage.tooltip_text = "每次被敌人攻击命中获得 1 点怒气。部分卡牌需要消耗怒气。"
		rage.mouse_filter = MOUSE_FILTER_STOP
	UI.button(_layer, "抽牌堆 %d" % combat.draw_pile.size(), Rect2(20, 660, 120, 40),
		func(): view_pile.emit("抽牌堆（顺序已打乱显示）", _sorted(combat.draw_pile)), 15)
	UI.button(_layer, "弃牌堆 %d" % combat.discard_pile.size(), Rect2(1140, 660, 120, 40),
		func(): view_pile.emit("弃牌堆", combat.discard_pile), 15)
	if not combat.exhaust_pile.is_empty():
		UI.button(_layer, "已消耗 %d" % combat.exhaust_pile.size(), Rect2(1140, 612, 120, 40),
			func(): view_pile.emit("已消耗", combat.exhaust_pile), 15)
	UI.button(_layer, "结束回合 (E)", Rect2(1120, 500, 140, 56), end_turn, 19)
	UI.label(_layer, "第 %d 回合" % combat.turn, Rect2(1120, 462, 140, 28), 16)
	if selected >= 0:
		UI.label(_layer, "点击一个敌人作为目标（右键取消）", Rect2(390, 62, 500, 28), 18, Color("ffe27a"))
	changed.emit()
	_play_events()

func _sorted(cards: Array) -> Array:
	var out := cards.duplicate()
	out.sort_custom(func(a, b): return a.id < b.id)
	return out

func _add_unit(unit: Dictionary, art: String, color: Color, at: Vector2, enemy = null) -> Control:
	var view := UnitView.new()
	view.unit = unit
	view.art = art
	view.color = color
	view.position = at
	if enemy != null:
		var intent := _intent(enemy)
		view.intent_text = intent[0]
		view.intent_tip = intent[1]
		view.highlight = selected >= 0 and unit.hp > 0
	_views[unit.uid] = view
	_layer.add_child(view)
	return view

func _intent(e: Dictionary) -> Array:
	if e.control != "":
		var control: String = Data.CONTROLS[e.control].name
		return [control, "%s中，本回合不能行动，原来的招式顺延。" % control]
	var short: Array[String] = []
	var long: Array[String] = []
	for act in combat.current_move(e):
		match act[0]:
			"atk":
				var dmg: int = combat.damage_to(act[1], e, combat.player)
				var times: int = act[2] if act.size() > 2 else 1
				short.append("攻 %d%s" % [dmg, "×%d" % times if times > 1 else ""])
				long.append("攻击 %d 点，%d 次" % [dmg, times])
			"block":
				short.append("防")
				long.append("获得 %d 格挡" % act[1])
			"str":
				short.append("强化")
				long.append("力量 +%d" % act[1])
			"vuln", "weak":
				short.append("诅咒")
				long.append("让你%s %d 回合" % ["易伤" if act[0] == "vuln" else "虚弱", act[1]])
			"card":
				short.append("干扰")
				long.append("向你的弃牌堆塞入 %d 张%s" % [act[2], Data.CARDS[act[1]].name])
	return [" + ".join(short), "，".join(long) + "。"]

func _add_card(i: int) -> void:
	var view := CardView.create(combat.hand[i], func(n): return combat.attack_value(n, combat.player))
	var n: int = combat.hand.size()
	var step := minf(156.0, 940.0 / maxi(n, 1))
	view.position = Vector2(640 - (step * (n - 1) + CardView.SIZE.x) / 2 + step * i, 486)
	view.playable = combat.can_play(i)
	view.selected = i == selected
	view.lift = 8.0
	if view.selected:
		view.position.y -= 30
	view.chosen.connect(click_card.bind(i))
	_layer.add_child(view)
	_card_views.append(view)

func click_card(i: int) -> void:
	if enemy_animating:
		skip_animation()
		return
	if _done or not combat.can_play(i):
		return
	var def := Data.card(combat.hand[i])
	if not Combat.needs_target(def):
		_play(i, {})
	elif combat.alive_enemies().size() == 1:
		_play(i, combat.alive_enemies()[0])
	else:
		_select(-1 if selected == i else i)

func click_enemy(e: Dictionary) -> void:
	if enemy_animating:
		skip_animation()
	elif selected >= 0 and not _done and e.hp > 0:
		_play(selected, e)

func _select(i: int) -> void:
	selected = i
	refresh()

func _play(i: int, target: Dictionary) -> void:
	selected = -1
	var inst: Dictionary = combat.hand[i]
	var from: Vector2 = _card_views[i].position
	var to := Vector2(565, 190)
	if not target.is_empty() and Combat.needs_target(Data.card(inst)):
		to = _views[target.uid].position + Vector2(35, 20)
	if not combat.play_card(i, target):
		return
	sfx.emit("card")
	_after_action()
	_fly_card(inst, from, to)

func end_turn() -> void:
	if enemy_animating:
		skip_animation()
		return
	if _done:
		return
	selected = -1
	sfx.emit("turn")
	combat.end_turn()
	enemy_animating = true
	_deal_pending = true
	_banner("敌方回合")
	_after_action()

func _after_action() -> void:
	refresh()
	if combat.result != "" and not _done:
		_done = true
		var t := create_tween()
		t.tween_interval(_anim_length + 0.8)
		t.tween_callback(func(): finished.emit(combat.result))

func skip_animation() -> void:
	if _anim:
		_anim.kill()
	_finish_playback()

## 按 group 依次播放本次行动产生的事件。动画绑定在 _layer 上，界面重建时自动中止。
func _play_events() -> void:
	var groups: Array = []
	for ev in combat.events:
		if groups.is_empty() or groups.back()[0].group != ev.group:
			groups.append([])
		groups.back().append(ev)

	# 先让血条回到行动之前的数值
	var rewound := {}
	for ev in combat.events:
		var uid: int = ev.target.uid
		if _views.has(uid) and not rewound.has(uid):
			rewound[uid] = true
			_views[uid].set_shown(ev.hp_before, ev.block_before)
			if uid == combat.player.uid:
				hp_shown.emit(ev.hp_before)
	_beamed = combat.events.any(func(ev): return ev.kind == "cast")
	combat.events.clear()

	_anim_length = 0.0
	if groups.is_empty():
		_finish_playback()
		return
	if enemy_animating or _deal_pending:  # 开场回血动画期间也先不发牌
		_set_turn_controls_visible(false)
	var step := 0.4 if enemy_animating else 0.17
	_anim = _layer.create_tween()
	for group in groups:
		# 箭要飞到了才算命中
		var lead := ARROW_FLIGHT if group.any(_is_arrow) else 0.09
		_anim.tween_callback(_wind_up.bind(group))
		_anim.tween_interval(lead)
		_anim_length += lead
		if group[0].kind == "cast":
			continue  # 光束还在飞，命中效果由后面的分组播放
		var rest := maxf(step - lead, 0.05)
		_anim.tween_callback(_impact.bind(group))
		_anim.tween_interval(rest)
		_anim_length += rest
	_anim.tween_callback(_finish_playback)

func _is_arrow(ev: Dictionary) -> bool:
	return ev.source == combat.player.uid and ev.kind in ["hit", "blocked"] and ARROW_HIT_SOUND.has(ev.element)

func _set_turn_controls_visible(on: bool) -> void:
	for view in _card_views:
		view.visible = on
	for view in _views.values():
		if view.intent_label:
			view.intent_label.visible = on

func _wind_up(group: Array) -> void:
	var moved := {}
	var is_mage: bool = combat.run.hero == "mage"
	for ev in group:
		var source: int = ev.source
		if not _views.has(source) or source == ev.target.uid:
			continue
		var attack: bool = ev.kind in ["hit", "blocked"]
		var from_mage: bool = source == combat.player.uid and is_mage
		if _is_arrow(ev):
			if _views.has(ev.target.uid):
				_shoot(_views[source], _views[ev.target.uid], ev.element)
			if not moved.has(source):
				moved[source] = true
				_views[source].hop()
				sfx.emit("volley" if ev.element == "volley" else "bow")
			continue
		if ev.kind == "cast":
			var beam_tint := Color("3fb4ff") if ev.element == "frost" else Color("ff3b30")
			Fx.beam(self, _views[source].position + Vector2(148, 92), _views[ev.target.uid].position + Vector2(110, 130), beam_tint)
			_views[source].hop()
			sfx.emit("swing")
			continue
		if from_mage and attack and _beamed:
			continue
		# 法师不冲上去，群体法术向每个目标发射法术弹
		if attack and from_mage and _views.has(ev.target.uid):
			var tint := Color("8fd8ff") if ev.element == "frost" else Color("ff8a2c")
			Fx.bolt(self, _views[source].position + Vector2(148, 92), _views[ev.target.uid].position + Vector2(110, 130), tint, 0.09)
		if moved.has(source):
			continue
		moved[source] = true
		if attack and not from_mage:
			_views[source].lunge(1.0 if source == combat.player.uid else -1.0)
			sfx.emit("swing")
		else:
			_views[source].hop()
			if attack:
				sfx.emit("swing")

## 箭雨从天而降，其余从弓上射出。
func _shoot(archer: Control, target: Control, style: String) -> void:
	var to: Vector2 = target.position + Vector2(110, 130)
	if style == "volley":
		for i in 4:
			var spot := to + Vector2(randf_range(-40, 40), randf_range(-25, 45))
			Arrow.shoot(self, spot + Vector2(-150 + i * 8, -330), spot, style, ARROW_FLIGHT - 0.03, i * 0.02)
		return
	var from: Vector2 = archer.position + Vector2(146, 124)
	Arrow.shoot(self, from, to + Vector2(randf_range(-8, 8), randf_range(-14, 14)), style, ARROW_FLIGHT)

func _impact(group: Array) -> void:
	var sounds := {}
	var stacked := {}
	for ev in group:
		var uid: int = ev.target.uid
		if not _views.has(uid):
			continue
		var view = _views[uid]
		var is_player: bool = uid == combat.player.uid
		var at: Vector2 = view.position + Vector2(110, 130)
		var away := -1.0 if is_player else 1.0
		var text_size := 28
		view.set_shown(ev.hp, ev.block)
		match ev.kind:
			"hit":
				var heavy: bool = ev.amount >= 12
				text_size = mini(52, 26 + ev.amount)
				view.recoil(away, clampf(8.0 + ev.amount, 10, 34))
				view.flash(Color(2.2, 0.7, 0.6))
				match ev.element:
					"fire":
						Fx.spawn(self, "fire", at, Color("ff6a2c"))
						sounds["fire"] = true
					"frost":
						Fx.spawn(self, "ice", at, Color("bfefff"))
						sounds["ice"] = true
					"arrow", "volley":
						Fx.spawn(self, "spark", at, Color("ffe9b0"))
					"pierce":
						Fx.spawn(self, "spark", at, Color("6ff6ff"))
						Fx.spawn(self, "slash", at, Color("b8fbff"))
					"heavy":
						Fx.spawn(self, "spark", at, Color("ffb03c"))
						Fx.spawn(self, "shield", at, Color("ffd27a"))
						_shake(12)
					_:
						Fx.spawn(self, "slash", at, Color("fff3d0"))
						Fx.spawn(self, "spark", at, Color("ffb35c"))
				if not is_player and ARROW_HIT_SOUND.has(ev.element):
					sounds[ARROW_HIT_SOUND[ev.element]] = true
				else:
					sounds["heavy" if heavy else ("hurt" if is_player else "hit")] = true
				if heavy or is_player:
					_shake(clampf(ev.amount * 0.7, 4, 16))
				if is_player:
					_red_flash()
				if ev.hp <= 0 and not is_player:
					view.die()
					sounds["die"] = true
			"burn":
				text_size = mini(46, 26 + ev.amount)
				view.flash(Color(2.0, 1.1, 0.5))
				view.recoil(away, 8)
				Fx.spawn(self, "fire", at, Color("ff6a2c"))
				sounds["fire"] = true
				if ev.hp <= 0:
					view.die()
					sounds["die"] = true
			"ignite":
				text_size = 22
				Fx.spawn(self, "fire", at + Vector2(0, 40), Color("ff8a2c"))
				sounds["fire"] = true
			"mark":
				text_size = 22
				Fx.spawn(self, "reticle", at, Color("ff6a5a"))
				sounds["mark"] = true
			"controlled":
				match ev.target.control if ev.target.control != "" else ev.text.left(2):
					"freeze", "冰冻":
						view.flash(Color(0.7, 1.4, 2.0))
						Fx.spawn(self, "ice", at, Color("bfefff"))
						sounds["ice"] = true
					"stun", "眩晕":
						view.flash(Color(1.9, 1.7, 0.7))
						view.recoil(away, 14)
						Fx.spawn(self, "buff", at, Color("ffe27a"))
						Fx.spawn(self, "shield", at, Color("ffe27a"))
						sounds["block"] = true
					_:
						view.flash(Color(1.0, 1.8, 0.8))
						Fx.spawn(self, "curse", at, Color("9ee07a"))
						sounds["bow"] = true
			"blocked":
				view.recoil(away, 7)
				Fx.spawn(self, "shield", at, Color("9ecbff"))
				sounds["block"] = true
			"block":
				Fx.spawn(self, "shield", at, Color("9ecbff"))
				sounds["shield"] = true
			"heal":
				view.flash(Color(0.8, 1.8, 0.8))
				Fx.spawn(self, "heal", at, Color("8dff8d"))
				sounds["heal"] = true
			"buff":
				view.hop()
				Fx.spawn(self, "buff", at, Color("ffb347"))
				sounds["buff"] = true
			"debuff":
				view.flash(Color(1.5, 0.8, 1.8))
				Fx.spawn(self, "curse", at, Color("d79bff"))
				sounds["debuff"] = true
		if is_player:
			hp_shown.emit(ev.hp)
		var k: int = stacked.get(uid, 0)
		stacked[uid] = k + 1
		_float_text(ev.text, at + Vector2(-90, -70 + k * 30), text_size, Color(ev.color))
	for sound in sounds:
		sfx.emit(sound)

func _finish_playback() -> void:
	var was_enemy := enemy_animating
	enemy_animating = false
	for view in _views.values():
		view.set_shown(view.unit.hp, view.unit.block)
		if view.unit.hp <= 0 and view.unit.uid != combat.player.uid and was_enemy:
			view.hide()
	hp_shown.emit(combat.player.hp)
	_set_turn_controls_visible(true)
	if _deal_pending and combat.result == "":
		_deal_pending = false
		_deal_cards()
		if was_enemy:
			_banner("你的回合")

func _deal_cards() -> void:
	for i in _card_views.size():
		var view = _card_views[i]
		var home: Vector2 = view.position
		view.position = Vector2(30, 640)
		view.modulate.a = 0.0
		view.mouse_filter = MOUSE_FILTER_IGNORE  # 飞行途中悬停会记错归位点
		var t: Tween = view.create_tween()
		t.tween_interval(i * 0.05)
		t.tween_callback(sfx.emit.bind("card"))
		t.tween_property(view, "position", home, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(view, "modulate:a", 1.0, 0.15)
		t.tween_callback(func(): view.mouse_filter = MOUSE_FILTER_STOP)

func _fly_card(inst: Dictionary, from: Vector2, to: Vector2) -> void:
	var ghost := CardView.create(inst)
	ghost.position = from
	ghost.mouse_filter = MOUSE_FILTER_IGNORE
	ghost.z_index = 9
	add_child(ghost)
	var t := ghost.create_tween()
	t.tween_property(ghost, "position", to, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(ghost, "scale", Vector2(0.45, 0.45), 0.2)
	t.parallel().tween_property(ghost, "modulate:a", 0.0, 0.2).set_ease(Tween.EASE_IN)
	t.tween_callback(ghost.queue_free)

func _float_text(text: String, at: Vector2, text_size: int, color: Color) -> void:
	var l := UI.label(self, text, Rect2(at, Vector2(180, 40)), text_size, color)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.z_index = 10
	l.pivot_offset = l.size / 2
	l.scale = Vector2(1.7, 1.7)
	var t := l.create_tween()
	t.tween_property(l, "scale", Vector2.ONE, 0.12)
	t.tween_property(l, "position:y", at.y - 55, 0.65)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.65).set_ease(Tween.EASE_IN)
	t.tween_callback(l.queue_free)

func _shake(strength: float) -> void:
	var layer := _layer
	var t := layer.create_tween()
	for i in 5:
		var fade := 1.0 - i / 5.0
		t.tween_property(layer, "position", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * fade, 0.035)
	t.tween_property(layer, "position", Vector2.ZERO, 0.035)

func _red_flash() -> void:
	var r := ColorRect.new()
	r.color = Color(0.8, 0.05, 0.05, 0.22)
	r.size = size
	r.mouse_filter = MOUSE_FILTER_IGNORE
	r.z_index = 7
	add_child(r)
	var t := r.create_tween()
	t.tween_property(r, "color:a", 0.0, 0.3)
	t.tween_callback(r.queue_free)

func _banner(text: String) -> void:
	var l := UI.label(self, text, Rect2(340, 100, 600, 60), 40, Color("f0d488"))
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.z_index = 11
	l.modulate.a = 0.0
	var t := l.create_tween()
	t.tween_property(l, "modulate:a", 1.0, 0.12)
	t.tween_interval(0.45)
	t.tween_property(l, "modulate:a", 0.0, 0.25)
	t.tween_callback(l.queue_free)
