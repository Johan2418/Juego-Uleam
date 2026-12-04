extends RefCounted
## Piezas de MEMORY LEAK (boss_leak.gd): el cuerpo de metal líquido, sus armas copiadas, los peligros
## de las 6 formas, el extintor de CO2 (congelar), las gotas que se escapan y las piezas del final
## (choque de puños que rompe la dimensión, lluvia de polvo estelar, Sudo que viene a ayudar).
## Todo se dibuja por código (provisional) hasta que lleguen las hojas de grokbot (GROKBOT_BOSS_LEAK.md):
## si existe el PNG "boss_leak_<nombre>" en assets/sprites/bosses/leak/, se usa ese.
## Sin class_name: cargar con preload("res://scripts/combat/boss_leak_fx.gd").

const GameFeel := preload("res://scripts/combat/game_feel.gd")
## Lado mayor (px) del cuadro más grande de cada efecto recortado (tools/slice_leak_sheets.py, FX_SIZE).
const FX_BASE := 256.0
const BossFx := preload("res://scripts/combat/boss_fx.gd")
const Spr := preload("res://scripts/combat/boss_sprites.gd")
const Epic := preload("res://scripts/combat/epic_fx.gd")

## Paleta del metal líquido (gris, como pidió Johan).
const M_DARK := Color(0.16, 0.17, 0.2)
const M_MID := Color(0.5, 0.53, 0.58)
const M_LIGHT := Color(0.8, 0.83, 0.87)
const M_SHINE := Color(0.97, 0.98, 1.0)
const M_LINE := Color(0.06, 0.06, 0.08)
const ICE := Color(0.7, 0.9, 1.0)
const DANGER := Color(1.0, 0.25, 0.2)


class U extends RefCounted:
	static func ell(ci: CanvasItem, c: Vector2, r: Vector2, col: Color, rot: float = 0.0) -> void:
		var pts := PackedVector2Array()
		for i in 28:
			var a := TAU * i / 28.0
			pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y).rotated(rot))
		ci.draw_colored_polygon(pts, col)

	static func ell_line(ci: CanvasItem, c: Vector2, r: Vector2, col: Color, w: float = 2.0) -> void:
		var pts := PackedVector2Array()
		for i in 29:
			var a := TAU * i / 28.0
			pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
		ci.draw_polyline(pts, col, w)

	## Polígono de metal: relleno medio, borde oscuro y un brillo arriba a la izquierda.
	static func metal(ci: CanvasItem, pts: PackedVector2Array, tint: Color = Color.WHITE, frozen: float = 0.0) -> void:
		if pts.size() < 3:
			return
		var mid := M_MID.lerp(ICE, frozen * 0.7) * tint
		ci.draw_colored_polygon(pts, mid)
		var c := Vector2.ZERO
		for p in pts:
			c += p
		c /= pts.size()
		var hi := PackedVector2Array()
		for p in pts:
			hi.append(c + (p - c) * 0.55 + Vector2(-2, -3))
		ci.draw_colored_polygon(hi, Color(M_LIGHT.lerp(Color.WHITE, frozen * 0.5), 0.75) * Color(tint, 1.0))
		var closed := pts.duplicate()
		closed.append(pts[0])
		ci.draw_polyline(closed, M_LINE, 2.0)

	static func text(ci: CanvasItem, pos: Vector2, s: String, size: int, col: Color, width: float = -1.0, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
		var f := ThemeDB.fallback_font
		ci.draw_string_outline(f, pos, s, align, width, size, 4, Color(0, 0, 0, col.a * 0.85))
		ci.draw_string(f, pos, s, align, width, size, col)

	static func seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
		var ab := b - a
		var l2 := ab.length_squared()
		if l2 < 0.001:
			return p.distance_to(a)
		var k := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
		return p.distance_to(a + ab * k)

	static func zig(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w: float, seed_v: int, jag: float = 14.0) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_v
		var pts := PackedVector2Array([a])
		var side := (b - a).orthogonal().normalized()
		for i in range(1, 8):
			pts.append(a.lerp(b, i / 8.0) + side * rng.randf_range(-jag, jag))
		pts.append(b)
		ci.draw_polyline(pts, Color(col, col.a * 0.35), w * 2.6)
		ci.draw_polyline(pts, col, w)
		ci.draw_polyline(pts, Color(1, 1, 1, col.a), maxf(1.0, w * 0.35))

	static func star(ci: CanvasItem, c: Vector2, r: float, col: Color, rot: float = 0.0) -> void:
		var pts := PackedVector2Array()
		for i in 10:
			var rr := r if i % 2 == 0 else r * 0.45
			var a := rot + TAU * i / 10.0 - PI * 0.5
			pts.append(c + Vector2(cos(a), sin(a)) * rr)
		ci.draw_colored_polygon(pts, col)

	## Sprite de grokbot "boss_leak_<name>" si existe (centrado). false = no hay.
	static func spr(ci: CanvasItem, name: String, at: Vector2, k: float = 1.0, rot: float = 0.0, col: Color = Color.WHITE, flip: bool = false) -> bool:
		var tex: Texture2D = Spr.tex("boss_leak_" + name)
		if tex == null:
			return false
		var sz := tex.get_size()
		ci.draw_set_transform(at, rot, Vector2(-k if flip else k, k))
		ci.draw_texture(tex, -sz * 0.5, col)
		ci.draw_set_transform(Vector2.ZERO)
		return true

	## Efecto animado de grokbot "boss_leak_fx<name>_<0-7>" (recortado con el cuadro más grande = FX_BASE px).
	## frame 0..7; size = px que debe medir ese cuadro más grande; ground = el ancla es abajo al centro.
	static func fx(ci: CanvasItem, name: String, frame: int, at: Vector2, size: float, rot: float = 0.0, col: Color = Color.WHITE, flip: bool = false, ground: bool = false, sy: float = 1.0) -> bool:
		var tex: Texture2D = Spr.tex("boss_leak_fx%s_%d" % [name, clampi(frame, 0, 7)])
		if tex == null:
			return false
		var k := size / FX_BASE
		var sz := tex.get_size()
		ci.draw_set_transform(at, rot, Vector2(-k if flip else k, k * sy))
		ci.draw_texture(tex, Vector2(-sz.x * 0.5, -sz.y if ground else -sz.y * 0.5), col)
		ci.draw_set_transform(Vector2.ZERO)
		return true

	static func has_fx(name: String) -> bool:
		return Spr.tex("boss_leak_fx%s_0" % name) != null

	## Cuadro estirado de un tramo de rayo (fx beam 4..7) entre 0 y `e`, de grosor `w`.
	static func fx_beam(ci: CanvasItem, frame: int, e: Vector2, w: float, col: Color = Color.WHITE) -> bool:
		var tex: Texture2D = Spr.tex("boss_leak_fxbeam_%d" % clampi(frame, 4, 7))
		if tex == null:
			return false
		var sz := tex.get_size()
		ci.draw_set_transform(Vector2.ZERO, e.angle(), Vector2.ONE)
		ci.draw_texture_rect(tex, Rect2(0, -w * 0.5, e.length(), w), false, col)
		ci.draw_set_transform(Vector2.ZERO)
		return sz.x > 0

	static func add_hurtbox(n: Node2D, size: Vector2, at: Vector2) -> Area2D:
		var hurt := Area2D.new()
		hurt.name = "Hurtbox"
		hurt.collision_layer = 2
		hurt.collision_mask = 0
		hurt.monitoring = false
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = size
		cs.shape = r
		cs.position = at
		hurt.add_child(cs)
		n.add_child(hurt)
		return hurt


## Base de los peligros: sabe si el jugador revisado le está haciendo parry de frente.
class LHazard extends BossFx.Hazard:
	func parried() -> bool:
		if not player_ok():
			return false
		var cc: Node = _who().get("class_controller")
		return cc != null and bool(cc.get("parrying")) and bool(cc.call("parry_covers", global_position))

	func feet_in(center: Vector2, r: float, flat: float = 0.5) -> bool:
		if not player_ok():
			return false
		var d := player_feet() - center
		return Vector2(d.x, d.y / flat).length() < r

	func boss_core() -> Vector2:
		return boss.global_position + Vector2(0, -80) if is_instance_valid(boss) else global_position


# ====================================================================================
# PROYECTIL GENÉRICO (espadas de luz, cuchillos, kunai, agujas, bumerán, escudo, martillo, cohete...)
# ====================================================================================

class Proj extends LHazard:
	var kind := "orb"
	var vel := Vector2.ZERO
	var r := 16.0
	var dmg := 1
	var life := 4.0
	var parryable := true
	var unblockable := false
	var homing := 0.0           ## giro por segundo hacia el jugador
	var ret_after := -1.0       ## > 0: vuelve a la mano del boss después de ese tiempo (bumerán, aguja, martillo)
	var bounces := 0            ## rebota en las paredes (escudo)
	var arena: Rect2
	var slow := 0.0             ## > 0: al tocar, ralentiza (telaraña) ...
	var root := 0.0             ## ... o inmoviliza (atadura de luz) esos segundos
	var explode_r := 0.0        ## cohete: explota al tocar o al acabarse
	var k := 1.0
	var col := M_LIGHT
	var spin := 0.0
	var t := 0.0
	var reflected := false
	var _rot := 0.0
	var _returning := false
	var _trail: Array = []

	func _ready() -> void:
		z_index = 6
		_rot = vel.angle()

	func _process(delta: float) -> void:
		t += delta
		if homing > 0.0 and not reflected and not _returning:
			for v in victims():
				_victim = v
				break
			if player_ok():
				var want := (player_body() - global_position).angle()
				var cur := vel.angle()
				var diff := wrapf(want - cur, -PI, PI)
				vel = vel.rotated(clampf(diff, -homing * delta, homing * delta))
			_victim = null
		if ret_after > 0.0 and t >= ret_after and not reflected:
			_returning = true
		if _returning and is_instance_valid(boss):
			var to: Vector2 = boss.global_position + Vector2(30, -70) - global_position
			vel = vel.lerp(to.normalized() * maxf(vel.length(), 520.0), minf(1.0, delta * 6.0))
			if to.length() < 34.0:
				queue_free()
				return
		global_position += vel * delta
		if kind == "ram":
			_rot = 0.0
			if randf() < 0.35 and vel.length() > 1.0:
				GameFeel.dust(get_parent(), global_position + Vector2(0, 30), 1, -vel * 0.1, 4.0, Vector2(30, 4))
		elif spin == 0.0:
			_rot = vel.angle()
		else:
			_rot += spin * delta
		_trail.push_front(global_position)
		if _trail.size() > 8:
			_trail.pop_back()
		if bounces > 0 and arena.size != Vector2.ZERO:
			var p := global_position
			if p.x < arena.position.x + 10 or p.x > arena.end.x - 10:
				vel.x = -vel.x
				bounces -= 1
				_spark()
			if p.y < arena.position.y + 10 or p.y > arena.end.y - 10:
				vel.y = -vel.y
				bounces -= 1
				_spark()
			global_position = Vector2(clampf(p.x, arena.position.x + 10, arena.end.x - 10), clampf(p.y, arena.position.y + 10, arena.end.y - 10))
		if reflected:
			if is_instance_valid(boss) and global_position.distance_to(boss_core()) < 60.0:
				if boss.has_method("take_hit"):
					boss.call("take_hit", 3, global_position)
				LFx.burst(get_parent(), global_position, Color(1, 1, 0.8), 16, 320.0)
				queue_free()
				return
		elif touch_any(r + 10.0 * k):
			if first_hit():
				if parryable and parried():
					_who().call("take_hit", dmg, global_position, false)   # el jugador hace su parry
					_reflect()
				else:
					hurt(dmg, unblockable or not parryable)
					var pl := _who()
					if (slow > 0.0 or root > 0.0) and is_instance_valid(pl) and float(pl.get("speed_mult")) > 0.0:
						var keep := float(pl.get("speed_mult"))
						pl.set("speed_mult", 0.0 if root > 0.0 else 0.45)
						pl.get_tree().create_timer(maxf(slow, root)).timeout.connect(func() -> void:
							if is_instance_valid(pl):
								pl.set("speed_mult", maxf(keep, 1.0)))
					if explode_r > 0.0:
						_boom()
						return
					if ret_after <= 0.0 and bounces <= 0:
						queue_free()
						return
			_victim = null
		if t > life:
			if explode_r > 0.0:
				_boom()
				return
			queue_free()
			return
		queue_redraw()

	func _reflect() -> void:
		reflected = true
		_returning = false
		if is_instance_valid(boss):
			vel = (boss_core() - global_position).normalized() * maxf(vel.length() * 1.3, 520.0)
		else:
			vel = -vel
		col = Color(1, 0.95, 0.6)
		GameFeel.parry_burst(get_parent(), global_position, 30.0)

	func _spark() -> void:
		LFx.burst(get_parent(), global_position, M_SHINE, 8, 200.0)

	func _boom() -> void:
		var z := Zone.new()
		z.boss = boss
		z.player = player
		z.style = "boom"
		z.r = explode_r
		z.warn = 0.0
		z.dmg = dmg
		get_parent().add_child(z)
		z.global_position = global_position
		queue_free()

	func _draw() -> void:
		for i in _trail.size():
			var p: Vector2 = _trail[i] - global_position
			draw_circle(p, r * k * (1.0 - i / 9.0) * 0.6, Color(col, 0.18 * (1.0 - i / 9.0)))
		if kind == "needle" and is_instance_valid(boss) and not reflected:
			draw_line(Vector2.ZERO, boss.global_position + Vector2(20, -80) - global_position, Color(0.9, 0.9, 0.95, 0.6), 1.5)
		if kind == "ram" and U.spr(self, "ram_full", Vector2(0, -10), k, 0.0, Color.WHITE if not reflected else Color(1, 1, 0.6), vel.x < 0.0):
			return
		if kind != "ram" and U.spr(self, "p_" + kind, Vector2.ZERO, k, _rot, Color.WHITE if not reflected else Color(1, 1, 0.6)):
			return
		draw_set_transform(Vector2.ZERO, _rot, Vector2(k, k))
		var c := col
		match kind:
			"beam_sword":   # rayo de espada (homenaje): hoja de luz plateada
				draw_colored_polygon(PackedVector2Array([Vector2(26, 0), Vector2(6, -7), Vector2(-22, -5), Vector2(-22, 5), Vector2(6, 7)]), Color(c, 0.9))
				draw_colored_polygon(PackedVector2Array([Vector2(20, 0), Vector2(4, -3), Vector2(-16, -2), Vector2(-16, 2), Vector2(4, 3)]), Color.WHITE)
				draw_rect(Rect2(-28, -9, 6, 18), M_MID)
			"knife", "kunai":
				var w := 5.0 if kind == "knife" else 6.0
				draw_colored_polygon(PackedVector2Array([Vector2(16, 0), Vector2(0, -w), Vector2(-6, 0), Vector2(0, w)]), M_LIGHT)
				draw_line(Vector2(-6, 0), Vector2(-16, 0), M_DARK, 3.0)
				if kind == "kunai":
					draw_arc(Vector2(-19, 0), 3.5, 0, TAU, 10, M_LIGHT, 2.0)
				draw_line(Vector2(14, 0), Vector2(-2, 0), Color.WHITE, 1.5)
			"needle":
				draw_line(Vector2(-24, 0), Vector2(24, 0), M_LIGHT, 4.0)
				draw_colored_polygon(PackedVector2Array([Vector2(32, 0), Vector2(22, -4), Vector2(22, 4)]), M_SHINE)
				if is_instance_valid(boss):
					draw_set_transform(Vector2.ZERO)
					draw_line(Vector2.ZERO, boss.global_position + Vector2(20, -80) - global_position, Color(0.9, 0.9, 0.95, 0.6), 1.5)
			"boomerang":
				draw_polyline(PackedVector2Array([Vector2(-14, 12), Vector2(0, -2), Vector2(14, 12)]), M_LINE, 9.0)
				draw_polyline(PackedVector2Array([Vector2(-14, 12), Vector2(0, -2), Vector2(14, 12)]), M_LIGHT, 6.0)
			"shield":
				draw_circle(Vector2.ZERO, 20, M_LINE)
				draw_circle(Vector2.ZERO, 18, M_MID)
				draw_circle(Vector2.ZERO, 13, M_LIGHT)
				draw_circle(Vector2.ZERO, 8, M_MID)
				U.star(self, Vector2.ZERO, 6, M_SHINE, -_rot)
			"hammer":
				draw_rect(Rect2(-18, -2, 18, 4), M_DARK)
				draw_rect(Rect2(0, -12, 18, 24), M_LINE)
				draw_rect(Rect2(1, -11, 16, 22), M_MID)
				draw_rect(Rect2(3, -9, 6, 18), M_LIGHT)
			"rocket":
				draw_rect(Rect2(-14, -5, 24, 10), M_MID)
				draw_colored_polygon(PackedVector2Array([Vector2(18, 0), Vector2(10, -5), Vector2(10, 5)]), DANGER)
				draw_circle(Vector2(-17, 0), 5 + sin(t * 40.0) * 2.0, Color(1, 0.7, 0.2, 0.9))
			"web":
				for i in 6:
					var a := TAU * i / 6.0
					draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * 14.0, Color(0.95, 0.95, 1.0), 1.5)
				draw_arc(Vector2.ZERO, 8, 0, TAU, 12, Color(0.95, 0.95, 1.0), 1.2)
				draw_arc(Vector2.ZERO, 13, 0, TAU, 12, Color(0.95, 0.95, 1.0), 1.2)
			"spirit":   # alma vengativa (homenaje): cabeza fantasma que vuela
				draw_circle(Vector2(4, 0), 13, Color(0.95, 0.95, 1.0, 0.9))
				draw_colored_polygon(PackedVector2Array([Vector2(-4, -11), Vector2(-28, -6), Vector2(-20, 0), Vector2(-30, 6), Vector2(-4, 11)]), Color(0.85, 0.85, 0.95, 0.75))
				draw_circle(Vector2(8, -4), 3, M_LINE)
				draw_circle(Vector2(8, 4), 3, M_LINE)
			"star":
				U.star(self, Vector2.ZERO, 11, Color(1, 0.95, 0.75), t * 6.0)
				draw_circle(Vector2.ZERO, 4, Color.WHITE)
			"bind":    # atadura de luz (homenaje): esfera blanca con anillos
				draw_circle(Vector2.ZERO, 14, Color(1, 1, 0.85, 0.35))
				draw_circle(Vector2.ZERO, 9, Color(1, 1, 0.9))
				draw_arc(Vector2.ZERO, 16, t * 8.0, t * 8.0 + 4.0, 16, Color(1, 0.9, 0.5), 2.0)
			"ram":   # carnero de la forja (homenaje): cabeza con cuernos enroscados, de metal al rojo
				draw_set_transform(Vector2.ZERO, 0.0, Vector2(k * signf(vel.x if vel.x != 0.0 else 1.0), k))
				U.ell(self, Vector2(-30, 6), Vector2(46, 26), M_DARK)
				U.ell(self, Vector2(-30, 2), Vector2(42, 22), M_MID)
				U.ell(self, Vector2(14, -6), Vector2(22, 18), M_LIGHT)
				draw_arc(Vector2(6, -14), 16, -PI * 0.2, PI * 1.3, 16, Color(1, 0.55, 0.2), 7.0)
				draw_arc(Vector2(6, -14), 9, -PI * 0.2, PI * 1.3, 12, M_SHINE, 3.0)
				draw_circle(Vector2(26, -8), 3, Color(1, 0.5, 0.15))
				for j in 4:
					draw_line(Vector2(-60 - j * 10, -10 + j * 8), Vector2(-90 - j * 14, -14 + j * 8), Color(1, 0.55, 0.2, 0.6), 4.0)
			"bullet":
				draw_line(Vector2(-10, 0), Vector2(6, 0), Color(1, 0.85, 0.5, 0.6), 4.0)
				draw_circle(Vector2(6, 0), 3.5, M_SHINE)
			_:
				draw_circle(Vector2.ZERO, r, Color(c, 0.35))
				draw_circle(Vector2.ZERO, r * 0.6, c)
		draw_set_transform(Vector2.ZERO)


