extends RefCounted
## Pieces of the SUPABASE boss (scripts/tech/boss_supabase.gd): table-block maze walls, sliding rows,
## realtime bolts, the ROW LEVEL SECURITY shield ring, stomp dust and the finale ("DROP TABLE boss;").
## Hazards hurt through CoopBoss.hurt_to -> boss.hurt_player (locked states stop them too). No class_name.

const Spr := preload("res://scripts/combat/boss_sprites.gd")
const CoopBoss := preload("res://scripts/combat/coop_boss.gd")
const St := preload("res://scripts/ui/ui_style.gd")
const GREEN := Color("3ecf8e")
const CHAR := Color(0.16, 0.17, 0.19)


## table_walls: blocks rise on telegraphed cells (build-up), become solid for `stay` s, then crumble.
## A player standing on a cell when it lands takes 1 and is pushed off.
class Maze extends Node2D:
	var boss: Node
	var cells: Array = []        ## world centres
	var cell := 64.0
	var warn := 1.0
	var stay := 3.6
	var solid := false
	var _t := 0.0
	var _body: StaticBody2D
	var _tex: Texture2D
	var _frag: Texture2D

	func _ready() -> void:
		add_to_group("supabase_wall")
		z_index = 2
		global_position = Vector2.ZERO
		_tex = Spr.tex("boss_supabase_table_wall")
		_frag = Spr.tex("boss_supabase_table_fragment")

	func _physics_process(delta: float) -> void:
		_t += delta
		if boss == null or not is_instance_valid(boss):
			queue_free()
			return
		if not solid and _t >= warn:
			_land()
		if _t >= warn + stay + 0.5:
			queue_free()
			return
		queue_redraw()

	func _land() -> void:
		solid = true
		_body = StaticBody2D.new()
		_body.collision_layer = 1
		_body.collision_mask = 0
		for c in cells:
			var cs := CollisionShape2D.new()
			var sh := RectangleShape2D.new()
			sh.size = Vector2(cell - 6.0, cell * 0.55)
			cs.shape = sh
			cs.position = (c as Vector2) + Vector2(0, -cell * 0.12)
			_body.add_child(cs)
		add_child(_body)
		for p in CoopBoss.targets(get_tree()):
			var pp: Vector2 = (p as Node2D).global_position
			for c in cells:
				var cv: Vector2 = c
				if Rect2(cv - Vector2(cell, cell) * 0.5, Vector2(cell, cell)).has_point(pp):
					CoopBoss.hurt_to(boss, p, 1, cv + Vector2(0, -40))
					var away := (pp - cv)
					away = Vector2.DOWN if away.length() < 1.0 else away.normalized()
					(p as Node2D).global_position = cv + away * cell * 0.9
					break
		if boss.has_method("screen_shake"):
			boss.call("screen_shake", 4.0, 0.2)

	func _draw() -> void:
		var crumble := clampf((_t - warn - stay) / 0.5, 0.0, 1.0)
		for i in cells.size():
			var c: Vector2 = cells[i]
			var r := Rect2(c - Vector2(cell, cell) * 0.5, Vector2(cell, cell))
			if not solid:
				var k := clampf(_t / warn, 0.0, 1.0)
				var pulse := 0.5 + 0.5 * sin(_t * 20.0 + i)
				draw_rect(r.grow(-4), Color(GREEN, 0.10 + 0.18 * k * pulse))
				draw_rect(r.grow(-4), Color(GREEN.lightened(0.3), 0.4 + 0.5 * k), false, 2.0)
				# the block rises out of the floor (build-up)
				var rise := clampf((_t - float(i) / maxf(1.0, cells.size()) * warn * 0.6) / (warn * 0.4), 0.0, 1.0)
				if _tex and rise > 0.0:
					var h := _tex.get_height() * rise
					draw_texture_rect_region(_tex, Rect2(c.x - _tex.get_width() * 0.5, c.y + cell * 0.3 - h, _tex.get_width(), h),
						Rect2(0, 0, _tex.get_width(), h), Color(1, 1, 1, 0.55))
				continue
			if crumble > 0.0:
				if _frag:
					Spr.draw_centered(self, _frag, c + Vector2(sin(i * 1.7) * 14.0 * crumble, -24 + 40 * crumble * crumble), false, 1.0 - 0.4 * crumble, Color(1, 1, 1, 1.0 - crumble))
				continue
			if _tex:
				draw_texture(_tex, Vector2(c.x - _tex.get_width() * 0.5, c.y + cell * 0.3 - _tex.get_height()))
			else:
				draw_rect(r, CHAR)


