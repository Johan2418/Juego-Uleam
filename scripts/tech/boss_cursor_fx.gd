extends RefCounted
## Pieces of the CURSOR boss (scripts/tech/boss_cursor.gd): the ghost-text trail of ghost_tab (records the
## target's path, "Tab" flash, detonates 1 s later), the red/green diff lanes of diff_sweep (red hurts, green
## only shoves), the mini agents of AGENT MODE, and the finale's giant diff ("- cursor" / "+ jugador" /
## "Accept all"). Hazards hurt through CoopBoss.hurt_to -> boss.hurt_player. No class_name.

const Spr := preload("res://scripts/combat/boss_sprites.gd")
const CoopBoss := preload("res://scripts/combat/coop_boss.gd")
const GameFeel := preload("res://scripts/combat/game_feel.gd")
const St := preload("res://scripts/ui/ui_style.gd")
const RED := Color("e5484d")
const GREEN := Color("30a46c")
const GHOST := Color(0.82, 0.84, 0.9)


## ghost_tab: ghost text follows the target's recent path; "Tab"; it detonates along the trail.
class GhostTrail extends Node2D:
	var boss: Node
	var target: Node2D
	var record := 1.5
	var fuse := 1.0
	var every := 0.1
	var radius := 34.0
	var small := false
	## "record" -> "fuse" -> "boom" (bots read it) and the recorded points.
	var stage := "record"
	var points: Array = []
	var _t := 0.0
	var _next := 0.0
	var _hit: Dictionary = {}
	var _tex: Texture2D
	var _burst: Texture2D

	func _ready() -> void:
		add_to_group("cursor_trail")
		z_index = 3
		global_position = Vector2.ZERO
		_tex = Spr.tex("boss_cursor_ghost_tab")
		_burst = Spr.tex("boss_cursor_ghost_burst")

	func _physics_process(delta: float) -> void:
		_t += delta
		if boss == null or not is_instance_valid(boss):
			queue_free()
			return
		match stage:
			"record":
				if _t >= _next and target and is_instance_valid(target):
					_next = _t + every
					points.append(target.global_position)
				if _t >= record:
					stage = "fuse"
					_t = 0.0
			"fuse":
				if _t >= fuse:
					stage = "boom"
					_t = 0.0
					_boom()
			"boom":
				if _t >= 0.35:
					queue_free()
					return
		queue_redraw()

	func _boom() -> void:
		for p in CoopBoss.targets(get_tree()):
			var pp: Vector2 = (p as Node2D).global_position
			for q in points:
				if pp.distance_to(q) < radius:
					if not _hit.has(p):
						_hit[p] = true
						CoopBoss.hurt_to(boss, p, 1, q)
					break
		if boss.has_method("screen_shake") and not small:
			boss.call("screen_shake", 3.0, 0.15)

	func _draw() -> void:
		var sc := 0.7 if small else 1.0
		match stage:
			"record":
				for i in points.size():
					var a := 0.35 + 0.4 * float(i) / maxf(1.0, points.size())
					if _tex:
						Spr.draw_centered(self, _tex, points[i], false, sc, Color(1, 1, 1, a))
			"fuse":
				var flash := _t < 0.25
				var pulse := 0.5 + 0.5 * sin(_t * 26.0)
				for q in points:
					if _tex:
						Spr.draw_centered(self, _tex, q, false, sc * (1.0 + 0.1 * pulse), Color(1, 1, 1, 0.9) if flash else Color(1.0, 0.85 + 0.15 * pulse, 0.85, 0.85))
					draw_circle(q, radius * 0.9, Color(1, 0.4, 0.35, 0.10 + 0.12 * pulse))
				if points.size() > 0 and _t < 0.6:
					var head: Vector2 = points[points.size() - 1]
					var box := Rect2(head + Vector2(-30, -62), Vector2(60, 28))
					draw_rect(box, Color(0.1, 0.1, 0.14, 0.9))
					draw_rect(box, Color(1, 1, 1, 0.9), false, 2.0)
					St.title(self, head + Vector2(0, -41), "Tab ⇥", 15, Color.WHITE, Color(0.05, 0.05, 0.08), HORIZONTAL_ALIGNMENT_CENTER, 80, 0.0)
			"boom":
				var k := _t / 0.35
				for q in points:
					if _burst:
						Spr.draw_centered(self, _burst, q, false, sc * (0.8 + 1.2 * k), Color(1, 1, 1, 1.0 - k))