# ====================================================================================
# ZONA CON AVISO (bombas, golpes al piso, rayos, tentáculos, explosiones, lengua...)
# ====================================================================================

class Zone extends LHazard:
	var style := "boom"        ## boom bomb slam bolt tentacle tongue snap spin silk claw shriek spark
	var shape := "circle"      ## circle | line | ring
	var r := 70.0
	var r_in := 0.0            ## ring: radio interior seguro
	var to := Vector2.ZERO     ## line: punto final (relativo)
	var width := 40.0
	var warn := 0.8
	var active := 0.25
	var dmg := 2
	var unblockable := true
	var follow: Node2D         ## la zona sigue a este nodo (giro del boss)
	var col := DANGER
	var t := 0.0
	var _hit_done := false
	var _seed := 0

	func _ready() -> void:
		z_index = 0 if style != "bolt" else 6
		_seed = randi()

	func _inside() -> bool:
		match shape:
			"line":
				return player_ok() and U.seg_dist(player_feet(), global_position, global_position + to) < width * 0.5 + 8.0
			"ring":
				if not player_ok():
					return false
				var d := player_feet() - global_position
				var l := Vector2(d.x, d.y * 2.0).length()
				return l < r and l > r_in
			_:
				return feet_in(global_position, r)

	func _process(delta: float) -> void:
		t += delta
		if follow and is_instance_valid(follow):
			global_position = follow.global_position
		if t >= warn and t < warn + active:
			if not _hit_done:
				_hit_done = true
				_impact()
			for v in victims():
				_victim = v
				if dmg > 0 and _inside() and first_hit():
					hurt(dmg, unblockable)
			_victim = null
		if t > warn + active + 0.45:
			queue_free()
		queue_redraw()

	## Efecto de grokbot para cada estilo de zona: [hoja, tamaño, duración, ancla abajo, cuadros].
	func _fx_for() -> Array:
		match style:
			"boom", "bomb":
				return ["boom", r * 2.6, 0.6, false, Vector2i(0, 7)]
			"slam", "shriek":
				return ["slam", r * 2.4, 0.6, false, Vector2i(0, 7)]
			"bolt":
				return ["bolt", maxf(300.0, r * 4.0), 0.5, true, Vector2i(0, 7)]
			"tentacle", "spike":
				return ["spikes", r * 2.0, active + 0.45, true, Vector2i(0, 7)]
			"forge":
				return ["forge", r * 2.4, active + 0.45, true, Vector2i(0, 7)]
			"snap":
				return ["void", r * 2.2, 0.6, false, Vector2i(0, 3)]
		return []

	func _impact() -> void:
		var par := get_parent()
		var fxa := _fx_for()
		if not fxa.is_empty() and shape == "circle" and U.has_fx(fxa[0]):
			FxAnim.play(par, fxa[0], global_position, fxa[1], fxa[2], fxa[3], 6 if style == "bolt" else 2, fxa[4])
			if style in ["boom", "bomb", "slam", "shriek"]:
				Epic.cam_punch(get_tree(), 0.035, 0.16)
			return
		match style:
			"boom", "bomb":
				LFx.burst(par, global_position, Color(1, 0.7, 0.3), 22, 380.0)
				LFx.ring(par, global_position, Color(1, 0.8, 0.4), r * 1.4, 0.4, 8.0)
				Epic.scorch(par, global_position, Color(1, 0.5, 0.2), r * 0.7, 2.0)
				Epic.cam_punch(get_tree(), 0.03, 0.15)
			"slam", "shriek":
				LFx.ring(par, global_position, M_SHINE, r * 1.3, 0.45, 10.0)
				GameFeel.dust(par, global_position, 10, Vector2.ZERO, 6.0, Vector2(r * 0.6, 8))
				Epic.cam_punch(get_tree(), 0.04, 0.18)
			"bolt":
				LFx.burst(par, global_position, Color(0.7, 0.85, 1.0), 16, 340.0)
				Epic.scorch(par, global_position, Color(0.5, 0.7, 1.0), r * 0.6, 1.6)
			"tentacle", "spike", "claw":
				LFx.shards(par, global_position, M_LIGHT, 8, 260.0, 5.0)
			"forge":
				LFx.burst(par, global_position, Color(1, 0.55, 0.15), 14, 300.0)
				Epic.scorch(par, global_position, Color(1, 0.45, 0.1), r * 0.7, 1.6)
			"snap":
				LFx.burst(par, global_position, Color(0.75, 0.65, 0.5), 14, 120.0, 0.0, 1.2)
			_:
				LFx.burst(par, global_position, M_SHINE, 12, 260.0)

	func _draw() -> void:
		var k := clampf(t / maxf(0.01, warn), 0.0, 1.0)
		var on := t >= warn and t < warn + active + 0.3
		var fade := 1.0 if t < warn + active else clampf(1.0 - (t - warn - active) / 0.45, 0.0, 1.0)
		# aviso
		if t < warn and U.has_fx("warn") and style != "bomb":
			var wf := int(k * 6.0) if k < 1.0 else 6
			if k > 0.85:
				wf = 6 + int(t * 12.0) % 2
			match shape:
				"line":
					var steps := maxi(1, int(to.length() / maxf(24.0, width)))
					for i in steps + 1:
						U.fx(self, "warn", wf, to * (float(i) / steps), width * 1.6, 0.0, Color(1, 1, 1, 0.75))
				"ring":
					U.fx(self, "warn", wf, Vector2.ZERO, r * 2.0, 0.0, Color(1, 1, 1, 0.8))
				_:
					U.fx(self, "warn", wf, Vector2.ZERO, r * 2.0 * (0.4 + 0.6 * k), 0.0, Color(1, 1, 1, 0.8))
			return
		if t < warn:
			match shape:
				"line":
					var n := to.orthogonal().normalized() * width * 0.5
					draw_colored_polygon(PackedVector2Array([n, to + n, to - n, -n]), Color(col, 0.12 + 0.2 * k))
					draw_polyline(PackedVector2Array([n, to + n, to - n, -n, n]), Color(col, 0.4 + 0.5 * k), 2.0)
				"ring":
					U.ell(self, Vector2.ZERO, Vector2(r, r * 0.5), Color(col, 0.1 + 0.18 * k))
					U.ell(self, Vector2.ZERO, Vector2(r_in, r_in * 0.5), Color(0.2, 1.0, 0.4, 0.12))
					U.ell_line(self, Vector2.ZERO, Vector2(r, r * 0.5), Color(col, 0.5 + 0.5 * k))
				_:
					U.ell(self, Vector2.ZERO, Vector2(r, r * 0.5) * (0.3 + 0.7 * k), Color(col, 0.14 + 0.22 * k))
					U.ell_line(self, Vector2.ZERO, Vector2(r, r * 0.5), Color(col, 0.45 + 0.5 * k))
			if style == "bomb":
				# bomba redonda con mecha (homenaje) que cae y parpadea
				var y := -18.0 if k > 0.25 else lerpf(-300.0, -18.0, k / 0.25)
				draw_circle(Vector2(0, y), 15, M_LINE)
				draw_circle(Vector2(0, y), 13, M_MID if fmod(t, 0.3 - 0.2 * k) > 0.08 else Color(1, 0.4, 0.3))
				draw_circle(Vector2(-4, y - 4), 4, M_SHINE)
				draw_line(Vector2(4, y - 12), Vector2(9, y - 20), Color(0.5, 0.4, 0.3), 2.0)
				draw_circle(Vector2(9, y - 21), 3 + randf() * 2.0, Color(1, 0.8, 0.3))
			return
		if not on:
			return
		# efecto de grokbot: los de un punto los dibuja FxAnim (_impact); aquí los de línea y el giro
		var ka := clampf((t - warn) / (active + 0.3), 0.0, 0.999)
		if style == "spin" and U.fx(self, "slash", int(ka * 8.0), Vector2(0, -20), r * 2.2, t * 14.0, Color(1, 1, 1, fade), false, false, 0.5):
			U.fx(self, "slash", int(ka * 8.0), Vector2(0, -20), r * 1.8, t * 14.0 + PI, Color(1, 1, 1, fade * 0.8), false, false, 0.5)
			return
		if style in ["claw", "silk"] and U.fx(self, "slash", int(ka * 8.0), to * 0.5, to.length() * 1.15, to.angle(), Color(1, 1, 1, fade)):
			return
		if style == "spark" and U.fx_beam(self, 4 + int(t * 20.0) % 4, to, width * 1.3, Color(1, 1, 1, fade)):
			return
		if shape == "circle" and not _fx_for().is_empty() and U.has_fx(_fx_for()[0]):
			return
		# el resto (anillos, líneas y círculos sin hoja propia) también con arte de grokbot
		if style not in ["tongue", "tentacle", "spike", "forge", "bolt"]:
			if shape == "ring" and U.fx(self, "slam", int(ka * 8.0), Vector2.ZERO, r * 2.3, 0.0, Color(1, 1, 1, fade)):
				return
			if shape == "line" and U.fx_beam(self, 4 + int(t * 20.0) % 4, to, width * 1.2, Color(1, 1, 1, fade)):
				return
			if shape == "circle" and U.fx(self, "splash", int(ka * 8.0), Vector2.ZERO, r * 2.2, 0.0, Color(1, 1, 1, fade)):
				return
		match style:
			"bolt":
				U.zig(self, Vector2(0, -620), Vector2.ZERO, Color(0.75, 0.88, 1.0, fade), 7.0, _seed + int(t * 30.0))
				U.ell(self, Vector2.ZERO, Vector2(r, r * 0.5), Color(0.7, 0.85, 1.0, 0.35 * fade))
			"tentacle", "spike":
				for i in 5:
					var a := TAU * i / 5.0 + _seed
					var base := Vector2(cos(a) * r * 0.5, sin(a) * r * 0.25)
					var h := (70.0 + 25.0 * (i % 2)) * clampf((t - warn) / 0.12, 0.0, 1.0) * fade
					draw_colored_polygon(PackedVector2Array([base + Vector2(-8, 0), base + Vector2(8, 0), base + Vector2(2, -h)]), M_MID)
					draw_line(base + Vector2(-2, -4), base + Vector2(1, -h * 0.9), M_SHINE, 2.0)
			"forge":
				var hh := 60.0 * clampf((t - warn) / 0.1, 0.0, 1.0) * fade
				draw_colored_polygon(PackedVector2Array([Vector2(-r * 0.5, 0), Vector2(r * 0.5, 0), Vector2(r * 0.2, -hh), Vector2(-r * 0.25, -hh * 0.8)]), Color(0.4, 0.38, 0.42, fade))
				U.ell(self, Vector2.ZERO, Vector2(r, r * 0.5), Color(1, 0.45, 0.1, 0.5 * fade))
			"tongue":
				var e := to * clampf((t - warn) / 0.1, 0.0, 1.0)
				draw_line(Vector2.ZERO, e, Color(0.55, 0.57, 0.62, fade), width * 0.6)
				draw_line(Vector2.ZERO, e, Color(0.85, 0.87, 0.9, fade), width * 0.25)
			"claw", "silk":
				var n2 := to.orthogonal().normalized() * width * 0.5
				for j in 3:
					var off := n2 * (j - 1) * 0.6
					draw_line(off, to + off, Color(M_SHINE, fade), 4.0)
			"spin":
				U.ell_line(self, Vector2.ZERO, Vector2(r, r * 0.5), Color(M_SHINE, fade), 10.0)
				U.ell_line(self, Vector2.ZERO, Vector2(r * 0.85, r * 0.42), Color(0.75, 1.0, 0.8, fade * 0.7), 5.0)
			"snap":
				for i in 12:
					var p := Vector2(randf_range(-r, r), randf_range(-r * 0.5, r * 0.5))
					draw_rect(Rect2(p, Vector2(3, 3)), Color(0.75, 0.65, 0.5, fade))
			"spark":
				var n3 := to.orthogonal().normalized() * width * 0.5
				draw_colored_polygon(PackedVector2Array([n3, to + n3, to - n3, -n3]), Color(1, 1, 0.85, 0.85 * fade))
			_:
				if shape == "line":
					var n4 := to.orthogonal().normalized() * width * 0.5
					draw_colored_polygon(PackedVector2Array([n4, to + n4, to - n4, -n4]), Color(M_SHINE, 0.6 * fade))
				elif shape == "ring":
					U.ell_line(self, Vector2.ZERO, Vector2(r, r * 0.5), Color(M_SHINE, fade), 8.0)
				else:
					U.ell(self, Vector2.ZERO, Vector2(r, r * 0.5), Color(1, 0.85, 0.6, 0.45 * fade))