## row_slide: lanes flash, then a train of rows slides across each one. Hurts only in its lanes.
class Rows extends Node2D:
	var boss: Node
	var arena: Rect2
	var lanes: Array = []         ## [y, dir]
	var warn := 0.85
	var speed := 760.0
	var train := 460.0
	var height := 46.0
	var _t := 0.0
	var _hit: Dictionary = {}
	var _tex: Texture2D

	func _ready() -> void:
		add_to_group("supabase_rows")
		z_index = 4
		global_position = Vector2.ZERO
		_tex = Spr.tex("boss_supabase_row_slide")

	func head_x(dir: float) -> float:
		var start := arena.position.x - 60.0 if dir > 0 else arena.end.x + 60.0
		return start + dir * speed * maxf(0.0, _t - warn)

	func _physics_process(delta: float) -> void:
		_t += delta
		if boss == null or not is_instance_valid(boss):
			queue_free()
			return
		if _t >= warn:
			for li in lanes.size():
				var y: float = lanes[li][0]
				var dir: float = lanes[li][1]
				var h := head_x(dir)
				var lo := minf(h, h - dir * train)
				var hi := maxf(h, h - dir * train)
				for p in CoopBoss.targets(get_tree()):
					var key := "%d:%d" % [li, p.get_instance_id()]
					var pp: Vector2 = (p as Node2D).global_position
					if not _hit.has(key) and absf(pp.y - y) < height * 0.5 + 4.0 and pp.x >= lo and pp.x <= hi:
						_hit[key] = true
						CoopBoss.hurt_to(boss, p, 1, Vector2(h, y))
			if _t > warn + (arena.size.x + train + 200.0) / speed:
				queue_free()
				return
		queue_redraw()

	func _draw() -> void:
		for l in lanes:
			var y: float = l[0]
			var dir: float = l[1]
			var lane := Rect2(arena.position.x, y - height * 0.5, arena.size.x, height)
			if _t < warn:
				var on := fmod(_t, 0.16) < 0.09
				# dark base so the lane reads on the light metal floor, then the green flash
				draw_rect(lane, Color(0.04, 0.12, 0.08, 0.45))
				draw_rect(lane, Color(GREEN, 0.45 if on else 0.15))
				draw_rect(lane, Color(0.02, 0.08, 0.05, 0.9), false, 5.0)
				draw_rect(lane, Color(GREEN.lightened(0.3), 1.0 if on else 0.55), false, 2.5)
				var ax := lane.position.x + 40.0 if dir > 0 else lane.end.x - 40.0
				var tip := Vector2(ax + dir * 18.0, y)
				draw_colored_polygon(PackedVector2Array([tip, Vector2(ax - dir * 10.0, y - 12), Vector2(ax - dir * 10.0, y + 12)]), Color(GREEN.lightened(0.4), 0.9))
				continue
			var h := head_x(dir)
			var w := float(_tex.get_width()) if _tex else 150.0
			var x := h - dir * w * 0.5
			while (x - (h - dir * train)) * dir > 0.0:
				if _tex:
					Spr.draw_centered(self, _tex, Vector2(x, y), dir < 0.0)
				else:
					draw_rect(Rect2(x - w * 0.5, y - 20, w, 40), CHAR)
				x -= dir * (w - 4.0)