## diff_sweep: lanes flash (red "-" / green "+"), then diff bars race along them. Each lane leaves a gap.
## Red lanes hurt; green lanes hurt nothing and only shove you along.
class DiffSweep extends Node2D:
	var boss: Node
	var arena: Rect2
	var lanes: Array = []        ## [y, red: bool, gap_x, dir (+1/-1)]
	var warn := 0.85
	var speed := 820.0
	var train := 560.0
	var gap := 140.0
	var height := 50.0
	var _t := 0.0
	var _hit: Dictionary = {}
	var _red: Texture2D
	var _green: Texture2D

	func _ready() -> void:
		add_to_group("cursor_diff")
		z_index = 4
		global_position = Vector2.ZERO
		_red = Spr.tex("boss_cursor_diff_remove")
		_green = Spr.tex("boss_cursor_diff_add")

	func head_x(l: Array) -> float:
		var dir: float = l[3]
		var start := arena.position.x - 60.0 if dir > 0 else arena.end.x + 60.0
		return start + dir * speed * maxf(0.0, _t - warn)

	func covers(l: Array, x: float) -> bool:
		var dir: float = l[3]
		var h := head_x(l)
		var tail := h - dir * train
		var lo := minf(h, tail)
		var hi := maxf(h, tail)
		return x >= lo and x <= hi and absf(x - float(l[2])) > gap * 0.5

	func _physics_process(delta: float) -> void:
		_t += delta
		if boss == null or not is_instance_valid(boss):
			queue_free()
			return
		if _t >= warn:
			for li in lanes.size():
				var l: Array = lanes[li]
				for p in CoopBoss.targets(get_tree()):
					var key := "%d:%d" % [li, p.get_instance_id()]
					if _hit.has(key):
						continue
					var pp: Vector2 = (p as Node2D).global_position
					if absf(pp.y - float(l[0])) < height * 0.5 + 6.0 and covers(l, pp.x):
						_hit[key] = true
						if bool(l[1]):
							CoopBoss.hurt_to(boss, p, 1, Vector2(head_x(l), float(l[0])))
						else:
							_shove(p as Node2D, float(l[3]))
			if _t > warn + (arena.size.x + train + 200.0) / speed:
				queue_free()
				return
		queue_redraw()

	## Green: no damage, a short push along the lane.
	func _shove(p: Node2D, dir: float) -> void:
		var to := p.global_position + Vector2(dir * 110.0, 0)
		to.x = clampf(to.x, arena.position.x + 20.0, arena.end.x - 20.0)
		p.create_tween().tween_property(p, "global_position", to, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	func _draw() -> void:
		for l in lanes:
			var y: float = l[0]
			var red: bool = l[1]
			var col := RED if red else GREEN
			var lane := Rect2(arena.position.x, y - height * 0.5, arena.size.x, height)
			var gx: float = l[2]
			if _t < warn:
				var pulse := 0.5 + 0.5 * sin(_t * 22.0)
				draw_rect(lane, Color(col, 0.16 + 0.14 * pulse))
				draw_rect(lane, Color(col.darkened(0.3), 0.6), false, 2.0)
				# the gap: a clear window with white brackets
				var g := Rect2(gx - gap * 0.5, lane.position.y, gap, height)
				draw_rect(g, Color(0.05, 0.06, 0.1, 0.55))
				draw_rect(g, Color(1, 1, 1, 0.7 + 0.3 * pulse), false, 2.0)
				St.title(self, Vector2(lane.position.x + 30.0, y + 10.0), "-" if red else "+", 26, col.lightened(0.3), Color(0.05, 0.05, 0.08), HORIZONTAL_ALIGNMENT_CENTER, 40, 0.0)
				continue
			var dir: float = l[3]
			var h := head_x(l)
			var tex := _red if red else _green
			var w := float(tex.get_width()) if tex else 110.0
			var x := h
			while (x - (h - dir * train)) * dir > 0.0:
				if absf(x - gx) > gap * 0.5 + w * 0.4:
					if tex:
						Spr.draw_centered(self, tex, Vector2(x, y), dir < 0.0)
					else:
						draw_rect(Rect2(x - w * 0.5, y - 18, w, 36), col)
				x -= dir * (w - 6.0)


## AGENT MODE: a mini cursor with its own little AI (chase + its own small ghost_tab). Low HP; when it
## dies it bursts (no heal) and comes back after RESPAWN seconds.
class Agent extends Node2D:
	const RESPAWN := 8.0
	var boss: Node
	var hp := 6
	var max_hp := 6
	var alive := true
	var speed := 92.0
	var trail_every := 4.5
	var _t := 0.0
	var _trail_t := 2.0
	var _touch_cd := 0.0
	var _flash := 0.0
	var _phase := randf() * TAU
	var _hurt: Area2D
	var _tex: Texture2D

	func _ready() -> void:
		add_to_group("cursor_agent")
		add_to_group("enemies")
		z_index = 2
		_tex = Spr.tex("boss_cursor_mini_cursor")
		GameFeel.add_shadow(self, Vector2(0, -1), Vector2(22, 7))
		_hurt = Area2D.new()
		_hurt.collision_layer = 2
		_hurt.collision_mask = 0
		_hurt.monitoring = false
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(70, 90)
		cs.shape = r
		cs.position = Vector2(0, -50)
		_hurt.add_child(cs)
		add_child(_hurt)

	func lock_point() -> Vector2:
		return global_position + Vector2(0, -50)

	func take_hit(amount: int, _from: Vector2) -> void:
		if not alive or boss == null or not is_instance_valid(boss) or str(boss.get("state")) in ["overdrive", "final", "dead", "paused"]:
			return
		hp -= amount
		_flash = 1.0
		if hp <= 0:
			_die()

	func _die() -> void:
		alive = false
		visible = false
		_hurt.monitorable = false
		remove_from_group("enemies")
		var b := Burst.new()
		get_parent().add_child(b)
		b.global_position = global_position + Vector2(0, -50)
		get_tree().create_timer(RESPAWN, false).timeout.connect(_respawn)

	func _respawn() -> void:
		if not is_inside_tree() or boss == null or not is_instance_valid(boss) or str(boss.get("state")) in ["final", "dead", "paused"]:
			return
		global_position = boss.call("agent_spot")
		hp = max_hp
		alive = true
		visible = true
		_hurt.monitorable = true
		add_to_group("enemies")
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.3)

	func _physics_process(delta: float) -> void:
		_t += delta
		_flash = maxf(0.0, _flash - delta * 6.0)
		if not alive or boss == null or not is_instance_valid(boss):
			return
		var st := str(boss.get("state"))
		if st not in ["idle", "attack"]:
			return
		var tg: Node2D = boss.call("target")
		if tg:
			var want := tg.global_position + Vector2(cos(_t * 0.8 + _phase), sin(_t * 0.8 + _phase)) * 70.0
			var to := want - global_position
			if to.length() > 8.0:
				global_position += to.normalized() * speed * delta
			global_position = boss.call("agent_clear", global_position)
			_touch_cd -= delta
			if _touch_cd <= 0.0 and tg.global_position.distance_to(global_position) < 34.0:
				_touch_cd = 1.2
				CoopBoss.hurt_to(boss, tg, 1, global_position)
			_trail_t -= delta
			if _trail_t <= 0.0:
				_trail_t = trail_every + randf() * 1.5
				boss.call("agent_trail", tg)
		queue_redraw()

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if not alive:
			return
		var bob := sin(_t * 5.0 + _phase) * 4.0
		var col := Color(1, 1, 1).lerp(Color(3, 3, 3), _flash * 0.5)
		if _tex:
			draw_set_transform(Vector2(0, bob), sin(_t * 3.0 + _phase) * 0.08, Vector2(1.3, 1.3))
			draw_texture(_tex, Vector2(-_tex.get_width() * 0.5, -_tex.get_height()), col)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_circle(Vector2(0, -40 + bob), 20, Color.WHITE)
		# small HP pips
		for i in max_hp:
			var c := Color(1, 1, 1, 0.9) if i < hp else Color(0.2, 0.2, 0.25, 0.8)
			draw_rect(Rect2(-18 + i * 6, -118, 4, 4), c)