# ====================================================================================
# RAYO LARGO (chispa final, rifle de precisión, rayo del pecho)
# ====================================================================================

class Beam extends LHazard:
	var style := "spark"       ## spark | sniper | unibeam
	var angle := 0.0
	var sweep := 0.0           ## radianes que barre mientras dispara
	var length := 1500.0
	var width := 60.0
	var charge := 0.9
	var dur := 1.0
	var dmg := 2
	var aim: Node2D            ## sniper: sigue al jugador mientras apunta
	var unblockable := true
	var t := 0.0
	var _a0 := 0.0

	func _ready() -> void:
		z_index = 7
		_a0 = angle

	func _end() -> Vector2:
		return Vector2.RIGHT.rotated(angle) * length

	func _process(delta: float) -> void:
		t += delta
		if t < charge * 0.75 and aim and is_instance_valid(aim):
			angle = lerp_angle(angle, (aim.global_position + Vector2(0, -30) - global_position).angle(), minf(1.0, delta * 8.0))
			_a0 = angle
		if t >= charge:
			var k := clampf((t - charge) / maxf(0.01, dur), 0.0, 1.0)
			angle = _a0 + sweep * k
			for v in victims():
				_victim = v
				if dmg > 0 and player_ok() and U.seg_dist(player_body(), global_position, global_position + _end()) < width * 0.5 + 10.0 and cd_ok("beam", 0.45):
					if not unblockable and parried():
						_who().call("take_hit", dmg, global_position, false)
					else:
						hurt(dmg, unblockable)
			_victim = null
		if t > charge + dur + 0.3:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var e := _end()
		var n := e.orthogonal().normalized()
		if U.has_fx("beam"):
			if t < charge:
				var kc := t / charge
				# línea de mira fina (aviso) + orbe que se carga en la boca
				if U.has_fx("warn"):
					var steps := int(length / 60.0)
					for i in range(1, steps):
						if i % 2 == 0:
							U.fx(self, "warn", 6, e * (float(i) / steps), 26.0 + 20.0 * kc, 0.0, Color(1, 1, 1, 0.35 + 0.5 * kc))
				U.fx(self, "beam", int(kc * 3.99), Vector2.ZERO, 40.0 + 60.0 * kc)
				return
			var fade2 := clampf(1.0 - (t - charge - dur) / 0.3, 0.0, 1.0)
			var w2 := width * (0.45 if style == "sniper" else 1.3) * (0.7 + 0.3 * fade2)
			U.fx_beam(self, 4 + int(t * 20.0) % 4, e, w2, Color(1, 1, 1, fade2))
			U.fx(self, "beam", 3, Vector2.ZERO, width * 1.6 * fade2, 0.0, Color(1, 1, 1, fade2))
			return
		if t < charge:
			var k := t / charge
			var w := 2.0 if style == "sniper" else 3.0 + 6.0 * k
			draw_line(Vector2.ZERO, e, Color(1, 0.2, 0.15, 0.35 + 0.6 * k), w)
			if style != "sniper":
				draw_colored_polygon(PackedVector2Array([n * width * 0.5, e + n * width * 0.5, e - n * width * 0.5, -n * width * 0.5]), Color(1, 0.3, 0.2, 0.08 + 0.12 * k))
			draw_circle(Vector2.ZERO, 8 + 18 * k, Color(1, 1, 0.9, 0.3 + 0.5 * k))
			return
		var fade := clampf(1.0 - (t - charge - dur) / 0.3, 0.0, 1.0)
		var flick := 1.0 + 0.12 * sin(t * 60.0)
		match style:
			"sniper":
				draw_line(Vector2.ZERO, e, Color(1, 0.95, 0.8, fade), 10.0 * fade)
				draw_line(Vector2.ZERO, e, Color(1, 1, 1, fade), 4.0)
			"unibeam":
				for i in 3:
					var ww := width * flick * (1.0 - i * 0.3)
					draw_colored_polygon(PackedVector2Array([n * ww * 0.5, e + n * ww * 0.5, e - n * ww * 0.5, -n * ww * 0.5]), Color([Color(0.5, 0.8, 1.0), Color(0.75, 0.9, 1.0), Color.WHITE][i], 0.5 * fade + i * 0.15))
			_:
				# chispa final (homenaje): rayo blanco con bordes de colores
				var cols := [Color(1, 0.4, 0.8), Color(1, 0.95, 0.5), Color(0.6, 1, 1), Color.WHITE]
				for i in 4:
					var ww2 := width * flick * (1.25 - i * 0.3)
					draw_colored_polygon(PackedVector2Array([n * ww2 * 0.5, e + n * ww2 * 0.5, e - n * ww2 * 0.5, -n * ww2 * 0.5]), Color(cols[i], (0.35 + i * 0.2) * fade))
		draw_circle(Vector2.ZERO, width * 0.6 * fade, Color(1, 1, 1, 0.8 * fade))


# ====================================================================================
# ZONA QUE RALENTIZA (trampa, telaraña) o HUMO (velo del crepúsculo)
# ====================================================================================

class SlowField extends LHazard:
	var style := "trap"     ## trap | web | smoke | singular
	var r := 70.0
	var life := 4.0
	var slow := 0.45
	var t := 0.0
	var _slowed: Dictionary = {}

	func _ready() -> void:
		z_index = 0 if style != "smoke" else 9

	func _process(delta: float) -> void:
		t += delta
		if style != "smoke":
			for v in CoopBoss_targets():
				_victim = v
				var inside := feet_in(global_position, r)
				var id := (v as Node).get_instance_id()
				if inside and not _slowed.has(id) and float(v.get("speed_mult")) > 0.0:
					_slowed[id] = v
					v.set("speed_mult", slow)
				elif not inside and _slowed.has(id):
					_slowed.erase(id)
					v.set("speed_mult", 1.0)
			_victim = null
		if t > life:
			_release()
			queue_free()
		queue_redraw()

	func CoopBoss_targets() -> Array:
		return victims()

	func _release() -> void:
		for id in _slowed:
			var v: Node = _slowed[id]
			if is_instance_valid(v):
				v.set("speed_mult", 1.0)
		_slowed.clear()

	func _exit_tree() -> void:
		_release()

	func _draw() -> void:
		var a := clampf(minf(t / 0.25, (life - t) / 0.4), 0.0, 1.0)
		var fr := 0
		match style:
			"web", "trap":
				if style == "web" and U.has_fx("web"):
					fr = int(t / 0.08) if t < 0.32 else (4 + int(t * 6.0) % 2)
					if life - t < 0.3:
						fr = 6 if life - t > 0.15 else 7
					U.fx(self, "web", fr, Vector2.ZERO, r * 2.2, 0.0, Color(1, 1, 1, a))
					return
			"smoke":
				if U.fx(self, "void", int(t * 8.0) % 4, Vector2(0, -20), r * 2.4, 0.0, Color(1, 1, 1, a * 0.9)):
					return
			"singular":
				if U.fx(self, "void", 4 + int(t * 10.0) % 4, Vector2(0, -10), r * 1.6, 0.0, Color(1, 1, 1, a)):
					return
		match style:
			"web":
				for i in 8:
					var an := TAU * i / 8.0
					draw_line(Vector2.ZERO, Vector2(cos(an) * r, sin(an) * r * 0.5), Color(0.95, 0.95, 1.0, 0.7 * a), 1.5)
				for j in 3:
					U.ell_line(self, Vector2.ZERO, Vector2(r, r * 0.5) * (0.35 + j * 0.3), Color(0.95, 0.95, 1.0, 0.6 * a), 1.2)
			"smoke":
				for i in 9:
					var an2 := TAU * i / 9.0 + t * 0.4
					draw_circle(Vector2(cos(an2) * r * 0.5, sin(an2) * r * 0.25 - 20.0), r * 0.55, Color(0.25, 0.22, 0.3, 0.55 * a))
			"singular":
				U.ell(self, Vector2.ZERO, Vector2(r, r * 0.5), Color(1, 0.95, 0.6, 0.18 * a))
				U.ell_line(self, Vector2.ZERO, Vector2(r, r * 0.5), Color(1, 0.9, 0.5, 0.8 * a), 3.0)
				draw_circle(Vector2(0, -10 + sin(t * 4.0) * 4.0), 12, Color(1, 1, 0.85, a))
			_:
				U.ell(self, Vector2.ZERO, Vector2(r, r * 0.5), Color(0.3, 0.75, 1.0, 0.16 * a))
				U.ell_line(self, Vector2.ZERO, Vector2(r, r * 0.5), Color(0.5, 0.85, 1.0, 0.8 * a), 2.0)
				draw_rect(Rect2(-10, -16, 20, 16), M_MID)
				draw_circle(Vector2(0, -16), 5, Color(0.4, 0.9, 1.0, 0.6 + 0.4 * sin(t * 6.0)))


# ====================================================================================
# ESBIRRO: zombi de metal líquido (horda)
# ====================================================================================

class Zombie extends Node2D:
	var boss: Node2D
	var arena: Rect2
	var hp := 3
	var t := 0.0
	var _cd := 0.8
	var _rise := 0.0
	var _dead := false

	func _ready() -> void:
		add_to_group("enemies")
		add_to_group("boss_minion")
		z_index = 2
		U.add_hurtbox(self, Vector2(30, 52), Vector2(0, -26))
		GameFeel.add_shadow(self, Vector2(0, -1), Vector2(14, 5))

	func lock_point() -> Vector2:
		return global_position + Vector2(0, -30)

	func take_hit(amount: int, from: Vector2) -> void:
		if _dead:
			return
		hp -= amount
		GameFeel.flash(self, 0.1, Color.WHITE)
		global_position += (global_position - from).normalized() * 10.0
		if hp <= 0:
			die()

	func die() -> void:
		if _dead:
			return
		_dead = true
		remove_from_group("enemies")
		LFx.shards(get_parent(), global_position + Vector2(0, -20), M_LIGHT, 8, 220.0, 4.0)
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2(1.6, 0.1), 0.3)
		tw.tween_callback(queue_free)

	func _process(delta: float) -> void:
		t += delta
		_rise = minf(1.0, _rise + delta * 1.5)
		queue_redraw()
		if _dead or _rise < 1.0 or not is_instance_valid(boss):
			return
		var tg: Node2D = null
		var best := 1.0e9
		for p in get_tree().get_nodes_in_group("player"):
			if is_instance_valid(p) and not bool(p.get("coop_ko")):
				var d := (p as Node2D).global_position.distance_to(global_position)
				if d < best:
					best = d
					tg = p
		if tg == null:
			return
		var to := tg.global_position - global_position
		if to.length() > 30.0:
			global_position += to.normalized() * 48.0 * delta
		_cd -= delta
		if to.length() < 40.0 and _cd <= 0.0:
			_cd = 1.3
			tg.call("take_hit", 1, global_position, false)
		if arena.size != Vector2.ZERO:
			global_position = global_position.clamp(arena.position + Vector2(20, 40), arena.end - Vector2(20, 10))

	func _draw() -> void:
		var h := 54.0 * _rise
		var sway := sin(t * 3.0) * 3.0
		if U.spr(self, "zombie_%d" % (int(t * 4.0) % 2), Vector2(0, -h * 0.5), 1.0, 0.0, Color(1, 1, 1, _rise)):
			return
		U.metal(self, PackedVector2Array([Vector2(-10, 0), Vector2(10, 0), Vector2(12 + sway, -h * 0.7), Vector2(-12 + sway, -h * 0.7)]))
		draw_circle(Vector2(sway, -h * 0.82), 10 * _rise, M_MID)
		draw_circle(Vector2(sway - 3, -h * 0.86), 4 * _rise, M_SHINE)
		draw_line(Vector2(sway + 8, -h * 0.6), Vector2(sway + 24, -h * 0.55), M_MID, 5.0)
		draw_line(Vector2(sway - 8, -h * 0.6), Vector2(sway + 18, -h * 0.5), M_MID, 5.0)