## realtime_bolts: marked floor points, then a bolt arcs from the core to each one in a quick rhythm.
class Bolts extends Node2D:
	var boss: Node
	var points: Array = []
	var mark := 0.55
	var beat := 0.22
	var radius := 40.0
	var _t := 0.0
	var _done: Dictionary = {}
	var _hit: Dictionary = {}
	var _tex: Texture2D

	func _ready() -> void:
		add_to_group("supabase_bolts")
		z_index = 6
		global_position = Vector2.ZERO
		_tex = Spr.tex("boss_supabase_realtime_bolt")

	func strike_time(i: int) -> float:
		return mark + i * beat

	func _physics_process(delta: float) -> void:
		_t += delta
		if boss == null or not is_instance_valid(boss):
			queue_free()
			return
		for i in points.size():
			if not _done.has(i) and _t >= strike_time(i):
				_done[i] = true
				var q: Vector2 = points[i]
				for p in CoopBoss.targets(get_tree()):
					var key := "%d:%d" % [i, p.get_instance_id()]
					if not _hit.has(key) and (p as Node2D).global_position.distance_to(q) < radius:
						_hit[key] = true
						CoopBoss.hurt_to(boss, p, 1, q)
		if _t > strike_time(points.size() - 1) + 0.4:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var core: Vector2 = boss.call("core_point") if boss and is_instance_valid(boss) else Vector2.ZERO
		for i in points.size():
			var q: Vector2 = points[i]
			var ts := strike_time(i)
			if _t < ts:
				# marked point: a ring that tightens until the strike
				var k := clampf(1.0 - (ts - _t) / (mark + i * beat), 0.0, 1.0)
				draw_arc(q, radius * (1.6 - 0.6 * k), 0, TAU, 28, Color(GREEN.lightened(0.3), 0.4 + 0.5 * k), 3.0)
				draw_circle(q, radius, Color(GREEN, 0.10 + 0.15 * k))
			elif _t < ts + 0.3:
				var a := 1.0 - (_t - ts) / 0.3
				var pts := PackedVector2Array()
				for s in 9:
					var f := float(s) / 8.0
					var p := core.lerp(q, f) + (Vector2(randf_range(-14, 14), randf_range(-14, 14)) if s > 0 and s < 8 else Vector2.ZERO)
					pts.append(p)
				draw_polyline(pts, Color(0.05, 0.2, 0.12, a * 0.6), 9.0)
				draw_polyline(pts, Color(GREEN.lightened(0.4), a), 4.0)
				if _tex:
					Spr.draw_centered(self, _tex, q + Vector2(0, -28), false, 1.0, Color(1, 1, 1, a))
				draw_circle(q, radius * (1.0 - a * 0.3), Color(1, 1, 1, 0.35 * a))


## ROW LEVEL SECURITY: a ring of shield segments on the floor around the boss with one open wedge
## (marked by the open-side marker). Rotates slowly; occasionally reverses.
class Shield extends Node2D:
	const SEGMENTS := 10
	const RX := 165.0
	const RY := 78.0
	var boss: Node
	var open_angle := PI * 0.5
	var open_half := deg_to_rad(36.0)
	var spin := 0.38
	var reversals := 0
	var _flip_t := 5.0
	var _t := 0.0
	var _seg: Texture2D
	var _lock: Texture2D
	var _open: Texture2D
	var _blocked: Array = []      ## [angle, time]

	func _ready() -> void:
		add_to_group("supabase_shield")
		z_index = 3
		_seg = Spr.tex("boss_supabase_shield_segment")
		_lock = Spr.tex("boss_supabase_lock")
		_open = Spr.tex("boss_supabase_open_side")

	## Ground-plane angle of a world point around the boss.
	func angle_of(p: Vector2) -> float:
		var d := p - global_position
		return atan2(d.y * RX / RY, d.x)

	func is_open(p: Vector2) -> bool:
		return absf(angle_difference(angle_of(p), open_angle)) <= open_half

	func blocked_at(p: Vector2) -> void:
		_blocked.append([angle_of(p), _t])

	func _process(delta: float) -> void:
		_t += delta
		if boss == null or not is_instance_valid(boss):
			queue_free()
			return
		global_position = (boss as Node2D).global_position
		if str(boss.get("state")) in ["idle", "attack"]:
			open_angle = wrapf(open_angle + spin * delta, -PI, PI)
			_flip_t -= delta
			if _flip_t <= 0.0:
				_flip_t = randf_range(4.0, 7.0)
				spin = -spin
				reversals += 1
		_blocked = _blocked.filter(func(b: Array) -> bool: return _t - float(b[1]) < 0.45)
		queue_redraw()

	func _point(a: float) -> Vector2:
		return Vector2(cos(a) * RX, sin(a) * RY - 40.0)

	func _draw() -> void:
		# back half first (behind the boss: z order is shared, the ellipse reads well enough)
		for i in SEGMENTS:
			var a := open_angle + open_half + (TAU - 2.0 * open_half) * (float(i) + 0.5) / SEGMENTS
			var p := _point(a)
			if _seg:
				draw_set_transform(p, a + PI * 0.5, Vector2(0.62, 0.62))
				draw_texture(_seg, -_seg.get_size() * 0.5)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				draw_circle(p, 16, CHAR)
			if i % 3 == 1 and _lock:
				Spr.draw_centered(self, _lock, p + Vector2(0, -22), false, 0.6)
		# the open side
		var op := _point(open_angle)
		var pulse := 0.5 + 0.5 * sin(_t * 6.0)
		if _open:
			draw_set_transform(op, open_angle, Vector2(0.9 + 0.15 * pulse, 0.9 + 0.15 * pulse))
			draw_texture(_open, -_open.get_size() * 0.5, Color(1, 1, 1, 0.75 + 0.25 * pulse))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# "blocked" sparks where hits bounced
		for b in _blocked:
			var k := (_t - float(b[1])) / 0.45
			var q := _point(float(b[0]))
			draw_circle(q, 18.0 + 22.0 * k, Color(1, 1, 1, 0.6 * (1.0 - k)))
			St.title(self, q + Vector2(0, -30 - 20 * k), "BLOQUEADO", 14, Color(1, 1, 1, 1.0 - k), Color(0.05, 0.1, 0.08, 1.0 - k), HORIZONTAL_ALIGNMENT_CENTER, 140, 0.0)


