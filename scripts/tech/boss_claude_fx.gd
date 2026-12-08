extends RefCounted
## Pieces of the CLAUDE boss (scripts/tech/boss_claude.gd): fan warning lines, sunburst rays (normal and
## heavy), falling artifact panels that stay as cover, the "Thinking…" bubble, the prediction crosshair
## and the finale (farewell panel, rays folding in, light going out).
## Hazards hurt through CoopBoss.hurt_to -> boss.hurt_player (locked states stop them too).
## Panels are cover: rays that reach a standing panel stop there. No class_name.

const Spr := preload("res://scripts/combat/boss_sprites.gd")
const CoopBoss := preload("res://scripts/combat/coop_boss.gd")
const St := preload("res://scripts/ui/ui_style.gd")
const ORANGE := Color("d97757")
const CREAM := Color("f5e6c8")


## Telegraph: thin pulsing lines along each ray of the coming fan (the gaps are where to stand).
class FanWarn extends Node2D:
	var dirs: Array = []
	var reach := 900.0
	var life := 0.7
	var _t := 0.0

	func _ready() -> void:
		z_index = 3

	func _process(delta: float) -> void:
		_t += delta
		if _t >= life:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := _t / life
		var a := 0.25 + 0.45 * k + 0.2 * sin(_t * 30.0)
		for d in dirs:
			var v: Vector2 = d
			var end := v * reach * minf(1.0, k * 2.5)
			# dark under-stroke so the lines read on the cream plaza, then the hot line
			draw_line(v * 40.0, end, Color(0.3, 0.08, 0.02, 0.45 + 0.3 * k), 7.0 + 4.0 * k)
			draw_line(v * 40.0, end, Color(1.0, 0.55, 0.25, a), 3.0 + 3.0 * k)


## A sunburst ray flying out along `dir`. Hurts on contact; stops at a standing panel (cover).
class Ray extends Node2D:
	var boss: Node
	var dir := Vector2.DOWN
	var speed := 430.0
	var life := 2.4
	var heavy := false
	var radius := 18.0
	var _t := 0.0
	var _tex: Texture2D
	var _hit: Dictionary = {}

	func _ready() -> void:
		add_to_group("claude_ray")
		z_index = 6
		_tex = Spr.tex("boss_claude_" + ("ray_heavy" if heavy else "fan_ray"))
		rotation = dir.angle() - PI * 0.5
		# the sprite trails behind its tip: start with the tail at the spawn point, not behind it
		global_position += dir * (_tex.get_height() if _tex else 60.0)
		scale = Vector2(0.4, 0.4)
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _physics_process(delta: float) -> void:
		_t += delta
		if boss == null or not is_instance_valid(boss) or _t > life:
			queue_free()
			return
		global_position += dir * speed * delta
		for n in get_tree().get_nodes_in_group("claude_cover"):
			if is_instance_valid(n) and bool(n.call("covers", global_position)):
				_fizzle()
				return
		for p in CoopBoss.targets(get_tree()):
			if _hit.has(p):
				continue
			var body: Vector2 = (p as Node2D).global_position + Vector2(0, -20)
			if body.distance_to(global_position) < radius + 14.0:
				_hit[p] = true
				CoopBoss.hurt_to(boss, p, 2 if heavy else 1, global_position)

	func _fizzle() -> void:
		var sp := Sparks.new()
		get_parent().add_child(sp)
		sp.global_position = global_position
		queue_free()

	func _draw() -> void:
		if _tex:
			# the sprite points down (+y) from its wide end: draw it trailing behind the tip
			draw_texture(_tex, Vector2(-_tex.get_width() * 0.5, -_tex.get_height()))
		else:
			draw_line(Vector2.ZERO, Vector2(0, -60), ORANGE, 10.0)


## Small paper/ray sparks (a ray stopped by cover, a panel folding).
class Sparks extends Node2D:
	var count := 8
	var life := 0.45
	var _p: Array = []
	var _t := 0.0

	func _ready() -> void:
		z_index = 30
		for i in count:
			_p.append([Vector2.ZERO, Vector2.RIGHT.rotated(randf() * TAU) * randf_range(60, 180)])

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
			draw_rect(Rect2(p[0] - Vector2(3, 3), Vector2(6, 6)), Color(ORANGE.lightened(0.2), a))