# ====================================================================================
# CONGELAR: extintor de CO2 -> bote que vuela al boss -> nube helada
# ====================================================================================

## Extintor de CO2 del laboratorio. Golpéalo: lanza un bote de CO2 a donde está el boss; si la nube lo
## atrapa, se CONGELA. Se recarga en RELOAD segundos.
class Extinguisher extends Node2D:
	const RELOAD := 11.0
	var boss: Node2D
	var charge := 1.0
	var t := 0.0
	var _hit_flash := 0.0

	func _ready() -> void:
		z_index = 1
		U.add_hurtbox(self, Vector2(36, 64), Vector2(0, -32))
		GameFeel.add_shadow(self, Vector2(0, -1), Vector2(16, 5))
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(26, 12)
		cs.shape = sh
		cs.position = Vector2(0, -5)
		body.add_child(cs)
		add_child(body)

	func ready_now() -> bool:
		return charge >= 1.0

	func take_hit(_amount: int, _from: Vector2) -> void:
		_hit_flash = 1.0
		if not ready_now() or not is_instance_valid(boss) or not boss.has_method("frost_target"):
			return
		charge = 0.0
		var target: Vector2 = boss.call("frost_target")
		var c := Canister.new()
		c.boss = boss
		c.from = global_position + Vector2(0, -50)
		c.to = target
		get_parent().add_child(c)
		LFx.burst(get_parent(), global_position + Vector2(0, -50), ICE, 18, 260.0)
		GameFeel.dust(get_parent(), global_position, 6, Vector2.ZERO, 5.0, Vector2(20, 5))

	func _process(delta: float) -> void:
		t += delta
		charge = minf(1.0, charge + delta / RELOAD)
		_hit_flash = maxf(0.0, _hit_flash - delta * 4.0)
		queue_redraw()

	func _draw() -> void:
		var ok := ready_now()
		if not U.spr(self, "extinguisher" if ok else "extinguisher_empty", Vector2(0, -32), 1.0, 0.0):
			draw_rect(Rect2(-13, -58, 26, 58), Color(0.75, 0.12, 0.1) if ok else Color(0.4, 0.2, 0.2))
			draw_rect(Rect2(-13, -58, 26, 58), M_LINE, false, 2.0)
			draw_rect(Rect2(-9, -54, 6, 48), Color(1, 0.5, 0.45, 0.6))
			draw_rect(Rect2(-6, -68, 12, 10), Color(0.15, 0.15, 0.17))
			draw_line(Vector2(6, -64), Vector2(18, -50), Color(0.1, 0.1, 0.1), 3.0)
			draw_rect(Rect2(-10, -36, 20, 12), Color(0.95, 0.95, 0.9))
			U.text(self, Vector2(-10, -26), "CO2", 9, Color(0.1, 0.1, 0.12), 20, HORIZONTAL_ALIGNMENT_CENTER)
		if _hit_flash > 0.0:
			draw_rect(Rect2(-15, -70, 30, 70), Color(1, 1, 1, 0.5 * _hit_flash))
		# indicador de carga
		draw_rect(Rect2(-18, 6, 36, 5), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(-17, 7, 34 * charge, 3), ICE if ok else Color(0.4, 0.6, 0.8))
		if ok:
			var y := -88.0 + sin(t * 5.0) * 3.0
			U.text(self, Vector2(-60, y), "¡GOLPÉAME!", 11, Color(ICE, 0.6 + 0.4 * sin(t * 6.0)), 120, HORIZONTAL_ALIGNMENT_CENTER)


class Canister extends Node2D:
	var boss: Node2D
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var time := 0.55
	var t := 0.0

	func _ready() -> void:
		z_index = 8
		global_position = from

	func _process(delta: float) -> void:
		t += delta
		var k := clampf(t / time, 0.0, 1.0)
		global_position = from.lerp(to, k) + Vector2(0, -sin(k * PI) * 120.0)
		if k >= 1.0:
			var cl := FrostCloud.new()
			cl.boss = boss
			get_parent().add_child(cl)
			cl.global_position = to
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		if U.spr(self, "canister", Vector2.ZERO, 1.0, t * 14.0):
			draw_circle(Vector2(0, 0), 10, Color(ICE, 0.25))
			return
		draw_set_transform(Vector2.ZERO, t * 14.0)
		draw_rect(Rect2(-6, -10, 12, 20), Color(0.85, 0.9, 0.95))
		draw_rect(Rect2(-6, -10, 12, 20), M_LINE, false, 1.5)
		draw_set_transform(Vector2.ZERO)
		draw_circle(Vector2(0, 0), 10, Color(ICE, 0.25))


## Nube de CO2: si el boss está dentro (o entra mientras dura) se congela.
class FrostCloud extends Node2D:
	var boss: Node2D
	var r := 125.0
	var life := 2.2
	var t := 0.0
	var _done := false

	func _ready() -> void:
		z_index = 9
		if U.has_fx("frost"):
			return
		LFx.ring(get_parent(), global_position, ICE, r * 1.3, 0.45, 10.0)
		LFx.burst(get_parent(), global_position, Color(0.85, 0.95, 1.0), 30, 300.0, 0.3, 0.8)

	func _process(delta: float) -> void:
		t += delta
		if not _done and is_instance_valid(boss) and boss.has_method("try_freeze"):
			var d: Vector2 = boss.global_position - global_position
			if Vector2(d.x, d.y * 2.0).length() < r + 30.0:
				if bool(boss.call("try_freeze")):
					_done = true
		if t > life:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		if U.fx(self, "frost", mini(6, int(t / life * 7.0)), Vector2(0, -24), r * 2.2, 0.0, Color(1, 1, 1, clampf((life - t) / 0.4, 0.0, 1.0))):
			return
		var a := clampf(minf(t / 0.15, (life - t) / 0.5), 0.0, 1.0)
		for i in 10:
			var an := TAU * i / 10.0 + t * 0.6
			var rr := r * (0.55 + 0.1 * sin(t * 3.0 + i))
			draw_circle(Vector2(cos(an) * rr * 0.7, sin(an) * rr * 0.32 - 18.0), r * 0.4, Color(0.85, 0.95, 1.0, 0.32 * a))
		U.ell_line(self, Vector2.ZERO, Vector2(r, r * 0.5), Color(ICE, 0.6 * a), 2.0)


# ====================================================================================
# GOTAS: memoria que se le escapa. Vuelven a él para curarlo si no las destruyes.
# ====================================================================================

class Droplet extends Node2D:
	var boss: Node2D
	var vel := Vector2.ZERO
	var t := 0.0
	var _dead := false
	const SPEED := 70.0
	const DELAY := 0.8

	func _ready() -> void:
		z_index = 1
		add_to_group("leak_drop")
		U.add_hurtbox(self, Vector2(26, 20), Vector2(0, -6))

	func take_hit(_a: int, _f: Vector2) -> void:
		pop(true)

	func pop(by_player: bool) -> void:
		if _dead:
			return
		_dead = true
		remove_from_group("leak_drop")
		FxAnim.play(get_parent(), "splash", global_position, 50.0, 0.4)
		if by_player:
			if not U.has_fx("splash"):
				LFx.burst(get_parent(), global_position, M_SHINE, 8, 160.0)
			Epic.word(get_parent(), global_position + Vector2(0, -20), "LIBERADA", Color(0.7, 1.0, 0.8), 14, 0.6)
		queue_free()

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
		if _dead:
			return
		if t < DELAY:
			global_position += vel * delta
			vel *= 0.9
			return
		for p in get_tree().get_nodes_in_group("player"):
			if is_instance_valid(p) and not bool(p.get("coop_ko")) and (p as Node2D).global_position.distance_to(global_position) < 26.0:
				pop(true)
				return
		if not is_instance_valid(boss) or str(boss.get("state")) == "dead":
			pop(false)
			return
		var to: Vector2 = boss.global_position - global_position
		if to.length() < 24.0:
			if boss.has_method("absorb_drop"):
				boss.call("absorb_drop")
			pop(false)
			return
		global_position += to.normalized() * SPEED * delta

	func _draw() -> void:
		if U.spr(self, "drop", Vector2(0, -6), 1.0 + sin(t * 10.0) * 0.12):
			return
		var w := 9.0 + sin(t * 10.0) * 2.0
		U.ell(self, Vector2.ZERO, Vector2(w + 3, 5), M_LINE)
		U.ell(self, Vector2(0, -1), Vector2(w, 4), M_MID)
		U.ell(self, Vector2(-2, -2), Vector2(w * 0.4, 1.6), M_SHINE)


# ====================================================================================
# Reemplazos de los efectos genéricos (Epic.ring/burst/shards) por los de grokbot
# ====================================================================================

class LFx extends RefCounted:
	## Onda: el golpe al piso de grokbot (sin escombros grandes: cuadros 0-3). Verde = Sudo (se deja el genérico).
	static func ring(parent: Node, at: Vector2, col: Color, max_r: float = 220.0, life: float = 0.5, width: float = 10.0) -> void:
		if col.g > col.r + 0.25 or FxAnim.play(parent, "slam", at, max_r * 1.1, life + 0.15, false, 3, Vector2i(0, 3)) == null:
			Epic.ring(parent, at, col, max_r, life, width)

	## Chispas: explosión (colores cálidos), escarcha (hielo) o salpicadura de metal.
	static func burst(parent: Node, at: Vector2, col: Color, count: int = 18, speed: float = 320.0, up_bias: float = 0.6, life: float = 0.7) -> void:
		var sheet := "splash"
		if col.r > col.b + 0.25:
			sheet = "boom"
		elif col.b > col.r + 0.12 and col.g > 0.8:
			sheet = "frost"
		if col.g > col.r + 0.25 or FxAnim.play(parent, sheet, at, clampf(speed * 0.4 + count * 2.0, 60.0, 220.0), life, false, 8) == null:
			Epic.burst(parent, at, col, count, speed, up_bias, life)

	static func shards(parent: Node, at: Vector2, col: Color, count: int = 10, speed: float = 380.0, size: float = 7.0) -> void:
		var ice := col.b > col.r + 0.1
		var f := FxAnim.play(parent, "frost" if ice else "splash", at, clampf(speed * 0.45, 80.0, 260.0), 0.5, false, 8, Vector2i(5, 7) if ice else Vector2i(1, 6))
		if f == null:
			Epic.shards(parent, at, col, count, speed, size)


# ====================================================================================
# EFECTO ANIMADO SUELTO: reproduce una hoja de 8 cuadros una vez y se borra
# ====================================================================================

class FxAnim extends Node2D:
	var fx_name := "splash"
	var size := 120.0
	var dur := 0.5
	var from := 0
	var to := 7
	var ground := false
	var rot := 0.0
	var col := Color.WHITE
	var t := 0.0

	static func play(parent: Node, name: String, at: Vector2, size_px: float, d: float = 0.5, ground_anchor: bool = false, z: int = 8, frames: Vector2i = Vector2i(0, 7)) -> Node2D:
		if not U.has_fx(name) or parent == null:
			return null
		var f := FxAnim.new()
		f.fx_name = name
		f.size = size_px
		f.dur = d
		f.ground = ground_anchor
		f.from = frames.x
		f.to = frames.y
		f.z_index = z
		parent.add_child(f)
		f.global_position = at
		return f

	func _process(delta: float) -> void:
		t += delta
		if t >= dur:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var fr := from + int(clampf(t / dur, 0.0, 0.999) * float(to - from + 1))
		U.fx(self, fx_name, fr, Vector2.ZERO, size, rot, col, false, ground)


# ====================================================================================
# CUERPO DEL BOSS (provisional por código): figura humanoide de metal líquido
# ====================================================================================