## Heal-free burst when an agent dies / pixel fragments.
class Burst extends Node2D:
	var count := 14
	var life := 0.55
	var _p: Array = []
	var _t := 0.0

	func _ready() -> void:
		z_index = 30
		for i in count:
			var c: Color = [Color.WHITE, RED, GREEN, Color(0.6, 0.6, 0.65)][i % 4]
			_p.append([Vector2.ZERO, Vector2.RIGHT.rotated(randf() * TAU) * randf_range(60, 220), c, randf_range(4, 9)])

	func _process(delta: float) -> void:
		_t += delta
		if _t >= life:
			queue_free()
			return
		for p in _p:
			p[0] += p[1] * delta
			p[1] *= 0.9
		queue_redraw()

	func _draw() -> void:
		var a := 1.0 - _t / life
		for p in _p:
			var s: float = p[3]
			draw_rect(Rect2(p[0] - Vector2(s, s) * 0.5, Vector2(s, s)), Color(p[2], a))


## Finale: a giant diff over the boss. step 0: red strike "- cursor"; 1: green "+ jugador"; 2: "Accept all ✔".
class GiantDiff extends Node2D:
	var step := 0
	var _t := 0.0
	var _st := 0.0
	var _accept: Texture2D

	func _ready() -> void:
		add_to_group("cursor_giant_diff")
		z_index = 45
		_accept = Spr.tex("boss_cursor_accept_icon")

	func set_step(s: int) -> void:
		step = s
		_st = 0.0

	func _process(delta: float) -> void:
		_t += delta
		_st += delta
		queue_redraw()

	func _draw() -> void:
		# red strike through the body
		var k0 := clampf(_t / 0.35, 0.0, 1.0) if step == 0 else 1.0
		var red := Rect2(-170, -150, 340 * k0, 42)
		draw_rect(red, Color(RED, 0.9))
		draw_rect(Rect2(-170, -150, 340, 42), Color(0.1, 0.02, 0.02, 0.7), false, 3.0)
		draw_line(Vector2(-180, -129), Vector2(-180 + 360 * k0, -129), Color(1, 1, 1, 0.9), 4.0)
		St.title(self, Vector2(-150, -118), "- cursor", 26, Color.WHITE, Color(0.25, 0.02, 0.02), HORIZONTAL_ALIGNMENT_LEFT, -1, 0.0)
		if step >= 1:
			var k1 := clampf(_st / 0.35, 0.0, 1.0) if step == 1 else 1.0
			var green := Rect2(-170, -96, 340 * k1, 42)
			draw_rect(green, Color(GREEN, 0.92))
			draw_rect(Rect2(-170, -96, 340, 42), Color(0.02, 0.1, 0.04, 0.7), false, 3.0)
			var text := "+ jugador"
			var n := mini(text.length(), int((_st if step == 1 else 9.0) * 22.0))
			St.title(self, Vector2(-150, -64), text.substr(0, n), 26, Color.WHITE, Color(0.02, 0.2, 0.06), HORIZONTAL_ALIGNMENT_LEFT, -1, 0.0)
		if step >= 2:
			var s := 1.6 - 0.6 * clampf(_st / 0.18, 0.0, 1.0)
			draw_set_transform(Vector2(60, 10), -0.12, Vector2(s, s))
			var box := Rect2(-120, -30, 240, 60)
			draw_rect(box, Color(0.06, 0.2, 0.1, 0.95))
			draw_rect(box, Color(GREEN.lightened(0.3), 1.0), false, 4.0)
			if _accept:
				draw_texture(_accept, Vector2(70, -_accept.get_height() * 0.5) * Vector2(1, 1) + Vector2(0, 0), Color(1, 1, 1))
			St.title(self, Vector2(-60, 10), "Accept all", 24, Color.WHITE, Color(0.02, 0.2, 0.06), HORIZONTAL_ALIGNMENT_CENTER, 160, 0.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