## Artifact panel: shadow (telegraph) -> falls -> hurts whoever is under it -> stays as cover -> folds away.
class ArtifactPanel extends Node2D:
	var boss: Node
	var warn := 0.9
	var stay := 4.0
	var size := Vector2(120, 70)
	var landed := false
	var _t := 0.0
	var _drop := 1.0       ## 1 = up in the air, 0 = on the floor
	var _fold := 1.0       ## 1 = open, 0 = folded away
	var _tex: Texture2D
	var _shadow: Texture2D
	var _body: StaticBody2D

	func _ready() -> void:
		add_to_group("claude_panel")
		z_index = 2
		_tex = Spr.tex("boss_claude_artifact")
		_shadow = Spr.tex("boss_claude_artifact_shadow")

	## Rays stop here while the panel stands (a rectangle around its base, a bit taller than drawn).
	func covers(p: Vector2) -> bool:
		if not landed or _fold < 0.5:
			return false
		var r := Rect2(global_position - Vector2(size.x * 0.5, size.y + 30.0), Vector2(size.x, size.y + 40.0))
		return r.has_point(p)

	func _physics_process(delta: float) -> void:
		_t += delta
		if boss == null or not is_instance_valid(boss):
			queue_free()
			return
		if not landed:
			if _t >= warn:
				_drop = maxf(0.0, _drop - delta * 6.0)
				if _drop <= 0.0:
					_land()
		elif _t >= warn + stay:
			_fold = maxf(0.0, _fold - delta * 3.0)
			if _fold <= 0.0:
				queue_free()
		queue_redraw()

	func _land() -> void:
		landed = true
		add_to_group("claude_cover")
		var r := Rect2(global_position - Vector2(size.x * 0.5, size.y * 0.5), size)
		for p in CoopBoss.targets(get_tree()):
			if r.grow(10.0).has_point((p as Node2D).global_position):
				CoopBoss.hurt_to(boss, p, 1, global_position + Vector2(0, -40))
		# solid: players walk around it
		_body = StaticBody2D.new()
		_body.collision_layer = 1
		_body.collision_mask = 0
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(size.x - 16.0, 22.0)
		cs.shape = sh
		cs.position = Vector2(0, -8)
		_body.add_child(cs)
		add_child(_body)
		var sp := Sparks.new()
		sp.count = 14
		get_parent().add_child(sp)
		sp.global_position = global_position
		if boss.has_method("screen_shake"):
			boss.call("screen_shake", 3.0, 0.15)

	func _draw() -> void:
		if not landed:
			# the shadow grows and pulses until it lands
			var k := clampf(_t / warn, 0.0, 1.0)
			var a := 0.4 + 0.4 * k + 0.2 * sin(_t * 24.0)
			if _shadow:
				Spr.draw_centered(self, _shadow, Vector2(0, -4), false, 0.6 + 0.35 * k, Color(1, 1, 1, a))
			else:
				draw_rect(Rect2(-size * 0.5, size), Color(ORANGE, a * 0.5), false, 3.0)
			if _t >= warn:
				var y := -420.0 * _drop * _drop
				_draw_panel(Vector2(0, y - size.y * 0.5), 1.0)
			return
		_draw_panel(Vector2(0, -size.y * 0.5), _fold)

	func _draw_panel(at: Vector2, fold: float) -> void:
		draw_set_transform(at, 0.0, Vector2(1.0, maxf(0.05, fold)))
		if _tex:
			draw_texture(_tex, -_tex.get_size() * 0.5)
		else:
			draw_rect(Rect2(-size * 0.5, size), CREAM)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## "Thinking…" bubble over the head before each predictive volley.