## Formas: "base" (sin copiar nada), "heroe", "agente", "campeon", "aguijon", "vengador", "bio", "legend" (final).
class Body extends Node2D:
	var form := "base"
	var melt := 0.0          ## 0 de pie, 1 charco
	var glow := 0.0          ## brillo blanco (transformación)
	var frozen := 0.0        ## 0..1 congelado (azul, con escarcha)
	var arm_r := 0.15        ## ángulo del brazo derecho (0 = abajo)
	var arm_l := -0.15
	var lean := 0.0
	var walk := 0.0
	var mood := 0            ## 0 normal, 1 ataque (ojos rojos), 2 dolor
	var invisible := 0.0     ## velo: 1 = casi transparente
	var shield_up := 0.0     ## resplandor: domo de gema
	var weapon_out := true
	var t := 0.0
	var scale_k := 1.0
	var atk := 0             ## pose de ataque del sprite (atk_0..3, ver ATK_POSE en boss_leak.gd)
	var pose := ""           ## pose forzada del sprite ("punch_1", "roar_0"...); "" = automática
	var face := 1.0          ## 1 mira a la derecha, -1 a la izquierda (voltea las poses de ataque)
	var _prev_melt := 0.0
	var _rising := false
	# animación fluida del sprite
	var _cur := ""                 ## pose actual
	var _old_tex: Texture2D        ## pose anterior (se funde con la nueva)
	var _blend := 1.0              ## 0 recién cambió, 1 terminó de fundirse
	var _pop := 0.0                ## estirar/aplastar al cambiar de pose
	var _pose_t := 0.0             ## tiempo en la pose actual
	var _hit := 0.0                ## sacudida al recibir daño
	var _last_gp := Vector2.ZERO
	var _vel := Vector2.ZERO       ## velocidad suavizada (inercia del metal)
	var _ghosts: Array = []        ## estela: [pos global, textura, flip, vida]
	var _drips: Array = []         ## gotas que caen del cuerpo: [pos local, vel y, vida]
	var _drip_cd := 0.6
	# animación de ataque: preparar (coil) → soltar (act) → recuperar; nunca una pose fija
	var wind_atk := -1             ## pose atk_N para prepararse (-1 = respiración agitada con los cuadros de idle)
	var atk_name := ""             ## ataque actual (busca boss_leak_<forma>_<ataque>_0..3 si grokbot los dibujó)
	var _act := 0.0                ## > 0: está soltando el golpe / lanzamiento
	var _act_d := 0.3
	var _wind := 0.0               ## > 0: se está preparando (tiempo que le queda)
	var _wind_d := 0.3
	var _since_act := 9.0          ## tiempo desde el último lanzamiento
	var _snap := false             ## el próximo cambio de cuadro es seco (sin fundido): el golpe se ve de golpe
	var _recover := 0.0

	## Suelta un golpe/lanzamiento: pose de ataque con estocada durante `d` s.
	func act(d: float = 0.3) -> void:
		_act = maxf(_act, d)
		_act_d = maxf(d, 0.12)
		_wind = 0.0
		_since_act = 0.0
		_snap = true
		_pop = 1.0
		_pose_t = 0.0
		var tex := Spr.tex("boss_leak_" + _cur) if _cur != "" else null
		if tex and invisible < 0.5 and melt < 0.5:
			_ghosts.append([global_position - Vector2(face * 14.0, 0), tex, _flip(), 0.12])

	## Se prepara (se encoge, se echa hacia atrás y tiembla) durante `d` s.
	func windup(d: float = 0.35) -> void:
		if _act > 0.05:
			return
		_wind = d
		_wind_d = maxf(d, 0.1)

	## Fase de la animación de ataque: "wind", "act", "follow" (se recupera) o "ready" (en guardia).
	func atk_phase() -> String:
		if _wind > 0.0:
			return "wind"
		if _act > 0.0:
			# el cuadro de SOLTAR se sostiene al menos 0.2 s para que se vea el brazo extendido
			return "act" if (_act_d - _act) < maxf(0.2, _act_d * 0.55) or _act > 0.5 else "follow"
		if _since_act < 0.4:
			return "follow"
		if _since_act < 1.1 or maxf(arm_r, arm_l) > 1.3:
			return "wind"          # se vuelve a preparar para el siguiente lanzamiento
		return "ready"

	## Al terminar el ataque: unos instantes en guardia antes de volver a respirar.
	func recover(d: float = 0.4) -> void:
		_recover = d

	func _process(delta: float) -> void:
		t += delta
		_pose_t += delta
		_act = maxf(0.0, _act - delta)
		_wind = maxf(0.0, _wind - delta)
		_since_act += delta
		_recover = maxf(0.0, _recover - delta)
		if mood != 1:
			_act = 0.0
			_wind = 0.0
		_blend = minf(1.0, _blend + delta / 0.12)
		_pop = move_toward(_pop, 0.0, delta * 5.0)
		_hit = move_toward(_hit, 0.0, delta * 3.0)
		var gp := global_position
		if delta > 0.0 and _last_gp != Vector2.ZERO:
			_vel = _vel.lerp((gp - _last_gp) / delta, minf(1.0, delta * 10.0))
		_last_gp = gp
		# estela cuando se lanza rápido (embestidas, deslizarse)
		for g in _ghosts:
			g[3] -= delta
		_ghosts = _ghosts.filter(func(g: Array) -> bool: return g[3] > 0.0)
		if _vel.length() > 320.0 and melt < 0.5 and invisible < 0.5 and fmod(t, 0.04) < delta:
			var tex := Spr.tex("boss_leak_" + _cur) if _cur != "" else null
			if tex:
				_ghosts.append([gp, tex, _flip(), 0.25])
		# gotas que se le caen
		_drip_cd -= delta
		if _drip_cd <= 0.0 and melt < 0.5 and frozen <= 0.0 and invisible < 0.5:
			_drip_cd = randf_range(0.35, 0.9) / (1.0 + walk * 0.5 + (1.5 if mood == 2 else 0.0))
			_drips.append([Vector2(randf_range(-24, 24), randf_range(-120, -50)) * scale_k, 0.0, 1.0])
		for d in _drips:
			d[1] += 520.0 * delta
			d[0].y = minf(d[0].y + d[1] * delta, 2.0)
			if d[0].y >= 2.0:
				d[2] -= delta * 3.0
		_drips = _drips.filter(func(d: Array) -> bool: return d[2] > 0.0)
		queue_redraw()

	## Llamar cuando recibe daño: sacude y ondula el metal.
	func hurt_wobble() -> void:
		_hit = 1.0

	func _flip() -> bool:
		return face < 0.0 and (mood == 1 or pose.begins_with("punch") or pose.begins_with("clash") or pose == "fly_0") and not _cur.begins_with("base_melt")

	func hand_r() -> Vector2:
		return Vector2(26, -118) + Vector2(0, 46).rotated(-arm_r) * scale_k

	func hand_l() -> Vector2:
		return Vector2(-26, -118) + Vector2(0, 46).rotated(-arm_l) * scale_k

	func _draw() -> void:
		var a := 1.0 - 0.85 * invisible
		var tint := Color(1, 1, 1, a)
		var fz := frozen
		# sprite de grokbot si existe: boss_leak_<forma>_<pose> (pies abajo al centro)
		if _draw_sprite(Color(1, 1, 1, a).lerp(Color(ICE, a), fz * 0.6)):
			_overlays(a)
			return
		var stand := 1.0 - melt
		# charco base (siempre un poco)
		var pw := 34.0 + 50.0 * melt
		U.ell(self, Vector2(0, 0), Vector2(pw + 4, 9 + 4 * melt), Color(M_LINE, a))
		U.ell(self, Vector2(0, -1), Vector2(pw, 7 + 3 * melt), Color(M_MID.lerp(ICE, fz * 0.7), a))
		U.ell(self, Vector2(-pw * 0.3, -3), Vector2(pw * 0.35, 2.5), Color(M_SHINE, a * 0.8))
		if stand <= 0.02:
			_overlays(a)
			return
		draw_set_transform(Vector2(0, 0), 0.0, Vector2(scale_k * (1.0 + melt * 0.6), scale_k * stand))
		var bob := sin(t * 2.2) * 1.5
		var step := sin(t * 10.0) * 6.0 * walk
		var sk := lean * 18.0
		# piernas
		U.metal(self, PackedVector2Array([Vector2(-16 + step, 0), Vector2(-4 + step, 0), Vector2(-4 + sk * 0.3, -62), Vector2(-17 + sk * 0.3, -62)]), tint, fz)
		U.metal(self, PackedVector2Array([Vector2(4 - step, 0), Vector2(16 - step, 0), Vector2(17 + sk * 0.3, -62), Vector2(4 + sk * 0.3, -62)]), tint, fz)
		# torso (más ancho en la forma legendaria)
		var bw := 30.0 if form != "legend" else 40.0
		var top := -128.0 + bob
		U.metal(self, PackedVector2Array([Vector2(-20 + sk * 0.4, -60), Vector2(20 + sk * 0.4, -60), Vector2(bw + sk, top), Vector2(-bw + sk, top)]), tint, fz)
		# pecho: líneas de ondas del metal
		for i in 3:
			var yy := -80.0 - i * 14.0 + sin(t * 3.0 + i) * 2.0
			draw_line(Vector2(-12 + sk * 0.6, yy), Vector2(12 + sk * 0.6, yy - 3), Color(M_SHINE, 0.35 * a), 1.5)
		# capa / accesorios detrás de los brazos
		_accessory_back(sk, top, a)
		# brazos
		var sh_l := Vector2(-bw + 4 + sk, top + 8)
		var sh_r := Vector2(bw - 4 + sk, top + 8)
		_arm(sh_l, arm_l, tint, fz, false)
		_arm(sh_r, arm_r, tint, fz, true)
		# cabeza sin rostro con dos ojos rendija
		var hc := Vector2(sk * 1.1, top - 20)
		draw_circle(hc, 19, Color(M_LINE, a))
		draw_circle(hc, 17, Color(M_MID.lerp(ICE, fz * 0.7), a))
		draw_circle(hc + Vector2(-5, -6), 8, Color(M_LIGHT, a * 0.8))
		draw_circle(hc + Vector2(-7, -8), 3, Color(M_SHINE, a))
		var eye := Color(1, 0.2, 0.15, a) if mood == 1 else Color(0.85, 0.9, 1.0, a)
		draw_line(hc + Vector2(-9, 1), hc + Vector2(-2, 2), eye, 2.5)
		draw_line(hc + Vector2(2, 2), hc + Vector2(9, 1), eye, 2.5)
		_accessory_head(hc, a)
		draw_set_transform(Vector2.ZERO)
		_overlays(a)

	## Elige la pose del sprite: derretirse/subir (hoja base), dolor, ataque, caminar o quieto.
	func _sprite_name() -> String:
		if melt > 0.12:
			if melt < _prev_melt - 0.002:
				_rising = true
			elif melt > _prev_melt + 0.002:
				_rising = false
			_prev_melt = melt
			if melt > 0.7:
				return "base_melt_1"
			return "base_rise_0" if _rising else "base_melt_0"
		_prev_melt = melt
		if pose != "":
			if pose == "fly_0" and Spr.tex("boss_leak_%s_fly_1" % form) != null:
				return "%s_fly_%d" % [form, int(t * 7.0) % 4]
			return "%s_%s" % [form, pose]
		if mood == 2:
			return "%s_hurt_0" % form
		if mood == 0 and _recover > 0.0 and atk_name != "" and Spr.tex("boss_leak_%s_%s_3" % [form, atk_name]) != null:
			return "%s_%s_3" % [form, atk_name]
		if mood == 1:
			var ph := atk_phase()
			# animación propia del ataque (hoja de grokbot): 0 preparar, 1 soltar, 2 seguir, 3 guardia
			if atk_name != "" and Spr.tex("boss_leak_%s_%s_0" % [form, atk_name]) != null:
				var fi: int = {"wind": 0, "act": 1, "follow": 2, "ready": 3}[ph]
				if Spr.tex("boss_leak_%s_%s_%d" % [form, atk_name, fi]) != null:
					return "%s_%s_%d" % [form, atk_name, fi]
			if ph == "act" or ph == "follow" or _vel.length() > 320.0:
				return "%s_atk_%d" % [form, atk]
			if ph == "wind" and wind_atk >= 0:
				return "%s_atk_%d" % [form, wind_atk]
			# preparándose o en guardia: respira rápido (cuadros de idle) listo para el siguiente golpe
			if Spr.tex("boss_leak_%s_idle_1" % form) != null:
				var seq2 := [0, 1, 2, 3, 2, 1]
				var fps := 10.0 if ph == "wind" else 7.0
				return "%s_idle_%d" % [form, seq2[int(t * fps) % 6]]
			return "%s_atk_%d" % [form, atk]
		if walk > 0.2:
			if Spr.tex("boss_leak_%s_walk_2" % form) != null:
				return "%s_walk_%d" % [form, int(t * 9.0 * minf(1.3, walk)) % 4]
			return "%s_walk_%d" % [form, int(t * 6.0) % 2]
		if frozen <= 0.0 and Spr.tex("boss_leak_%s_idle_1" % form) != null:
			# respiración en bucle 0 1 2 3 2 1
			var seq := [0, 1, 2, 3, 2, 1]
			return "%s_idle_%d" % [form, seq[int(t * 5.0) % 6]]
		return "%s_idle_0" % form

	func _draw_sprite(col: Color) -> bool:
		var n := _sprite_name()
		var tex: Texture2D = Spr.tex("boss_leak_" + n)
		if tex == null:
			n = "%s_idle_0" % form
			tex = Spr.tex("boss_leak_" + n)
			if tex == null:
				return false
		if n != _cur:
			# cambio de pose: se funde con la anterior y "rebota" (salvo los cuadros de caminar entre sí)
			var same_group := _cur.rstrip("0123456789") == n.rstrip("0123456789")
			_old_tex = Spr.tex("boss_leak_" + _cur) if _cur != "" else null
			_blend = 0.35 if same_group else 0.0
			if _snap:
				_blend = 1.0
				_snap = false
			if not same_group:
				_pop = 1.0
				_pose_t = 0.0
			_cur = n
		var flip := _flip()
		var fz := frozen
		var alive := 1.0 - fz                      # congelado = rígido
		# respiración (vertical) y paso (rebote + balanceo)
		var breath := sin(t * 2.4) * 0.03 * alive
		var step := 0.0
		var sway := 0.0
		if walk > 0.2:
			step = absf(sin(t * 6.0 * PI / 2.0)) * 4.0 * minf(walk, 1.0)
			sway = sin(t * 6.0 * PI / 2.0) * 0.05 * minf(walk, 1.0)
		# estirar/aplastar: rebote al cambiar de pose, estirarse en el ataque, aplastarse al recibir daño
		var pop := _pop * _pop
		var sx := 1.0 - breath * 0.5 + pop * 0.12 - _hit * 0.1
		var sy := 1.0 + breath - pop * 0.1 + _hit * 0.08
		var ph := atk_phase() if mood == 1 else ""
		var coil := 0.0      # 0..1 preparándose
		var lunge := 0.0     # 0..1 estocada al soltar
		var recoil := 0.0    # vibración mientras sostiene un ataque largo (rayo, giro)
		if ph == "wind":
			coil = 1.0 if _wind <= 0.0 else clampf(1.0 - _wind / _wind_d, 0.0, 1.0)
			coil = 0.35 + 0.65 * coil
		elif ph == "act" or ph == "follow":
			lunge = sin(clampf(_pose_t / 0.3, 0.0, 1.0) * PI) if _pose_t < 0.3 else 0.0
			if _act > 0.5:
				recoil = 1.0
		elif ph == "ready":
			# en guardia: balanceo de peso y respiración agitada
			sx += sin(t * 7.0) * 0.015
			sy += sin(t * 7.0 + 1.0) * 0.02
		sx += lunge * 0.09 + coil * 0.05 * alive
		sy += -lunge * 0.06 - coil * 0.07 * alive
		if pose == "fly_0":
			step = -6.0 - sin(t * 3.0) * 5.0
		# inercia: la parte de arriba se queda atrás al moverse (inclinación del metal)
		var skew := clampf(_vel.x / 900.0, -0.22, 0.22) * alive + sway
		var off := Vector2(0, 6 - step)
		if mood == 1:
			off.x += face * (lunge * 16.0 - coil * 9.0)
			skew += -face * coil * 0.12 + face * lunge * 0.1
			if coil > 0.0:
				off.x += sin(t * 55.0) * 1.6 * coil      # tiembla de tensión
			if recoil > 0.0:
				off += Vector2(sin(t * 60.0), cos(t * 47.0)) * 2.2
			elif ph == "ready":
				off.x += sin(t * 3.5) * 3.0
		if _hit > 0.0:
			off.x += sin(t * 70.0) * 4.0 * _hit
		# estela
		for g in _ghosts:
			var gt: Texture2D = g[1]
			var a: float = clampf(g[3] / 0.25, 0.0, 1.0) * 0.45 * col.a
			_strips(gt, to_local(g[0]) + Vector2(0, 6), Vector2(scale_k, scale_k), 0.0, g[2], Color(0.75, 0.85, 1.0, a), 0.0)
		# ondas del metal: más fuertes al caminar, transformarse o recibir daño
		var amp := (0.8 + walk * 0.8 + coil * 1.6 + lunge * 2.0 + recoil * 1.5 + _hit * 3.5 + (1.0 - _blend) * 2.0 + (2.5 if n.begins_with("base_") and melt > 0.12 else 0.0)) * alive
		if form == "legend":
			amp += 0.8
		var sc := Vector2(scale_k * sx, scale_k * sy)
		_strips(tex, off, sc, skew, flip, col, amp)
		if _old_tex and _blend < 1.0:
			_strips(_old_tex, off, sc, skew, flip, Color(col, col.a * (1.0 - _blend)), amp)
		# gotas que caen
		var drop := Spr.tex("boss_leak_drop")
		for d in _drips:
			var dp: Vector2 = d[0]
			if drop:
				var ds := drop.get_size() * 0.32
				draw_texture_rect(drop, Rect2(dp - Vector2(ds.x * 0.5, ds.y), ds), false, Color(1, 1, 1, d[2] * col.a))
		return true

	## Dibuja la textura en tiras horizontales que ondulan (metal líquido). Pies en `off`.
	func _strips(tex: Texture2D, off: Vector2, sc: Vector2, skew: float, flip: bool, col: Color, amp: float) -> void:
		var sz := tex.get_size()
		var fx := -1.0 if flip else 1.0
		draw_set_transform_matrix(Transform2D(Vector2(sc.x * fx, 0), Vector2(skew * sc.y, sc.y), off))
		if amp < 0.05:
			draw_texture(tex, Vector2(-sz.x * 0.5, -sz.y), col)
			draw_set_transform(Vector2.ZERO)
			return
		var hstrip := 4.0
		var y := 0.0
		while y < sz.y:
			var h := minf(hstrip, sz.y - y)
			var k := 1.0 - y / sz.y                       # 1 arriba, 0 en los pies
			var wave := sin(t * 5.0 - y * 0.09) * amp * (0.35 + 0.65 * k) + sin(t * 9.0 + y * 0.21) * amp * 0.25
			draw_texture_rect_region(tex, Rect2(Vector2(-sz.x * 0.5 + wave * fx, -sz.y + y), Vector2(sz.x, h)), Rect2(0, y, sz.x, h), col)
			y += hstrip
		draw_set_transform(Vector2.ZERO)

	func _arm(sh: Vector2, rot: float, tint: Color, fz: float, right: bool) -> void:
		var dir := Vector2(0, 1).rotated(-rot)
		var hand := sh + dir * 46.0
		var n := dir.orthogonal() * 7.0
		U.metal(self, PackedVector2Array([sh + n, sh - n, hand - n * 0.8, hand + n * 0.8]), tint, fz)
		var big := form == "legend"
		draw_circle(hand, 9.0 if not big else 13.0, Color(M_MID.lerp(ICE, fz * 0.7), tint.a))
		draw_circle(hand + Vector2(-2, -2), 3.0, Color(M_SHINE, tint.a))
		if weapon_out:
			_weapon(hand, dir, right, tint.a)

	## Armas copiadas, todas del mismo metal gris (homenajes reconocibles por la forma, sin marcas).
	func _weapon(hand: Vector2, dir: Vector2, right: bool, a: float) -> void:
		var n := dir.orthogonal()
		var mcol := Color(M_LIGHT, a)
		match form:
			"heroe":
				if right:   # espada de hoja ancha con guarda
					draw_line(hand - n * 10.0, hand + n * 10.0, Color(M_DARK, a), 5.0)
					var tip := hand + dir * 58.0
					draw_colored_polygon(PackedVector2Array([hand + n * 5.0, tip + n * 1.0, tip + dir * 8.0, tip - n * 1.0, hand - n * 5.0]), mcol)
					draw_line(hand + dir * 6.0, tip, Color(M_SHINE, a), 1.5)
				else:       # escudo alargado con un triángulo en relieve
					var c := hand + dir * 6.0
					var pts := PackedVector2Array([c + Vector2(-16, -18), c + Vector2(16, -18), c + Vector2(14, 10), c + Vector2(0, 24), c + Vector2(-14, 10)])
					U.metal(self, pts, Color(1, 1, 1, a))
					draw_colored_polygon(PackedVector2Array([c + Vector2(0, -10), c + Vector2(7, 2), c + Vector2(-7, 2)]), Color(M_SHINE, a))
			"agente":
				if right:   # cuchillo
					draw_colored_polygon(PackedVector2Array([hand + n * 4.0, hand + dir * 26.0, hand - n * 4.0]), mcol)
				else:       # pistola larga / rifle
					draw_line(hand, hand + dir.rotated(-1.2) * 40.0, Color(M_DARK, a), 7.0)
					draw_line(hand, hand + dir.rotated(-1.2) * 40.0, mcol, 3.0)
			"campeon":
				if right:   # varita con esfera de luz
					draw_line(hand, hand + dir * 40.0, mcol, 4.0)
					draw_circle(hand + dir * 44.0, 8, Color(1, 1, 0.85, a))
					draw_circle(hand + dir * 44.0, 13, Color(1, 0.95, 0.6, 0.3 * a))
				else:       # kama / kunai corto
					draw_line(hand, hand + dir * 18.0, Color(M_DARK, a), 3.0)
					draw_arc(hand + dir * 22.0, 10, dir.angle() - 1.6, dir.angle() + 0.4, 10, mcol, 3.0)
			"aguijon":
				if right:   # aguja larga con hilo
					draw_line(hand - dir * 10.0, hand + dir * 62.0, mcol, 3.0)
					draw_line(hand - dir * 10.0, hand - dir * 10.0 + n * 14.0, Color(0.9, 0.9, 0.95, 0.7 * a), 1.0)
				else:       # clavo corto (espada de hoja roma)
					draw_line(hand, hand + dir * 34.0, mcol, 6.0)
					draw_line(hand - n * 6.0, hand + n * 6.0, Color(M_DARK, a), 3.0)
			"vengador":
				if right:   # martillo
					draw_line(hand, hand + dir * 20.0, Color(M_DARK, a), 4.0)
					var hc := hand + dir * 24.0
					U.metal(self, PackedVector2Array([hc - n * 14.0 - dir * 8.0, hc + n * 14.0 - dir * 8.0, hc + n * 14.0 + dir * 10.0, hc - n * 14.0 + dir * 10.0]), Color(1, 1, 1, a))
				else:       # escudo redondo con estrella
					draw_circle(hand, 20, Color(M_LINE, a))
					draw_circle(hand, 18, Color(M_MID, a))
					draw_circle(hand, 12, Color(M_LIGHT, a))
					U.star(self, hand, 6, Color(M_SHINE, a), 0.0)
			"bio":
				if right:   # garra enorme
					for i in 3:
						var off := n * (i - 1) * 7.0
						draw_line(hand + off, hand + off + dir.rotated((i - 1) * 0.2) * 34.0, mcol, 3.0)
				else:       # lanzacohetes al hombro
					var base := hand + Vector2(0, -36)
					draw_rect(Rect2(base + Vector2(-26, -8), Vector2(44, 16)), Color(M_DARK, a))
					draw_rect(Rect2(base + Vector2(-24, -6), Vector2(40, 12)), mcol)
					draw_circle(base + Vector2(18, 0), 6, Color(M_LINE, a))
			"legend":
				pass

	func _accessory_back(sk: float, top: float, a: float) -> void:
		match form:
			"vengador":   # capa
				var pts := PackedVector2Array([Vector2(-26 + sk, top + 4), Vector2(26 + sk, top + 4), Vector2(36 + sk * 0.5, -10), Vector2(-36 + sk * 0.5, -10)])
				draw_colored_polygon(pts, Color(M_DARK.lerp(M_MID, 0.3), a))
			"bio":        # tentáculos que salen de la espalda
				for i in 3:
					var base := Vector2(-14 + i * 14 + sk, top + 12)
					var tip := base + Vector2((i - 1) * 30 + sin(t * 3.0 + i) * 8.0, -40 - i * 6)
					draw_line(base, tip, Color(M_MID, a), 6.0)
					draw_line(base, tip, Color(M_SHINE, a * 0.6), 1.5)
			"campeon":    # gemas flotando alrededor
				for i in 3:
					var an := t * 1.5 + TAU * i / 3.0
					var p := Vector2(cos(an) * 42.0 + sk, top - 10 + sin(an) * 12.0)
					draw_colored_polygon(PackedVector2Array([p + Vector2(0, -7), p + Vector2(5, 0), p + Vector2(0, 7), p + Vector2(-5, 0)]), Color(M_SHINE, a))
			"legend":     # aura de llamas plateadas
				for i in 12:
					var an2 := TAU * i / 12.0
					var h := 60.0 + 30.0 * sin(t * 9.0 + i * 1.7)
					var b := Vector2(cos(an2) * 36.0, -70.0 + sin(an2) * 20.0)
					draw_colored_polygon(PackedVector2Array([b + Vector2(-8, 20), b + Vector2(8, 20), b + Vector2(0, -h)]), Color(0.85, 0.9, 1.0, 0.25 * a))

	func _accessory_head(hc: Vector2, a: float) -> void:
		match form:
			"heroe":      # gorro largo puntiagudo hacia atrás
				draw_colored_polygon(PackedVector2Array([hc + Vector2(-17, -6), hc + Vector2(15, -10), hc + Vector2(-34, 18)]), Color(M_MID, a))
				draw_line(hc + Vector2(-16, -6), hc + Vector2(14, -10), Color(M_LINE, a), 2.0)
			"agente":     # coleta / visor
				draw_line(hc + Vector2(-12, -10), hc + Vector2(-30, 6 + sin(t * 4.0) * 3.0), Color(M_MID, a), 6.0)
				draw_line(hc + Vector2(-10, 1), hc + Vector2(10, 1), Color(0.6, 0.9, 1.0, a * 0.8), 4.0)
			"campeon":    # capucha con máscara baja
				draw_arc(hc, 20, PI * 1.05, PI * 1.95, 14, Color(M_DARK, a), 5.0)
			"aguijon":    # máscara con dos cuernos curvos
				draw_colored_polygon(PackedVector2Array([hc + Vector2(-10, -14), hc + Vector2(-16, -44), hc + Vector2(-4, -16)]), Color(M_LIGHT, a))
				draw_colored_polygon(PackedVector2Array([hc + Vector2(10, -14), hc + Vector2(16, -44), hc + Vector2(4, -16)]), Color(M_LIGHT, a))
			"vengador":   # casco alado
				draw_colored_polygon(PackedVector2Array([hc + Vector2(-16, -6), hc + Vector2(-30, -22), hc + Vector2(-14, -14)]), Color(M_LIGHT, a))
				draw_colored_polygon(PackedVector2Array([hc + Vector2(16, -6), hc + Vector2(30, -22), hc + Vector2(14, -14)]), Color(M_LIGHT, a))
			"bio":        # cabeza deforme con un ojo grande
				draw_circle(hc + Vector2(8, -10), 9, Color(M_MID, a))
				draw_circle(hc + Vector2(8, -10), 4, Color(1, 0.25, 0.2, a))
			"legend":     # pelo en punta
				for i in 5:
					var x := -14.0 + i * 7.0
					draw_colored_polygon(PackedVector2Array([hc + Vector2(x - 5, -10), hc + Vector2(x + 5, -10), hc + Vector2(x * 1.6, -40 - (i % 2) * 8)]), Color(M_LIGHT, a))

	func _overlays(a: float) -> void:
		if glow > 0.0:
			U.ell(self, Vector2(0, -80 * (1.0 - melt)), Vector2(60, 90 * (1.0 - melt * 0.8)), Color(1, 1, 1, 0.45 * glow))
			draw_circle(Vector2(0, -80 * (1.0 - melt)), 30 + 30 * glow, Color(1, 1, 1, 0.25 * glow))
		if frozen > 0.0:
			for i in 6:
				var p := Vector2(-24 + i * 10, -20 - (i * 37 % 120))
				draw_colored_polygon(PackedVector2Array([p, p + Vector2(6, -12), p + Vector2(12, 0)]), Color(0.9, 0.97, 1.0, 0.8 * frozen))
			U.text(self, Vector2(-60, -170), "CONGELADO", 13, Color(ICE, frozen), 120, HORIZONTAL_ALIGNMENT_CENTER)
		if shield_up > 0.0 and U.has_fx("clash"):
			# domo de gemas: el orbe de carga girando y estrellas de grokbot alrededor
			U.fx(self, "beam", 3, Vector2(0, -80), 180.0, t * 2.0, Color(1, 1, 1, 0.35 * shield_up))
			for i in 6:
				var an3 := t * 2.0 + TAU * i / 6.0
				U.fx(self, "clash", 4 + (i + int(t * 10.0)) % 4, Vector2(0, -80) + Vector2(cos(an3) * 70.0, sin(an3) * 100.0), 34.0, 0.0, Color(1, 1, 1, shield_up))
		elif shield_up > 0.0:
			U.ell(self, Vector2(0, -80), Vector2(70, 100), Color(0.75, 0.95, 1.0, 0.15 * shield_up))
			U.ell_line(self, Vector2(0, -80), Vector2(70, 100), Color(0.9, 1.0, 1.0, 0.8 * shield_up), 3.0)
			for i in 6:
				var an := t * 2.0 + TAU * i / 6.0
				var p2 := Vector2(0, -80) + Vector2(cos(an) * 70.0, sin(an) * 100.0)
				U.star(self, p2, 7, Color(1, 1, 1, shield_up), t)


