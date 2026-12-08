extends RefCounted
## Pieces of the CHATGPT boss (scripts/tech/boss_chatgpt.gd): homing bubble, text wall with a gap,
## regenerate icon, glitch clone, token burst, endless-reply stream and the final error box.
## Every hazard hurts through CoopBoss.hurt_to -> boss.hurt_player, so the boss's locked states
## (intro / overdrive / paused / final / dead) also stop its hazards. No class_name.

const Spr := preload("res://scripts/combat/boss_sprites.gd")
const CoopBoss := preload("res://scripts/combat/coop_boss.gd")
const St := preload("res://scripts/ui/ui_style.gd")
const TechBoss := preload("res://scripts/tech/tech_boss.gd")
const GREEN := Color("10a37f")


static func tex(item: String) -> Texture2D:
	return Spr.tex("boss_chatgpt_" + item)


## Homing chat bubble: slow and with a limited turn rate, so a roll or a run gets away from it.
class Bubble extends Node2D:
	var boss: Node
	var target: Node2D
	var speed := 118.0
	var turn := 1.5          ## rad/s
	var life := 4.6
	var dir := Vector2.DOWN
	var _t := 0.0
	var _tex: Texture2D

	func _ready() -> void:
		add_to_group("chatgpt_bubble")
		z_index = 5
		_tex = Spr.tex("boss_chatgpt_bubble")
		# pop in: 0 -> 1.2 -> 1
		scale = Vector2.ZERO
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2(1.2, 1.2), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE)

	## Regenerate wipes it: pops into tokens.
	func dissolve() -> void:
		_pop()

	func _physics_process(delta: float) -> void:
		_t += delta
		if boss == null or not is_instance_valid(boss) or _t > life:
			_pop()
			return
		if target == null or not is_instance_valid(target) or bool(target.get("coop_ko")):
			target = boss.call("target")
		if target and is_instance_valid(target):
			var want := (target.global_position + Vector2(0, -24) - global_position).normalized()
			var a := dir.angle_to(want)
			dir = dir.rotated(clampf(a, -turn * delta, turn * delta))
		global_position += dir * speed * delta
		for p in CoopBoss.targets(get_tree()):
			if (p as Node2D).global_position.distance_to(global_position + Vector2(0, 24)) < 26.0:
				CoopBoss.hurt_to(boss, p, 1, global_position)
				_pop()
				return
		queue_redraw()

	func _pop() -> void:
		if not is_inside_tree():
			return
		var tk := Tokens.new()
		tk.count = 5
		get_parent().add_child(tk)
		tk.global_position = global_position
		queue_free()

	func _draw() -> void:
		var a := clampf((life - _t) * 2.0, 0.0, 1.0)
		# wobble while homing
		var wob := Vector2(sin(_t * 11.0) * 2.5, cos(_t * 8.0) * 2.0)
		draw_set_transform(wob, sin(_t * 9.0) * 0.12, Vector2(1.0 + sin(_t * 13.0) * 0.06, 1.0 - sin(_t * 13.0) * 0.06))
		if _tex:
			draw_texture(_tex, -_tex.get_size() * 0.5, Color(1, 1, 1, a))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_rect(Rect2(-20, -12, 40, 24), Color(1, 1, 1, a))


