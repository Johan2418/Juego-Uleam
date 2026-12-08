extends RefCounted
## Pieces of the GEMINI boss (scripts/tech/boss_gemini.gd): picture tiles on a telegraphed grid (image),
## expanding ring waves with a gap (audio), film-strip lanes after a frame-flash warning (video), the pink
## twin of GEMELOS (shares the boss's HP), the tether between the twins, and the finale's supernova.
## Hazards hurt through CoopBoss.hurt_to -> boss.hurt_player (locked states stop them too). No class_name.

const Spr := preload("res://scripts/combat/boss_sprites.gd")
const CoopBoss := preload("res://scripts/combat/coop_boss.gd")
const GameFeel := preload("res://scripts/combat/game_feel.gd")
const BLUE := Color("4285f4")
const PINK := Color("e86cc4")
const VIOLET := Color("9b72f2")


## IMAGE: telegraphed grid squares, then picture tiles drop on them and hurt on landing.
class ImageGrid extends Node2D:
	var boss: Node
	var cells: Array = []        ## world positions (centre of each square)
	var warn := 0.9
	var size := 84.0
	var _t := 0.0
	var _landed := false
	var _tex: Texture2D

	func _ready() -> void:
		add_to_group("gemini_tiles")
		z_index = 3
		_tex = Spr.tex("boss_gemini_image_tile")
		global_position = Vector2.ZERO

	func _physics_process(delta: float) -> void:
		_t += delta
		if boss == null or not is_instance_valid(boss) or _t > warn + 0.7:
			queue_free()
			return
		if not _landed and _t >= warn + 0.22:
			_landed = true
			for p in CoopBoss.targets(get_tree()):
				var pp: Vector2 = (p as Node2D).global_position
				for c in cells:
					if Rect2((c as Vector2) - Vector2(size, size) * 0.5, Vector2(size, size)).grow(6.0).has_point(pp):
						CoopBoss.hurt_to(boss, p, 1, (c as Vector2) + Vector2(0, -30))
						break
			if boss.has_method("screen_shake"):
				boss.call("screen_shake", 2.5, 0.12)
		queue_redraw()

	func _draw() -> void:
		for c in cells:
			var cp: Vector2 = c
			var r := Rect2(cp - Vector2(size, size) * 0.5, Vector2(size, size))
			if _t < warn + 0.22:
				var k := clampf(_t / warn, 0.0, 1.0)
				var a := 0.25 + 0.35 * k + 0.2 * sin(_t * 22.0)
				draw_rect(r, Color(VIOLET, a * 0.35))
				draw_rect(r, Color(0.1, 0.05, 0.2, 0.6), false, 5.0)
				draw_rect(r, Color(BLUE.lightened(0.3), a + 0.2), false, 2.5)
			if _t >= warn:
				var fall := clampf((_t - warn) / 0.22, 0.0, 1.0)
				var y := -360.0 * (1.0 - fall * fall)
				var fade := 1.0 - clampf((_t - warn - 0.45) / 0.25, 0.0, 1.0)
				if _tex:
					Spr.draw_centered(self, _tex, cp + Vector2(0, y - 8), false, 1.35, Color(1, 1, 1, fade))
				else:
					draw_rect(Rect2(r.position + Vector2(0, y), r.size), Color(BLUE, fade))