# ====================================================================================
# TRANSFORMACIÓN: el metal fluye por el piso en espiral y vuelve a subir
# ====================================================================================

class FlowTrail extends Node2D:
	var pts: Array = []
	var t := 0.0
	var life := 1.6

	func _ready() -> void:
		z_index = -1

	func add(p: Vector2) -> void:
		pts.append([p, t])

	func _process(delta: float) -> void:
		t += delta
		if t > life + 2.0:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		for e in pts:
			var age: float = t - float(e[1])
			var a := clampf(1.0 - age / 0.9, 0.0, 1.0)
			if a <= 0.0:
				continue
			var p: Vector2 = e[0] - global_position
			U.ell(self, p, Vector2(16, 6) * (0.6 + 0.4 * a), Color(M_MID, 0.8 * a))
			U.ell(self, p + Vector2(-3, -1), Vector2(6, 2), Color(M_SHINE, 0.7 * a))


# ====================================================================================
# FINAL: choque de puños, la dimensión se rompe, lluvia de polvo estelar
# ====================================================================================

## Grietas de la dimensión dibujadas sobre la pantalla. `level` sube con cada choque (0..5).
class DimensionRift extends CanvasLayer:
	## La realidad se agrieta con cada choque y al final se rompe como vidrio.
	## Con arte de grokbot: boss_leak_fxcrack_0..3 (pantalla agrietada en 4 etapas, se dibuja cubriendo la
	## pantalla con el centro en el primer impacto) y boss_leak_fxglass_0..7 (pedazos que salen volando).
	var level := 0.0
	var t := 0.0
	var _c: Control
	var _cracks: Array = []   # [puntos (PackedVector2Array), color del borde]   (sin arte)
	var _shards: Array = []   # [polígono, velocidad, giro]                       (sin arte)
	var _glass: Array = []    # [pos, vel, rot, giro, cuadro, tamaño]              (con arte)
	var _center := Vector2(640, 360)
	var _hit := 0.0           ## destello al agrietarse
	var _broken := -1.0       ## tiempo desde que se rompió (-1 = entera)

	func _ready() -> void:
		layer = 4
		_c = Control.new()
		_c.size = Vector2(1280, 720)
		_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_c.draw.connect(_paint)
		add_child(_c)

	static func has_art() -> bool:
		return Spr.tex("boss_leak_fxcrack_0") != null

	## Agrega grietas que salen de `at` (coordenadas de pantalla).
	func crack(at: Vector2, n: int = 4) -> void:
		if level <= 0.0:
			_center = at
		_hit = 1.0
		level += 1.0
		if has_art():
			return
		for i in n:
			var a := randf() * TAU
			var pts := PackedVector2Array([at])
			var p := at
			for j in randi_range(5, 9):
				a += randf_range(-0.6, 0.6)
				p += Vector2(cos(a), sin(a)) * randf_range(40, 110)
				pts.append(p)
			_cracks.append([pts, [Color(0.55, 0.85, 1.0), Color(0.6, 1.0, 0.6), Color(0.85, 0.6, 1.0)][randi() % 3]])

	## Rompe todo: la pantalla se parte en pedazos que salen volando (ver VoidRealm detrás).
	func shatter() -> void:
		_broken = 0.0
		_hit = 1.0
		_cracks.clear()
		level = 6.0
		if has_art() or Spr.tex("boss_leak_fxglass_0") != null:
			for i in 34:
				var dir := Vector2.from_angle(randf() * TAU)
				var start := _center + dir * randf_range(0, 380) + Vector2(randf_range(-80, 80), randf_range(-60, 60))
				_glass.append([start, (start - _center).normalized() * randf_range(260, 900) + Vector2(0, -120), randf() * TAU,
					randf_range(-6, 6), randi() % 8, randf_range(70, 190)])
			return
		for i in 26:
			var c := Vector2(randf_range(0, 1280), randf_range(0, 720))
			var poly := PackedVector2Array()
			for j in 5:
				var a := TAU * j / 5.0 + randf_range(-0.3, 0.3)
				poly.append(c + Vector2(cos(a), sin(a)) * randf_range(40, 110))
			_shards.append([poly, Vector2(randf_range(-120, 120), randf_range(-60, 40)), randf_range(-2, 2), c])

	func _process(delta: float) -> void:
		t += delta
		_hit = move_toward(_hit, 0.0, delta * 2.5)
		if _broken >= 0.0:
			_broken += delta
		for s in _shards:
			s[1] = (s[1] as Vector2) + Vector2(0, 600.0 * delta)
			var off: Vector2 = s[1] * delta
			var poly: PackedVector2Array = s[0]
			for i in poly.size():
				poly[i] += off
			s[0] = poly
		for g in _glass:
			g[1] = (g[1] as Vector2) + Vector2(0, 700.0 * delta)
			g[0] = (g[0] as Vector2) + (g[1] as Vector2) * delta
			g[2] = float(g[2]) + float(g[3]) * delta
		_c.queue_redraw()

	## Dibuja un cuadro de pantalla completa centrado en el impacto, cubriendo toda la pantalla.
	func _full(tex: Texture2D, a: float, grow: float = 1.0) -> void:
		var sz := tex.get_size()
		var k := maxf(1280.0 / sz.x, 720.0 / sz.y) * 1.25 * grow
		var off := (_center - Vector2(640, 360)) * 0.6
		var rect := Rect2(Vector2(640, 360) + off - sz * k * 0.5, sz * k)
		_c.draw_texture_rect(tex, rect, false, Color(1, 1, 1, a))

	func _paint() -> void:
		if has_art():
			if _broken < 0.0 and level > 0.0:
				var stage := clampi(int((level - 1.0) / 2.0 + 0.01), 0, 2)
				var tex := Spr.tex("boss_leak_fxcrack_%d" % stage)
				if tex:
					# los rayos de las grietas parpadean
					_full(tex, 0.5 + 0.12 * sin(t * 23.0) + 0.4 * _hit, 1.0 + 0.04 * _hit)
			elif _broken >= 0.0 and _broken < 0.45:
				var tex2 := Spr.tex("boss_leak_fxcrack_3")
				if tex2:
					_full(tex2, 1.0 - _broken / 0.45, 1.0 + _broken * 0.6)
		for g in _glass:
			var gt := Spr.tex("boss_leak_fxglass_%d" % int(g[4]))
			if gt == null:
				continue
			var gs := gt.get_size()
			var gk := float(g[5]) / maxf(gs.x, gs.y)
			_c.draw_set_transform(g[0], g[2], Vector2(gk, gk))
			_c.draw_texture(gt, -gs * 0.5)
			_c.draw_set_transform(Vector2.ZERO)
		for cr in _cracks:
			var pts: PackedVector2Array = cr[0]
			var col: Color = cr[1]
			_c.draw_polyline(pts, Color(col, 0.35 + 0.2 * sin(t * 12.0)), 9.0)
			_c.draw_polyline(pts, Color(0, 0, 0, 0.95), 4.0)
			_c.draw_polyline(pts, Color(1, 1, 1, 0.8), 1.0)
		for s in _shards:
			var poly2: PackedVector2Array = s[0]
			_c.draw_colored_polygon(poly2, Color(0.55, 0.6, 0.7, 0.85))
			var closed := poly2.duplicate()
			closed.append(poly2[0])
			_c.draw_polyline(closed, Color(1, 1, 1, 0.9), 2.0)