## A row of bubbles sweeping down the arena with one gap. Telegraphed (ghost + flashing gap) first.
class Wall extends Node2D:
	var boss: Node
	var arena: Rect2
	var gap_x := 0.0
	var gap_w := 130.0
	var speed := 150.0
	var warn := 0.9
	var active := false
	var y := 0.0
	var _t := 0.0
	var _hit: Dictionary = {}
	var _tex: Texture2D
	var _dissolve := -1.0

	func _ready() -> void:
		add_to_group("chatgpt_wall")
		z_index = 4
		_tex = Spr.tex("boss_chatgpt_bubble")
		y = arena.position.y + 40.0
		if boss and is_instance_valid(boss) and boss.has_method("hud_world_y"):
			y = maxf(y, float(boss.call("hud_world_y")) + 24.0)   # starts below the boss HUD
		global_position = Vector2.ZERO

	func gap_point() -> Vector2:
		return Vector2(gap_x, y)

	func solid_point() -> Vector2:
		var x := gap_x + 220.0 if gap_x < arena.get_center().x else gap_x - 220.0
		return Vector2(x, y)

	## Regenerate wipes it: the bubbles pop into tokens and it stops hurting.
	func dissolve() -> void:
		if _dissolve >= 0.0:
			return
		_dissolve = 0.0
		active = false
		var x := arena.position.x + 26.0
		var i := 0
		while x < arena.end.x - 10.0:
			if absf(x - gap_x) > gap_w * 0.5 and i % 3 == 0:
				var tk := Tokens.new()
				tk.count = 4
				tk.spread = 90.0
				get_parent().add_child(tk)
				tk.global_position = Vector2(x, y)
			x += 50.0
			i += 1

	func _physics_process(delta: float) -> void:
		_t += delta
		if boss == null or not is_instance_valid(boss):
			queue_free()
			return
		if _dissolve >= 0.0:
			_dissolve += delta
			if _dissolve > 0.3:
				queue_free()
			queue_redraw()
			return
		if _t >= warn:
			active = true
			y += speed * delta
			for p in CoopBoss.targets(get_tree()):
				var pp: Vector2 = (p as Node2D).global_position
				if absf(pp.y - y) < 24.0 and absf(pp.x - gap_x) > gap_w * 0.5 - 8.0 and not _hit.has(p):
					_hit[p] = true
					CoopBoss.hurt_to(boss, p, 1, Vector2(pp.x, y - 40.0))
			if y > arena.end.y + 30.0:
				queue_free()
				return
		queue_redraw()

	func _draw() -> void:
		var ghost := not active and _dissolve < 0.0
		var fade := 1.0 - clampf(_dissolve / 0.3, 0.0, 1.0) if _dissolve >= 0.0 else 1.0
		# builds bubble by bubble (outward from the gap) during the warning, then solid
		var n_total := int((arena.size.x - 36.0) / 50.0) + 1
		var built := n_total if not ghost else int(clampf(_t / (warn * 0.75), 0.0, 1.0) * n_total)
		var x := arena.position.x + 26.0
		var order: Array = []
		while x < arena.end.x - 10.0:
			if absf(x - gap_x) > gap_w * 0.5:
				order.append(x)
			x += 50.0
		order.sort_custom(func(a: float, b: float) -> bool: return absf(a - gap_x) < absf(b - gap_x))
		for i in mini(built, order.size()):
			var bx: float = order[i]
			var age := _t - float(i) / maxf(1.0, order.size()) * warn * 0.75
			var pop := clampf(age / 0.12, 0.0, 1.0)
			var sc := (1.1 + 0.25 * sin(pop * PI)) * pop if ghost else 1.1
			var a := (0.75 if ghost else 1.0) * fade
			var bob := sin(_t * 6.0 + bx * 0.05) * 2.0
			if _tex:
				Spr.draw_centered(self, _tex, Vector2(bx, y + bob), false, sc, Color(1, 1, 1, a))
			else:
				draw_rect(Rect2(bx - 22, y - 13, 44, 26), Color(1, 1, 1, a))
		# the gap pulses so it reads (and an arrow while it is still a warning)
		var pul := 0.5 + 0.5 * sin(_t * 12.0)
		draw_rect(Rect2(gap_x - gap_w * 0.5, y - 18.0, gap_w, 36.0), Color(GREEN.lightened(0.3), (0.15 + 0.25 * pul) * fade))
		draw_rect(Rect2(gap_x - gap_w * 0.5, y - 18.0, gap_w, 36.0), Color(GREEN.lightened(0.5), (0.5 + 0.5 * pul) * fade), false, 2.0 + 2.0 * pul)
		if ghost:
			var c := Vector2(gap_x, y + 40.0 + sin(_t * 10.0) * 4.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-16, -12), c + Vector2(16, -12), c + Vector2(0, 8)]), Color(GREEN.lightened(0.4), 0.6 + 0.4 * pul))