## AUDIO: a ring that grows from the star; a gap (marked) lets you pass through it.
class Ring extends Node2D:
	var boss: Node
	var gap_dir := Vector2.DOWN
	var gap_half := deg_to_rad(28.0)
	var speed := 210.0
	var max_r := 760.0
	var delay := 0.0
	var r := 30.0
	var _t := 0.0
	var _hit: Dictionary = {}
	var _col := BLUE

	func _ready() -> void:
		add_to_group("gemini_ring")
		z_index = 4

	func set_color(c: Color) -> void:
		_col = c

	func in_gap(p: Vector2) -> bool:
		var d := p - global_position
		return absf(d.angle_to(gap_dir)) < gap_half

	func _physics_process(delta: float) -> void:
		_t += delta
		if boss == null or not is_instance_valid(boss):
			queue_free()
			return
		if _t < delay:
			queue_redraw()
			return
		r += speed * delta
		if r > max_r:
			queue_free()
			return
		for p in CoopBoss.targets(get_tree()):
			if _hit.has(p):
				continue
			var pp: Vector2 = (p as Node2D).global_position + Vector2(0, -16)
			if absf(pp.distance_to(global_position) - r) < 15.0 and not in_gap(pp):
				_hit[p] = true
				CoopBoss.hurt_to(boss, p, 1, global_position)
		queue_redraw()

	func _draw() -> void:
		if _t < delay:
			# the warning: where the gap will be
			draw_arc(Vector2.ZERO, 60.0, gap_dir.angle() - gap_half, gap_dir.angle() + gap_half, 12, Color(1, 1, 1, 0.5 + 0.4 * sin(_t * 20.0)), 5.0)
			return
		var a0 := gap_dir.angle() + gap_half
		var a1 := gap_dir.angle() + TAU - gap_half
		var fade := 1.0 - clampf((r - max_r * 0.75) / (max_r * 0.25), 0.0, 1.0)
		draw_arc(Vector2.ZERO, r, a0, a1, 96, Color(0.08, 0.04, 0.16, 0.5 * fade), 11.0)
		draw_arc(Vector2.ZERO, r, a0, a1, 96, Color(_col.lightened(0.25), 0.9 * fade), 6.0)
		draw_arc(Vector2.ZERO, r - 8.0, a0, a1, 96, Color(1, 1, 1, 0.35 * fade), 2.0)


## VIDEO: a lane flashes (frame-flash warning), then a film strip sweeps across it.
class Lane extends Node2D:
	var boss: Node
	var arena: Rect2
	var y := 0.0
	var height := 72.0
	var warn := 0.8
	var speed := 950.0
	var from_left := true
	var _t := 0.0
	var _x := 0.0
	var _hit: Dictionary = {}
	var _tex: Texture2D

	func _ready() -> void:
		add_to_group("gemini_lane")
		z_index = 4
		_tex = Spr.tex("boss_gemini_video_strip")
		global_position = Vector2.ZERO
		_x = arena.position.x - 200.0 if from_left else arena.end.x + 200.0

	func _physics_process(delta: float) -> void:
		_t += delta
		if boss == null or not is_instance_valid(boss):
			queue_free()
			return
		if _t >= warn:
			_x += (speed if from_left else -speed) * delta
			var head := _x
			for p in CoopBoss.targets(get_tree()):
				if _hit.has(p):
					continue
				var pp: Vector2 = (p as Node2D).global_position
				var passed := pp.x <= head if from_left else pp.x >= head
				if absf(pp.y - y) < height * 0.5 and passed and absf(pp.x - head) < 160.0:
					_hit[p] = true
					CoopBoss.hurt_to(boss, p, 1, Vector2(head, y))
			if (from_left and _x > arena.end.x + 400.0) or (not from_left and _x < arena.position.x - 400.0):
				queue_free()
				return
		queue_redraw()

	func _draw() -> void:
		var lane := Rect2(arena.position.x, y - height * 0.5, arena.size.x, height)
		if _t < warn:
			# frame flash: white film frames blinking along the lane
			var on := fmod(_t, 0.16) < 0.09
			draw_rect(lane, Color(1, 1, 1, 0.16 if on else 0.06))
			var x := lane.position.x + 10.0
			while x < lane.end.x - 40.0:
				draw_rect(Rect2(x, lane.position.y + 10.0, 44.0, height - 20.0), Color(1, 1, 1, 0.55 if on else 0.2), false, 3.0)
				x += 56.0
			return
		var tail := _x - (1.0 if from_left else -1.0) * 520.0
		var x0 := minf(tail, _x)
		var x1 := maxf(tail, _x)
		if _tex:
			var w := float(_tex.get_width())
			var x := x0
			while x < x1:
				Spr.draw_centered(self, _tex, Vector2(x + w * 0.5, y), not from_left)
				x += w - 4.0
		else:
			draw_rect(Rect2(x0, y - height * 0.5, x1 - x0, height), BLUE)