## Efecto de pantalla completa con arte (boss_leak_fx<nombre>_<0..n>), p. ej. líneas de velocidad.
class ScreenFx extends CanvasLayer:
	var fx_name := "speed"
	var frames := 4
	var fps := 18.0
	var life := 0.45
	var alpha := 0.9
	var t := 0.0
	var _c: Control

	static func play(parent: Node, name: String, life_s: float = 0.45, a: float = 0.9) -> Node:
		if Spr.tex("boss_leak_fx%s_0" % name) == null or parent == null:
			return null
		var s := ScreenFx.new()
		s.fx_name = name
		s.life = life_s
		s.alpha = a
		parent.add_child(s)
		return s

	func _ready() -> void:
		layer = 5
		_c = Control.new()
		_c.size = Vector2(1280, 720)
		_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_c.draw.connect(_paint)
		add_child(_c)

	func _process(delta: float) -> void:
		t += delta
		if t >= life:
			queue_free()
		_c.queue_redraw()

	func _paint() -> void:
		var tex := Spr.tex("boss_leak_fx%s_%d" % [fx_name, int(t * fps) % frames])
		if tex == null:
			return
		var sz := tex.get_size()
		var k := maxf(1280.0 / sz.x, 720.0 / sz.y) * 1.08
		var a := alpha * clampf((life - t) / 0.15, 0.0, 1.0)
		_c.draw_texture_rect(tex, Rect2(Vector2(640, 360) - sz * k * 0.5, sz * k), false, Color(1, 1, 1, a))


## La dimensión rota: fondo negro con estrellas, rayos verdes/azules y rocas flotando. Tapa la arena.
class VoidRealm extends Node2D:
	var arena: Rect2
	var k := 0.0
	var t := 0.0
	static var _cos_tex: Texture2D = null

	static func _cosmos() -> Texture2D:
		if _cos_tex == null and ResourceLoader.exists("res://assets/sprites/arenas/arena_leak_cosmos.png"):
			_cos_tex = load("res://assets/sprites/arenas/arena_leak_cosmos.png")
		return _cos_tex
	var _stars: Array = []
	var _rocks: Array = []

	func _ready() -> void:
		z_index = -9
		for i in 160:
			_stars.append([Vector2(randf_range(arena.position.x - 300, arena.end.x + 300), randf_range(arena.position.y - 300, arena.end.y + 200)), randf_range(1.0, 2.6), randf() * TAU])
		for i in 9:
			_rocks.append([Vector2(randf_range(arena.position.x, arena.end.x), randf_range(arena.position.y - 120, arena.end.y)), randf_range(18, 46), randf() * TAU])

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		if k <= 0.0:
			return
		var cosmos := _cosmos()
		if cosmos:
			# fondo del espacio (grokbot): cubre la arena y se mueve lento, como si flotara
			var sz := cosmos.get_size()
			var area := arena.grow(60.0)     # la plataforma del dibujo queda bajo los peleadores y se ve el espacio alrededor
			var kk := maxf(area.size.x / sz.x, area.size.y / sz.y)
			var drift := Vector2(sin(t * 0.15) * 8.0, cos(t * 0.11) * 5.0)
			draw_texture_rect(cosmos, Rect2(area.get_center() - sz * kk * 0.5 + drift, sz * kk), false, Color(1, 1, 1, k))
			return
		draw_rect(arena.grow(500.0), Color(0.02, 0.01, 0.05, k))
		for s in _stars:
			draw_circle(s[0], float(s[1]) * (0.7 + 0.3 * sin(t * 3.0 + float(s[2]))), Color(0.9, 0.9, 1.0, k))
		for i in 3:
			var x := arena.position.x + fmod(t * 240.0 + i * 420.0, arena.size.x + 400.0) - 200.0
			if fmod(t + i * 0.37, 1.2) < 0.16:
				U.zig(self, Vector2(x, arena.position.y - 300), Vector2(x + 120, arena.end.y + 100), Color([Color(0.5, 1.0, 0.6), Color(0.5, 0.8, 1.0), Color(0.8, 0.6, 1.0)][i], 0.8 * k), 4.0, int(t * 10.0) + i, 40.0)
		for r in _rocks:
			var p: Vector2 = r[0] + Vector2(0, sin(t * 0.8 + float(r[2])) * 10.0)
			var rr: float = r[1]
			draw_colored_polygon(PackedVector2Array([p + Vector2(-rr, 0), p + Vector2(-rr * 0.4, -rr * 0.7), p + Vector2(rr * 0.6, -rr * 0.5), p + Vector2(rr, rr * 0.2), p + Vector2(0, rr * 0.5)]), Color(0.22, 0.2, 0.28, k))
		# el piso queda como una plataforma flotando en el vacío
		U.ell(self, arena.get_center() + Vector2(0, 60), Vector2(arena.size.x * 0.42, arena.size.y * 0.32), Color(0.18, 0.18, 0.24, k * 0.95))
		U.ell_line(self, arena.get_center() + Vector2(0, 60), Vector2(arena.size.x * 0.42, arena.size.y * 0.32), Color(0.6, 0.8, 1.0, 0.5 * k), 3.0)


## Puño gigante de metal que choca con el golpe del jugador.
class Fist extends Node2D:
	var dir := Vector2.DOWN
	var reach := 0.0         ## 0 recogido, 1 extendido
	var glow := 0.0
	var t := 0.0

	func _ready() -> void:
		z_index = 5

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var tip := dir * (20.0 + 90.0 * reach)
		var n := dir.orthogonal()
		U.metal(self, PackedVector2Array([n * 12.0, tip + n * 16.0, tip - n * 16.0, -n * 12.0]))
		if U.spr(self, "fist", tip + dir * 10.0, 1.2, dir.angle(), Color.WHITE, false):
			if glow > 0.0:
				draw_circle(tip + dir * 18.0, 40 + 20 * glow, Color(0.85, 0.9, 1.0, 0.35 * glow))
			return
		var c := tip + dir * 18.0
		draw_circle(c, 28, M_LINE)
		draw_circle(c, 26, M_MID)
		draw_circle(c + Vector2(-6, -6), 12, M_LIGHT)
		for i in 4:
			var kp := c + dir * 14.0 + n * (i - 1.5) * 11.0
			draw_circle(kp, 5, M_SHINE)
		if glow > 0.0:
			draw_circle(c, 40 + 20 * glow, Color(0.85, 0.9, 1.0, 0.35 * glow))


## Choque: dos energías que se empujan en el punto de contacto (plata del boss vs color del jugador).
class ClashFx extends Node2D:
	var col_a := Color(0.85, 0.9, 1.0)
	var col_b := Color(0.4, 0.75, 1.0)
	var t := 0.0
	var life := 0.7

	func _ready() -> void:
		z_index = 11

	func _process(delta: float) -> void:
		t += delta
		if t > life:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var k := t / life
		var a := 1.0 - k
		if U.fx(self, "clash", mini(3, int(k * 6.0)), Vector2.ZERO, 260.0 + 140.0 * k, 0.0, Color(1, 1, 1, minf(1.0, a * 1.6))):
			return
		for i in 14:
			var an := TAU * i / 14.0 + t * 3.0
			var l := 60.0 + 140.0 * k + 30.0 * sin(i * 7.0)
			draw_line(Vector2.ZERO, Vector2(cos(an), sin(an)) * l, Color(col_a if i % 2 == 0 else col_b, a), 4.0)
		draw_circle(Vector2.ZERO, 40.0 * (1.0 - k * 0.5), Color(1, 1, 1, a))
		draw_arc(Vector2.ZERO, 30 + 200 * k, 0, TAU, 40, Color(col_b, a), 6.0)