## Landing dust of a stomp: a flat ring of grey puffs.
class Dust extends Node2D:
	var life := 0.6
	var _t := 0.0
	var _p: Array = []

	func _ready() -> void:
		z_index = 0
		for i in 14:
			var a := TAU * i / 14.0
			_p.append([Vector2(cos(a) * 30.0, sin(a) * 12.0), Vector2(cos(a) * 150.0, sin(a) * 55.0), randf_range(8, 14)])

	func _process(delta: float) -> void:
		_t += delta
		if _t >= life:
			queue_free()
			return
		for p in _p:
			p[0] += p[1] * delta
			p[1] *= 0.88
		queue_redraw()

	func _draw() -> void:
		var a := 1.0 - _t / life
		for p in _p:
			draw_circle(p[0], float(p[2]) * (1.0 + _t), Color(0.6, 0.62, 0.66, 0.45 * a))


## Finale: "DROP TABLE boss;" typed, then "connection lost".
class DropTable extends Node2D:
	const SQL := "DROP TABLE boss;"
	var lost := false
	var _t := 0.0
	var _lt := 0.0

	func _ready() -> void:
		add_to_group("supabase_drop")
		z_index = 45

	func _process(delta: float) -> void:
		_t += delta
		if lost:
			_lt += delta
		queue_redraw()

	func _draw() -> void:
		var n := mini(SQL.length(), int(_t * 14.0))
		var cur := "▌" if fmod(_t, 0.5) < 0.3 else ""
		var box := Rect2(-170, -28, 340, 44)
		draw_rect(box, Color(0.04, 0.06, 0.07, 0.92))
		draw_rect(box, Color(GREEN, 0.9), false, 2.0)
		St.title(self, Vector2(-150, 4), "> " + SQL.substr(0, n) + cur, 22, GREEN.lightened(0.3), Color(0.02, 0.05, 0.04), HORIZONTAL_ALIGNMENT_LEFT, -1, 0.0)
		if lost:
			var on := fmod(_lt, 0.4) < 0.26
			St.title(self, Vector2(0, 52), "connection lost", 26, Color(1, 0.45, 0.4) if on else Color(0.6, 0.25, 0.25), Color(0.08, 0.02, 0.02), HORIZONTAL_ALIGNMENT_CENTER, 340, 0.0)


## Finale: a table block falling off the body.
class Fragment extends Node2D:
	var v := Vector2.ZERO
	var spin := 0.0
	var floor_y := 0.0
	var _t := 0.0
	var _tex: Texture2D

	func _ready() -> void:
		z_index = 5
		_tex = Spr.tex("boss_supabase_table_fragment")

	func _process(delta: float) -> void:
		_t += delta
		if global_position.y < floor_y:
			v.y += 900.0 * delta
			global_position += v * delta
			rotation += spin * delta
		else:
			v = Vector2.ZERO
		if _t > 3.5:
			modulate.a = maxf(0.0, modulate.a - delta * 2.0)
		queue_redraw()

	func _draw() -> void:
		if _tex:
			Spr.draw_centered(self, _tex, Vector2.ZERO, false, 0.8)


## Finale: short-circuit sparks at the core.
class Sparks extends Node2D:
	var life := 0.4
	var _t := 0.0
	var _tex: Texture2D

	func _ready() -> void:
		z_index = 40
		_tex = Spr.tex("boss_supabase_disconnect_spark")

	func _process(delta: float) -> void:
		_t += delta
		if _t >= life:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		if _tex:
			var s := 0.8 + 1.4 * (_t / life)
			Spr.draw_centered(self, _tex, Vector2.ZERO, false, s, Color(1, 1, 1, 1.0 - _t / life))