## The regenerate arrow spinning over the boss while it swaps the pattern.
class RegenIcon extends Node2D:
	var life := 0.95
	var _t := 0.0
	var _tex: Texture2D
	var _flash := 0.0

	func _ready() -> void:
		add_to_group("chatgpt_regen")
		z_index = 20
		_tex = Spr.tex("boss_chatgpt_regen_icon")

	func _process(delta: float) -> void:
		_t += delta
		if _t >= life:
			queue_free()
			return
		# accelerating spin: angle = 2 t + 22 t^3 / (3 life^2)
		rotation = 2.0 * _t + 22.0 * pow(_t, 3) / (3.0 * life * life)
		scale = Vector2.ONE * (0.5 + 0.6 * minf(1.0, _t * 3.0) + (0.25 if _t > life * 0.85 else 0.0))
		_flash = clampf((_t - life * 0.8) / (life * 0.2), 0.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		if _tex:
			Spr.draw_centered(self, _tex, Vector2.ZERO)
		else:
			draw_arc(Vector2.ZERO, 30, 0.3, TAU - 0.3, 24, GREEN, 8.0)
		if _flash > 0.0:
			draw_circle(Vector2.ZERO, 30.0 + 40.0 * _flash, Color(1, 1, 1, 0.6 * (1.0 - _flash)))


## Burst of small square tokens (bubble pops, clone pops, the final crumble).
class Tokens extends Node2D:
	var count := 10
	var spread := 160.0
	var life := 0.9
	var _p: Array = []
	var _t := 0.0
	var _tex: Texture2D

	func _ready() -> void:
		z_index = 30
		_tex = Spr.tex("boss_chatgpt_token")
		for i in count:
			_p.append([Vector2.ZERO, Vector2.RIGHT.rotated(randf() * TAU) * randf_range(spread * 0.4, spread), randf_range(0.5, 1.0)])

	func _process(delta: float) -> void:
		_t += delta
		if _t >= life:
			queue_free()
			return
		for p in _p:
			p[0] += p[1] * delta
			p[1] *= 0.92
			p[1].y += 140.0 * delta
		queue_redraw()

	func _draw() -> void:
		var a := clampf((life - _t) / life * 1.5, 0.0, 1.0)
		for p in _p:
			if _tex:
				Spr.draw_centered(self, _tex, p[0], false, float(p[2]), Color(1, 1, 1, a))
			else:
				draw_rect(Rect2(p[0] - Vector2(5, 5), Vector2(10, 10)), Color(GREEN, a))


## ALUCINACIÓN: a false copy. Takes the hit but deals 0 damage to the boss: pops into tokens and comes back.
class Clone extends Node2D:
	var boss: Node
	var arena: Rect2
	var popped := false
	var back_after := 4.0
	var _t := 0.0
	var _home := Vector2.ZERO
	var _tex: Texture2D
	var _hurt: Area2D
	var _glide: Tween
	var _trail := false
	var _ghost_t := 0.0
	var _rehome_t := 3.0
	var _phase := randf() * TAU

	func _ready() -> void:
		add_to_group("chatgpt_clone")
		add_to_group("enemies")
		z_index = 1
		_tex = Spr.tex("boss_chatgpt_clone_glitch")
		_home = global_position
		_goal = _home
		_hurt = Area2D.new()
		_hurt.collision_layer = 2
		_hurt.collision_mask = 0
		_hurt.monitoring = false
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(130, 200)
		cs.shape = r
		cs.position = Vector2(0, -110)
		_hurt.add_child(cs)
		add_child(_hurt)

	func cursor_tell() -> bool:
		return false

	## Where it is going to stay (the glide target), so new spots keep away from it.
	func home() -> Vector2:
		return _goal

	var _goal := Vector2.ZERO

	## Eased move of its home spot (splitting off the boss, re-homing, shuffles); trail = afterimages.
	func glide_to(p: Vector2, time: float, trail: bool = false) -> void:
		if _glide and _glide.is_valid():
			_glide.kill()
		_trail = trail
		_goal = p
		_glide = create_tween()
		_glide.tween_property(self, "_home", p, time).set_trans(Tween.TRANS_BACK if trail else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if trail else Tween.EASE_IN_OUT)
		_glide.tween_callback(func() -> void: _trail = false)

	func lock_point() -> Vector2:
		return global_position + Vector2(0, -110)

	func take_hit(_amount: int, _from: Vector2) -> void:
		if popped:
			return
		popped = true
		visible = false
		_hurt.monitorable = false
		remove_from_group("enemies")
		var tk := Tokens.new()
		tk.count = 16
		tk.spread = 220.0
		get_parent().add_child(tk)
		tk.global_position = global_position + Vector2(0, -110)
		get_tree().create_timer(back_after, false).timeout.connect(_come_back)

	func _come_back() -> void:
		if not is_inside_tree() or boss == null or not is_instance_valid(boss):
			return
		if str(boss.get("state")) in ["final", "dead", "paused"]:
			return
		global_position = boss.call("free_spot")
		_home = global_position
		_goal = _home
		popped = false
		visible = true
		_hurt.monitorable = true
		add_to_group("enemies")
		modulate = Color(1, 1, 1, 0)
		create_tween().tween_property(self, "modulate:a", 1.0, 0.35)

	func _physics_process(delta: float) -> void:
		_t += delta
		if not popped:
			# small circle around its spot (each clone with its own phase), plus a bob
			var orbit := Vector2(cos(_t * 1.3 + _phase) * 46.0, sin(_t * 1.3 + _phase) * 18.0)
			global_position = _home + orbit
			_rehome_t -= delta
			if _rehome_t <= 0.0 and boss and is_instance_valid(boss) and not _trail:
				_rehome_t = randf_range(3.0, 5.0)
				glide_to(boss.call("free_spot"), 0.8)
			if _trail:
				_ghost_t -= delta
				if _ghost_t <= 0.0 and _tex:
					_ghost_t = 0.05
					var g := TechBoss.Ghost.new()
					g.tex = _tex
					g.col = GREEN
					get_parent().add_child(g)
					g.global_position = global_position + Vector2(0, -_tex.get_height() * 0.5)
		queue_redraw()

	func _draw() -> void:
		var jit := Vector2(randf_range(-3, 3), 0) if fmod(_t + _phase, 1.3) < 0.12 else Vector2.ZERO
		var bob := sin(_t * 2.3 + _phase) * 6.0
		var tilt := cos(_t * 1.3 + _phase) * 0.06
		if _tex:
			draw_set_transform(Vector2(0, bob) + jit, tilt, Vector2.ONE)
			draw_texture(_tex, Vector2(-_tex.get_width() * 0.5, -_tex.get_height()))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_circle(Vector2(0, -110), 60, Color(GREEN, 0.7))


## Endless reply: chat bubbles stacking up out of the boss (finale, step 1).
class ReplyStream extends Node2D:
	var _t := 0.0
	var _tex: Texture2D
	const TEXT := "Claro, aquí tienes una respuesta detallada, con matices, ejemplos, una tabla, otra tabla, un resumen del resumen y"

	func _ready() -> void:
		z_index = 25
		_tex = Spr.tex("boss_chatgpt_bubble")

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var n := mini(14, int(_t * 9.0))
		for i in n:
			var p := Vector2(-150 + (i % 5) * 70 + (i / 5) * 18, -40 - (i / 5) * 36 - (i % 2) * 8)
			if _tex:
				Spr.draw_centered(self, _tex, p, i % 2 == 1)
		var shown := TEXT.substr(0, mini(TEXT.length(), int(_t * 40.0)))
		St.title(self, Vector2(0, 46), shown + ("▌" if fmod(_t, 0.5) < 0.3 else ""), 16, Color.WHITE, Color(0.05, 0.1, 0.08), HORIZONTAL_ALIGNMENT_CENTER, 560, 0.0)


## "Something went wrong. Regenerate?" (finale, step 2).
class ErrorBox extends Node2D:
	var _t := 0.0
	var _tex: Texture2D
	var _regen: Texture2D

	func _ready() -> void:
		add_to_group("chatgpt_error")
		z_index = 40
		_tex = Spr.tex("boss_chatgpt_error_box")
		_regen = Spr.tex("boss_chatgpt_regen_icon")
		scale = Vector2(0.2, 0.2)
		create_tween().tween_property(self, "scale", Vector2(1.3, 1.3), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if _tex:
			Spr.draw_centered(self, _tex, Vector2.ZERO)
		else:
			draw_rect(Rect2(-76, -54, 152, 108), Color.WHITE)
		St.title(self, Vector2(0, 52), "Something went wrong.", 13, Color(1, 0.35, 0.3), Color(0.05, 0.03, 0.1), HORIZONTAL_ALIGNMENT_CENTER, 220, 0.0)
		St.title(self, Vector2(-16, 70), "Regenerate?", 12, Color.WHITE, Color(0.05, 0.03, 0.1), HORIZONTAL_ALIGNMENT_CENTER, 220, 0.0)
		if _regen:
			draw_set_transform(Vector2(58, 64), _t * 4.0, Vector2(0.28, 0.28))
			draw_texture(_regen, -_regen.get_size() * 0.5)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