## Lluvia de polvo estelar (homenaje): cientos de destellos plateados que caen sobre `target`.
class StarRain extends Node2D:
	var target := Vector2.ZERO
	var from := Vector2.ZERO
	var rate := 40.0
	var on := true
	var t := 0.0
	var _p: Array = []   # [pos, vel, hue]
	var _acc := 0.0
	var blocked := false     ## true = rebotan en el bloqueo (chispas)

	func _ready() -> void:
		z_index = 12

	func _process(delta: float) -> void:
		t += delta
		if on:
			_acc += delta * rate
			while _acc >= 1.0:
				_acc -= 1.0
				# caen de todo el cielo en diagonal (de arriba a la derecha) hacia el grupo
				var start := from + Vector2(randf_range(-60, 60), randf_range(-30, 30))
				if U.has_fx("starfall"):
					start = target + Vector2(randf_range(-200, 700), randf_range(-760, -520))
				var aim := target + Vector2(randf_range(-70, 70), randf_range(-40, 30))
				_p.append([start, (aim - start).normalized() * randf_range(700, 1000), randf()])
		var i := 0
		while i < _p.size():
			var e: Array = _p[i]
			e[0] = (e[0] as Vector2) + (e[1] as Vector2) * delta
			if (e[0] as Vector2).distance_to(target) < 50.0 or (e[0] as Vector2).y > target.y + 60.0:
				if U.has_fx("starfall"):
					if randf() < (0.55 if blocked else 0.35):
						FxAnim.play(get_parent(), "starfall", e[0], 120.0 if blocked else 90.0, 0.3, false, 13, Vector2i(4, 7))
				elif blocked and randf() < 0.4:
					LFx.burst(get_parent(), e[0], Color(0.9, 0.95, 1.0), 3, 200.0, 0.8, 0.3)
				_p.remove_at(i)
				continue
			i += 1
		if not on and _p.is_empty():
			queue_free()
		queue_redraw()

	func _draw() -> void:
		for e in _p:
			var p: Vector2 = e[0] - global_position
			var v: Vector2 = e[1]
			var col := Color.from_hsv(0.55 + 0.25 * float(e[2]), 0.25, 1.0)
			if U.fx(self, "starfall", int(t * 14.0 + float(e[2]) * 8.0) % 4, p, 150.0, v.angle() - PI * 0.5, Color.WHITE, false, true):
				continue
			if U.fx(self, "clash", 4 + (int(t * 12.0 + float(e[2]) * 8.0) % 4), p, 38.0, v.angle() - PI * 0.5, Color.WHITE, false, true):
				continue
			draw_line(p - v.normalized() * 26.0, p, Color(col, 0.4), 5.0)
			U.star(self, p, 7, col, t * 8.0 + float(e[2]) * 6.0)


## Domo verde de Sudo que frena la lluvia (sudo: permiso denegado).
class SudoShield extends Node2D:
	## Escudo de Sudo en el final: anillo de su rayo en el suelo, chispas de datos que suben
	## y, si grokbot dibujó la cúpula (boss_sudo_fxshield_0..7), la cúpula animada.
	var k := 0.0
	var t := 0.0
	const CMDS := ["sudo", "chmod 000", "rm -rf", "deny", "403", "kill -9", "root", "#"]

	func _ready() -> void:
		z_index = 13

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _sprite(name: String, at: Vector2, w: float, col: Color, rot: float = 0.0, sy: float = 1.0) -> void:
		var tex := Spr.tex("boss_sudo_" + name)
		if tex == null:
			return
		var sz := tex.get_size()
		var sc := w / maxf(sz.x, 1.0)
		draw_set_transform(at, rot, Vector2(sc, sc * sy))
		draw_texture(tex, -sz * 0.5, col)
		draw_set_transform(Vector2.ZERO)

	func _draw() -> void:
		if k <= 0.0:
			return
		var green := Color(0.6, 1.0, 0.75)
		# cúpula dibujada por grokbot (si existe)
		var dome := Spr.tex("boss_sudo_fxshield_0")
		if dome:
			_sprite("fxshield_%d" % (int(t * 10.0) % 8), Vector2(0, -60), 260.0 * k, Color(1, 1, 1, 0.9))
		# anillo del rayo verde en el suelo, girando
		for i in 2:
			var fr := 5 + (int(t * 8.0) + i) % 2
			_sprite("fxbolt_%d" % fr, Vector2(0, 2), (250.0 + 14.0 * sin(t * 5.0 + i)) * k, Color(1, 1, 1, 0.85 - 0.35 * i))
		# chispas de datos que suben alrededor (cúpula de luz)
		for i in 9:
			var ang := TAU * i / 9.0 + t * 0.9
			var y := -fmod(t * 90.0 + i * 37.0, 230.0)
			var x := cos(ang) * 115.0 * k * (1.0 - absf(y) / 300.0)
			var fr2 := 4 + (int(t * 12.0) + i) % 4
			_sprite("fxdata_%d" % fr2, Vector2(x, y), 54.0 * k, Color(green, 0.75 * (1.0 - absf(y) / 260.0)))
		# rayos verdes en el borde, de vez en cuando
		var bi := int(t * 3.0) % 4
		var bt := fmod(t * 3.0, 1.0)
		if bt < 0.5:
			var bx: float = [-105.0, 95.0, -60.0, 70.0][bi] * k
			_sprite("fxbolt_%d" % (2 + int(bt * 6.0)), Vector2(bx, -80), 70.0 * k, Color(1, 1, 1, 0.6))
		for i in 8:
			var yy := -150.0 + i * 30.0 + fmod(t * 40.0, 30.0)
			U.text(self, Vector2(-100 * k, yy), CMDS[i], 10, Color(0.6, 1.0, 0.75, 0.4 * k))


## SUDO como aliado en la arena: anima sus poses (boss_sudo_<cuadro>) encadenando los cuadros que existen.
class SudoAlly extends Node2D:
	const SCALE := 0.8
	var pose := "stand"
	var t := 0.0
	var _since := 0.0
	var _last := ""
	var _pop := 0.0
	## pose: [cuadros, fps, bucle]. Sin bucle: se queda en el último cuadro (y ese "respira").
	const ANIMS := {
		"stand": [["idle_0", "idle_1", "idle_2", "idle_3"], 3.5, true],
		"idle": [["idle_0", "idle_1", "idle_2", "idle_3"], 3.5, true],
		"halt": [["push_0", "halt_0"], 7.0, false],
		"raise": [["raise_0", "raise_1"], 8.0, false],
		"charge": [["crouch_0", "charge_0", "shout_0", "charge_0"], 6.0, true],
		"invoke": [["raise_1", "invoke_0", "summon_0", "summon_1", "summon_0", "invoke_0"], 6.0, true],
		"throw": [["raise_1", "push_0", "throw_0"], 9.0, false],
		"point": [["point_0", "point_1"], 3.0, true],
		"thumb": [["thumb_0", "clap_0", "thumb_0"], 2.5, false],
		"talk": [["talk_0", "talk_1", "explain_0", "talk_1"], 3.0, true],
		"slam": [["raise_1", "stomp_0", "slam_0"], 9.0, false],
		"shout": [["spread_0", "spread_1", "shout_0"], 7.0, false],
		"arrive": [["leap_0", "crouch_0", "spread_1"], 9.0, false],
		"leave": [["wave_0", "victory_0"], 3.0, false],
	}

	func _ready() -> void:
		z_index = 3
		GameFeel.add_shadow(self, Vector2(0, -1), Vector2(30, 8))

	func _process(delta: float) -> void:
		t += delta
		_pop = move_toward(_pop, 0.0, delta * 5.0)
		queue_redraw()

	## Solo los cuadros que existen (si falta alguno, no se cae a la figura provisional).
	func _frames(p: String) -> Array:
		var a: Array = ANIMS.get(p, ANIMS["stand"])
		var out: Array = []
		for f in a[0]:
			if Spr.tex("boss_sudo_" + str(f)) != null:
				out.append(f)
		if out.is_empty() and p != "stand":
			return _frames("stand")
		return out

	func _frame() -> String:
		var p := pose
		if p != _last:
			_last = p
			_since = t
			_pop = 1.0
		var a: Array = ANIMS.get(p, ANIMS["stand"])
		var frames := _frames(p)
		if frames.is_empty():
			return ""
		var i := int((t - _since) * float(a[1]))
		i = i % frames.size() if bool(a[2]) else mini(i, frames.size() - 1)
		return str(frames[i])

	func _draw() -> void:
		var tex := Spr.tex("boss_sudo_" + _frame())
		if tex == null:
			return
		# respiración, rebote al cambiar de pose y temblor de esfuerzo al cargar
		var hold := t - _since
		var breath := sin(t * 3.0) * 0.025
		var pop := _pop * _pop
		var sc := Vector2(SCALE * (1.0 + pop * 0.1 - breath * 0.4), SCALE * (1.0 - pop * 0.08 + breath))
		var off := Vector2.ZERO
		if pose in ["charge", "invoke", "shout"]:
			off.x = sin(t * 50.0) * 1.5
		if pose == "arrive" and hold < 0.15:
			off.y = -40.0 * (1.0 - hold / 0.15)
		var sz := tex.get_size() * sc
		draw_texture_rect(tex, Rect2(off + Vector2(-sz.x * 0.5, -sz.y), sz), false)


## Astro pequeño (Terra, Luna o Sol) para el Astra y las ayudas de Sudo.
class Astro extends Node2D:
	var kind := "terra"
	var t := 0.0
	var size := 18.0

	func _ready() -> void:
		z_index = 10
		size = float({"terra": 18.0, "luna": 13.0, "sol": 22.0}.get(kind, 16.0))

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var i: int = ["terra", "luna", "sol"].find(kind)
		var tex := Spr.tex("boss_sudo_planets_%d" % maxi(0, i))
		if tex:
			var sz := tex.get_size()
			var k := size * 2.6 / maxf(sz.x, 1.0)
			draw_set_transform(Vector2.ZERO, t * 0.5, Vector2(k, k))
			draw_texture(tex, -sz * 0.5)
			draw_set_transform(Vector2.ZERO)
			return
		var col: Color = {"terra": Color(0.25, 0.55, 0.9), "luna": Color(0.85, 0.85, 0.9), "sol": Color(1.0, 0.7, 0.2)}.get(kind, Color.WHITE)
		draw_circle(Vector2.ZERO, size * 1.6, Color(col, 0.2))
		draw_circle(Vector2.ZERO, size, col)
		if kind == "terra":
			draw_circle(Vector2(-5, -3), size * 0.4, Color(0.3, 0.75, 0.35))
		draw_circle(Vector2(-size * 0.35, -size * 0.35), size * 0.3, Color(1, 1, 1, 0.5))


## Galaxia del ASTRA (arte de Sudo: remolino cósmico) que crece, gira y colapsa en la bola.
class Galaxy extends Node2D:
	var grow := 0.0
	var collapse := 0.0
	var t := 0.0

	func _ready() -> void:
		z_index = -3

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _layer(fr: int, w: float, rot: float, a: float) -> void:
		var tex := Spr.tex("boss_sudo_fxcosmic_%d" % fr)
		if tex == null or a <= 0.0:
			return
		var sz := tex.get_size()
		var sc := w / maxf(sz.x, 1.0)
		draw_set_transform(Vector2.ZERO, rot, Vector2(sc, sc * 0.85))
		draw_texture(tex, -sz * 0.5, Color(1, 1, 1, a))
		draw_set_transform(Vector2.ZERO)

	func _draw() -> void:
		var size := 900.0 * grow * (1.0 - collapse * 0.85)
		var a := clampf(grow * 2.0, 0.0, 1.0)
		# anillos exteriores (cuadros 5-6), remolino (1-2) y destello del centro (3)
		_layer(6, size * 1.25, -t * 0.4, a * 0.45)
		_layer(5, size, t * 0.6, a * 0.6)
		_layer(1 + int(t * 6.0) % 2, size * 0.7, t * (1.2 + collapse * 6.0), a * 0.9)
		_layer(2, size * 0.45, -t * 1.8, a)
		_layer(3, 120.0 + 220.0 * collapse, t * 2.0, clampf(collapse * 1.5, 0.0, 1.0))


## Bola del ASTRA: la galaxia concentrada (arte de Sudo), con destello girando detrás.
class AstraOrb extends Node2D:
	var r := 46.0
	var t := 0.0

	func _ready() -> void:
		z_index = 12

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _spr(name: String, w: float, rot: float, a: float) -> void:
		var tex := Spr.tex("boss_sudo_" + name)
		if tex == null:
			return
		var sz := tex.get_size()
		var sc := w / maxf(sz.x, 1.0)
		draw_set_transform(Vector2.ZERO, rot, Vector2(sc, sc))
		draw_texture(tex, -sz * 0.5, Color(1, 1, 1, a))
		draw_set_transform(Vector2.ZERO)

	func _draw() -> void:
		_spr("fxcosmic_%d" % (4 + int(t * 8.0) % 2), r * 4.2, -t * 1.5, 0.55)
		_spr("fxcosmic_3", r * 3.4, t * 0.8, 0.7 + 0.2 * sin(t * 12.0))
		_spr("fxcosmic_2", r * 2.6, t * 2.5, 1.0)


## Llamarada del SOL (ayuda de Sudo): chorro de fuego dibujado con los cuadros de fuego de Sudo,
## que avanzan del Sol al objetivo; en la boca, el Sol escupiendo (fxsun 5-7).
class FlareStream extends Node2D:
	var a := Vector2.ZERO
	var target: Node2D
	var t := 0.0
	var reach := 0.0

	func _ready() -> void:
		z_index = 8

	func _process(delta: float) -> void:
		t += delta
		reach = minf(1.0, reach + delta / 0.18)
		queue_redraw()

	func _spr(name: String, at: Vector2, w: float, rot: float, col: Color = Color.WHITE) -> void:
		var tex := Spr.tex("boss_sudo_" + name)
		if tex == null:
			return
		var sz := tex.get_size()
		var sc := w / maxf(sz.x, 1.0)
		draw_set_transform(at, rot, Vector2(sc, sc))
		draw_texture(tex, -sz * 0.5, col)
		draw_set_transform(Vector2.ZERO)

	func _draw() -> void:
		if target == null or not is_instance_valid(target):
			return
		var la := a - global_position
		var lb := target.global_position + Vector2(0, -80) - global_position
		var d := lb - la
		var n := maxi(3, int(d.length() / 34.0))
		var ang := d.angle()
		for i in n:
			var s := fmod(float(i) / n + t * 2.2, 1.0)
			if s > reach:
				continue
			var fr := 1 + (i + int(t * 14.0)) % 3
			var w := 70.0 + 30.0 * sin(t * 20.0 + i)
			_spr("fxfire_%d" % fr, la.lerp(lb, s), w, ang + PI * 0.5 + sin(i * 1.7) * 0.4)
		_spr("fxsun_%d" % (5 + int(t * 10.0) % 3), la, 120.0, ang)
		if reach >= 1.0:
			_spr("fxfire_%d" % (3 + int(t * 12.0) % 2), lb, 130.0, 0.0)