## The tether between the twins: a crackling line. Standing on it stings (1 damage, then a cooldown).
class Tether extends Node2D:
	var boss: Node
	var twin: Node2D
	var cooldown := 1.5
	var _t := 0.0
	var _cd: Dictionary = {}

	func _ready() -> void:
		add_to_group("gemini_tether")
		z_index = 2
		global_position = Vector2.ZERO

	func ends() -> Array:
		var a: Vector2 = boss.call("star_point") if is_instance_valid(boss) else Vector2.ZERO
		var b: Vector2 = twin.call("star_point") if is_instance_valid(twin) else a
		return [a, b]

	func _physics_process(delta: float) -> void:
		_t += delta
		if boss == null or not is_instance_valid(boss) or twin == null or not is_instance_valid(twin):
			queue_free()
			return
		for k in _cd.keys():
			_cd[k] = float(_cd[k]) - delta
		var e := ends()
		for p in CoopBoss.targets(get_tree()):
			if float(_cd.get(p, 0.0)) > 0.0:
				continue
			var pp: Vector2 = (p as Node2D).global_position + Vector2(0, -20)
			var q := Geometry2D.get_closest_point_to_segment(pp, e[0], e[1])
			if pp.distance_to(q) < 18.0:
				_cd[p] = cooldown
				CoopBoss.hurt_to(boss, p, 1, q)
		queue_redraw()

	func _draw() -> void:
		var e := ends()
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var n := 18
		var pts := PackedVector2Array()
		for i in n + 1:
			var k := float(i) / n
			var p := a.lerp(b, k)
			var nrm := (b - a).orthogonal().normalized()
			p += nrm * sin(_t * 18.0 + i * 1.7) * 6.0 * sin(k * PI)
			pts.append(p)
		draw_polyline(pts, Color(0.1, 0.05, 0.2, 0.6), 7.0)
		for i in n:
			var c := BLUE.lerp(PINK, float(i) / n)
			draw_line(pts[i], pts[i + 1], Color(c.lightened(0.3), 0.9), 3.0)