class Thinking extends Node2D:
	var life := 1.15   ## stays through the crosshair
	var _t := 0.0
	var _tex: Texture2D

	func _ready() -> void:
		add_to_group("claude_thinking")
		z_index = 25
		_tex = Spr.tex("boss_claude_thinking")
		scale = Vector2.ZERO
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _process(delta: float) -> void:
		_t += delta
		if _t >= life:
			queue_free()
			return
		position.y += sin(_t * 8.0) * 0.4
		queue_redraw()

	func _draw() -> void:
		if _tex:
			Spr.draw_centered(self, _tex, Vector2.ZERO)
		var dots := int(_t * 6.0) % 4
		St.title(self, Vector2(0, 52), "Thinking" + ".".repeat(dots), 14, CREAM, Color(0.1, 0.05, 0.02), HORIZONTAL_ALIGNMENT_CENTER, 140, 0.0)


## Prediction crosshair at the point the volley will hit (shown ~0.4 s before it fires).
class Marker extends Node2D:
	var life := 0.4
	var _t := 0.0
	var _tex: Texture2D

	func _ready() -> void:
		add_to_group("claude_marker")
		z_index = 8
		_tex = Spr.tex("boss_claude_lead_marker")

	func _process(delta: float) -> void:
		_t += delta
		if _t >= life:
			queue_free()
			return
		rotation = _t * 4.0
		queue_redraw()

	func _draw() -> void:
		var s := 1.4 - 0.4 * minf(1.0, _t / life)
		if _tex:
			Spr.draw_centered(self, _tex, Vector2.ZERO, false, s)
		else:
			draw_arc(Vector2.ZERO, 24 * s, 0, TAU, 24, ORANGE, 3.0)


## Finale 1: the farewell written in an artifact panel.
class Farewell extends Node2D:
	const TEXT := "You're absolutely right."
	const LINE1 := "You're absolutely"
	const LINE2 := "right."
	var _t := 0.0
	var _tex: Texture2D

	func _ready() -> void:
		add_to_group("claude_farewell")
		z_index = 40
		_tex = Spr.tex("boss_claude_farewell_panel")
		scale = Vector2(1.0, 0.05)
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if _tex:
			Spr.draw_centered(self, _tex, Vector2.ZERO, false, 1.15)
		else:
			draw_rect(Rect2(-125, -75, 250, 150), CREAM)
		# two centred lines so the whole sentence fits inside the scroll; near-black with a light outline
		var n := mini(TEXT.length(), int(maxf(0.0, _t - 0.35) * 18.0))
		var cur := "▌" if fmod(_t, 0.5) < 0.3 and n < TEXT.length() else ""
		var l1 := LINE1.substr(0, mini(n, LINE1.length()))
		var l2 := LINE2.substr(0, maxi(0, n - LINE1.length() - 1))
		var ink := Color(0.07, 0.05, 0.04)
		var edge := Color(1.0, 0.97, 0.9)
		St.title(self, Vector2(0, -8), l1 + (cur if n <= LINE1.length() else ""), 27, ink, edge, HORIZONTAL_ALIGNMENT_CENTER, 240, 0.0)
		St.title(self, Vector2(0, 26), l2 + (cur if n > LINE1.length() else ""), 27, ink, edge, HORIZONTAL_ALIGNMENT_CENTER, 240, 0.0)


## Finale 2: the sunburst rays fold inward into the head and the light goes out.
class FoldRays extends Node2D:
	var life := 1.1
	var _t := 0.0

	func _ready() -> void:
		z_index = 35

	func _process(delta: float) -> void:
		_t += delta
		if _t >= life + 0.6:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := clampf(_t / life, 0.0, 1.0)
		var e := k * k
		for i in 12:
			var d := Vector2.RIGHT.rotated(TAU * i / 12.0 + e * 0.6)
			var r0 := lerpf(160.0, 6.0, e)
			var r1 := lerpf(240.0, 10.0, e)
			draw_line(d * r0, d * r1, Color(ORANGE.lightened(0.2), 1.0 - e * 0.3), lerpf(9.0, 3.0, e))
		# the light: grows a little as the rays arrive, then goes out
		var glow := (0.6 + 0.6 * e) if _t < life else maxf(0.0, 1.2 - (_t - life) * 2.5)
		draw_circle(Vector2.ZERO, 40.0 * glow, Color(1.0, 0.85, 0.6, 0.55 * glow))
		draw_circle(Vector2.ZERO, 18.0 * glow, Color(1, 1, 1, 0.8 * glow))