## GEMELOS: the pink twin. Draws the star (pink), takes hits for the shared HP pool, moves with eased glides.
class Twin extends Node2D:
	var boss: Node
	var _t := 0.0
	var _hurt: Area2D
	var _glide: Tween
	var _flash := 0.0
	var squash := Vector2.ONE
	var frame := "idle_0"

	func _ready() -> void:
		add_to_group("gemini_twin")
		add_to_group("enemies")
		z_index = 1
		GameFeel.add_shadow(self, Vector2(0, -2), Vector2(50, 12))
		_hurt = Area2D.new()
		_hurt.collision_layer = 2
		_hurt.collision_mask = 0
		_hurt.monitoring = false
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(120, 140)
		cs.shape = r
		cs.position = Vector2(0, -120)
		_hurt.add_child(cs)
		add_child(_hurt)

	## Shared HP: a hit on the twin is a hit on the boss.
	func take_hit(amount: int, from: Vector2) -> void:
		if boss == null or not is_instance_valid(boss):
			return
		var before := int(boss.get("hp"))
		boss.call("take_hit", amount, from)
		if int(boss.get("hp")) < before:
			_flash = 1.0
			var sq := create_tween()
			sq.tween_property(self, "squash", Vector2(0.9, 1.12), 0.05)
			sq.tween_property(self, "squash", Vector2.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	func lock_point() -> Vector2:
		return global_position + Vector2(0, -120)

	func star_point() -> Vector2:
		return global_position + Vector2(0, -118)

	## Glides write this: every write is kept below the HUD by the boss.
	var move_pos: Vector2:
		get:
			return global_position
		set(v):
			global_position = boss.call("twin_clear", v) if boss and is_instance_valid(boss) else v

	func glide_to(p: Vector2, time: float) -> void:
		if _glide and _glide.is_valid():
			_glide.kill()
		_glide = create_tween()
		_glide.tween_property(self, "move_pos", p, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	func moving() -> bool:
		return _glide != null and _glide.is_valid() and _glide.is_running()

	func _process(delta: float) -> void:
		_t += delta
		_flash = maxf(0.0, _flash - delta * 6.0)
		queue_redraw()

	func _draw() -> void:
		var tex: Texture2D = Spr.tex("boss_gemini_" + frame)
		var bob := Vector2(sin(_t * 1.3 + 2.0) * 5.0, sin(_t * 2.5 + 1.0) * 6.0 - 5.0)
		var pulse := 1.0 + 0.04 * sin(_t * 4.2 + 1.0)
		draw_set_transform(bob, sin(_t * 0.9) * 0.05, squash * pulse)
		var col := Color(1.25, 0.78, 1.12).lerp(Color(2, 2, 2), _flash * 0.6)
		if tex:
			draw_texture(tex, -tex.get_size() * 0.5, col)
		else:
			draw_circle(Vector2(0, -118), 50, PINK)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Finale: a fading copy of the twin drifting back into the boss (the real twin is already gone).
class TwinGhost extends Node2D:
	var tex: Texture2D
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if tex:
			draw_texture(tex, -tex.get_size() * 0.5, Color(1.25, 0.78, 1.12, 0.9))


## Finale: the 4 points collapse into a small supernova (flash), then a fading sparkle.
class Supernova extends Node2D:
	var _t := 0.0
	var _tex: Texture2D
	var _spark: Texture2D

	func _ready() -> void:
		add_to_group("gemini_supernova")
		z_index = 40
		_tex = Spr.tex("boss_gemini_supernova")
		_spark = Spr.tex("boss_gemini_twin_spark")

	func _process(delta: float) -> void:
		_t += delta
		if _t > 2.6:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		# 0-0.5 s: points collapse (shrinking star), 0.5-0.8 s: white flash, then a sparkle fades out
		if _t < 0.5:
			var k := _t / 0.5
			if _tex:
				Spr.draw_centered(self, _tex, Vector2.ZERO, false, lerpf(2.2, 0.3, k * k))
		elif _t < 0.9:
			var k2 := (_t - 0.5) / 0.4
			draw_circle(Vector2.ZERO, lerpf(20.0, 260.0, k2), Color(1, 1, 1, 0.9 * (1.0 - k2)))
			draw_circle(Vector2.ZERO, lerpf(10.0, 120.0, k2), Color(VIOLET.lightened(0.5), 1.0 - k2))
		else:
			var k3 := clampf((_t - 0.9) / 1.6, 0.0, 1.0)
			var s := 1.0 + 0.3 * sin(_t * 14.0)
			if _spark:
				draw_set_transform(Vector2.ZERO, _t * 2.0, Vector2(s, s))
				draw_texture(_spark, -_spark.get_size() * 0.5, Color(1, 1, 1, 1.0 - k3))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Small sparkle puff (fast moves).
class Spark extends Node2D:
	var _t := 0.0
	var _v := Vector2(randf_range(-40, 40), randf_range(-80, -20))
	var _tex: Texture2D

	func _ready() -> void:
		z_index = 20
		_tex = Spr.tex("boss_gemini_twin_spark")

	func _process(delta: float) -> void:
		_t += delta
		position += _v * delta
		if _t > 0.5:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		if _tex:
			var s := 0.5 * (1.0 - _t * 1.6)
			draw_set_transform(Vector2.ZERO, _t * 6.0, Vector2(s, s))
			draw_texture(_tex, -_tex.get_size() * 0.5, Color(1, 1, 1, 1.0 - _t * 2.0))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
