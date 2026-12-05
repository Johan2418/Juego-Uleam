extends RefCounted
## Efectos y cuerpo del boss de la Historia nº 3: ROOTKIT (planta del invernadero con el núcleo bajo tierra).
## Sprites recortados con tools/slice_rootkit_sheets.py: assets/sprites/bosses/rootkit/boss_rootkit_<pose>.png
## (pies = la línea del suelo, abajo al centro; dibujados mirando a la IZQUIERDA).
## Sin class_name: cargar con preload("res://scripts/combat/boss_rootkit_fx.gd").

const Spr := preload("res://scripts/combat/boss_sprites.gd")

## Colores del jefe (tallo verde, flor morada, núcleo cian).
const STEM := Color(0.36, 0.55, 0.2)
const PETAL := Color(0.62, 0.45, 0.78)
const CORE := Color(0.5, 0.95, 0.95)
const LINE := Color(0.05, 0.06, 0.04)
const DANGER := Color(1.0, 0.25, 0.2)
## Las poses root_* (forma ROOT, fase 3) se recortaron a la misma escala de píxel que el brote y miden
## ~1.57x; el diseño la quiere ~2x, así que se dibujan agrandadas (filtro nearest).
const ROOT_SCALE := 1.27


## Cuerpo de la planta. Mismo contrato que Body de PHISHING: act / windup / atk_phase / recover / hurt_wobble.
class Body extends Node2D:
	var mood := 0            ## 0 normal, 1 ataque, 2 dolor
	var lean := 0.0
	var face := -1.0         ## 1 mira a la derecha, -1 a la izquierda (como está dibujado)
	var pose := ""           ## pose forzada ("sprout_peek_0", "wither_1"...); "" = automática
	var atk_pose := "whip_0" ## pose al soltar el ataque actual (ATK_POSE en boss_rootkit.gd)
	var wind_pose := "wind_0"
	var root_form := false   ## fase 3: forma ROOT (poses root_*)
	var squeeze := 1.0
	var t := 0.0
	var _cur := ""
	var _old_tex: Texture2D
	var _old_scale := 1.0
	var _blend := 1.0
	var _pop := 0.0
	var _hit := 0.0
	var _snap := false
	var _act := 0.0
	var _act_d := 0.3
	var _wind := 0.0
	var _wind_d := 0.3
	var _since_act := 9.0
	var _recover := 0.0

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	## Suelta el golpe durante `d` s (pose de ataque, sin fundido).
	func act(d := 0.3) -> void:
		_act = maxf(_act, d)
		_act_d = maxf(d, 0.12)
		_wind = 0.0
		_since_act = 0.0
		_snap = true
		_pop = 1.0

	## Se prepara (se encoge y tiembla) durante `d` s.
	func windup(d := 0.35) -> void:
		if _act > 0.05:
			return
		_wind = d
		_wind_d = maxf(d, 0.1)

	## "wind", "act", "follow" o "ready".
	func atk_phase() -> String:
		if _wind > 0.0:
			return "wind"
		if _act > 0.0:
			return "act" if (_act_d - _act) < maxf(0.2, _act_d * 0.55) else "follow"
		if _since_act < 0.4:
			return "follow"
		return "ready"

	## Al terminar el ataque: unos instantes en guardia.
	func recover(d := 0.4) -> void:
		_recover = d

	func hurt_wobble() -> void:
		_hit = 1.0

	func _process(delta: float) -> void:
		t += delta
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
		queue_redraw()

	## Pose del sprite (sin el prefijo "boss_rootkit_").
	func _sprite_name() -> String:
		if pose != "":
			return pose
		if root_form:
			if mood == 2:
				return "root_hurt_0"
			if mood == 1:
				match atk_phase():
					"wind":
						return "root_roar_0"
					"act", "follow":
						return "root_slam_0"
			return "root_idle_%d" % (int(t * 2.5) % 2)
		if mood == 2:
			return "sprout_hurt_0"
		if mood == 1:
			match atk_phase():
				"wind":
					return wind_pose
				"act", "follow":
					return atk_pose
		return "sprout_idle_%d" % (int(t * 2.5) % 2)

	## Escala de dibujo de la pose actual (la forma ROOT se agranda; ver ROOT_SCALE).
	func draw_scale() -> float:
		return _scale_of(_sprite_name())

	func _scale_of(n: String) -> float:
		return ROOT_SCALE if n.begins_with("root_") else 1.0

	## Alto en px de la pose actual tal como se dibuja (para el globo de texto y la caja de golpe).
	func height() -> float:
		var tex: Texture2D = Spr.tex("boss_rootkit_" + _sprite_name())
		return (tex.get_height() if tex else 160.0) * draw_scale()

	func _flip() -> bool:
		return face > 0.0

	func _draw() -> void:
		var n := _sprite_name()
		var tex: Texture2D = Spr.tex("boss_rootkit_" + n)
		if tex == null:
			n = "sprout_idle_0"
			tex = Spr.tex("boss_rootkit_sprout_idle_0")
		if tex == null:
			_draw_fallback()
			return
		if n != _cur:
			var same_group := _cur.rstrip("0123456789") == n.rstrip("0123456789")
			_old_tex = Spr.tex("boss_rootkit_" + _cur) if _cur != "" else null
			_old_scale = _scale_of(_cur)
			_blend = 1.0 if _snap else (0.35 if same_group else 0.0)
			_snap = false
			if not same_group:
				_pop = 1.0
			_cur = n
		# planta: se mece desde la base; se encoge al prepararse y se estira al golpear
		var sway := sin(t * 1.8) * 0.025
		var sx := 1.0 + _pop * _pop * 0.08 - _hit * 0.1
		var sy := 1.0 - _pop * _pop * 0.06 + _hit * 0.06 + sin(t * 1.8 + 0.6) * 0.015
		var off := Vector2.ZERO
		if mood == 1:
			var ph := atk_phase()
			if ph == "wind":
				var coil := 0.35 + 0.65 * (1.0 if _wind <= 0.0 else clampf(1.0 - _wind / _wind_d, 0.0, 1.0))
				sx += coil * 0.04
				sy -= coil * 0.08
				off.x += sin(t * 55.0) * 1.4 * coil
			elif ph == "act":
				sx += 0.06
		if _hit > 0.0:
			off.x += sin(t * 70.0) * 4.0 * _hit
		var k := _scale_of(n)
		_tex_feet(tex, off, Vector2(sx, sy * squeeze) * k, sway, Color.WHITE)
		if _old_tex and _blend < 1.0:
			_tex_feet(_old_tex, off, Vector2(sx, sy * squeeze) * _old_scale, sway, Color(1, 1, 1, 1.0 - _blend))

	## Dibuja con los pies en el origen; `sway` inclina desde la base (como un tallo).
	func _tex_feet(tex: Texture2D, off: Vector2, sc: Vector2, sway: float, col: Color) -> void:
		var fx := -1.0 if _flip() else 1.0
		draw_set_transform(off, lean * 0.3 + sway, Vector2(sc.x * fx, sc.y))
		draw_texture(tex, Vector2(-tex.get_width() * 0.5, -tex.get_height()), col)
		draw_set_transform(Vector2.ZERO)

	## Sin PNG (aún no importado): un brote simple por código.
	func _draw_fallback() -> void:
		var h := 150.0 * (ROOT_SCALE * 1.57 if root_form else 1.0)
		draw_line(Vector2.ZERO, Vector2(0, -h), LINE, 10.0)
		draw_line(Vector2.ZERO, Vector2(0, -h), STEM, 6.0)
		draw_circle(Vector2(face * 18.0, -h), 26.0, LINE)
		draw_circle(Vector2(face * 18.0, -h), 22.0, PETAL)
		draw_circle(Vector2(face * 18.0, -h + 10.0), 6.0, CORE)


## Texto sobre la cabeza (nombre del ataque, frases).
class Bubble extends Node2D:
	var text := ""
	var col := Color.WHITE
	var life := 0.0
	var t := 0.0

	func _ready() -> void:
		z_index = 30
		position = Vector2(0, -190)

	func show_text(s: String, c: Color, time: float) -> void:
		text = s
		col = c
		life = time
		t = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		if t > life + 0.3 or text == "":
			return
		var a := 1.0 if t < life else clampf(1.0 - (t - life) / 0.3, 0.0, 1.0)
		var f := ThemeDB.fallback_font
		var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 20.0
		draw_rect(Rect2(-w * 0.5, -22, w, 28), Color(0.03, 0.06, 0.02, 0.85 * a))
		draw_rect(Rect2(-w * 0.5, -22, w, 28), Color(col, a), false, 2.0)
		draw_string(f, Vector2(-w * 0.5 + 10, -3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(col, a))


# ====================================================================================
# CANTEROS: los 6 pintados en arena_rootkit.png (3 por lado del pasillo central)
# ====================================================================================

const ArenaFx := preload("res://scripts/combat/boss_arena_fx.gd")
const ARENA_PNG := "res://assets/sprites/arenas/arena_rootkit.png"
const ARENA_IMG := Vector2(1672, 941)
## Rectángulo de cada cantero en píxeles del PNG (borde negro incluido), medido sobre arena_rootkit.png.
## Orden: izquierda arriba→abajo, derecha arriba→abajo.
const BED_PX := [
	[Rect2(216, 307, 461, 86), "lettuce"], [Rect2(198, 446, 475, 87), "tomato"], [Rect2(189, 584, 483, 91), "lettuce"],
	[Rect2(995, 305, 458, 88), "tomato"], [Rect2(999, 446, 475, 87), "lettuce"], [Rect2(1002, 583, 481, 92), "tomato"],
]
## Lo que sobresale de las plantas por encima del borde (estacas de los tomates), en px del PNG.
const BED_TOP_PX := 16.0


## Un cantero. No dibuja nada mientras está tranquilo (se ve el pintado del fondo); cuando el núcleo está
## debajo "respira": redibuja su recorte del fondo con un pulso de escala y la tierra se agrieta.
class Bed extends Node2D:
	var index := 0
	var kind := "lettuce"        ## lettuce | tomato
	var infected := false
	var hp := 3
	var rect := Rect2()          ## en coordenadas de la arena
	var breath := 0.0            ## 0..1 (lo sube el núcleo cuando está debajo)
	var breathing := false
	var t := 0.0
	var _src := Rect2()
	var _dst := Rect2()
	var _tex: Texture2D

	## Píxeles del PNG de la arena -> coordenadas de la arena (misma cuenta que ArenaFx.Backdrop._dest).
	static func img_to_arena(r: Rect2, arena: Rect2) -> Rect2:
		var f: Array = ArenaFx.FLOOR_FRAC.get("rootkit", ArenaFx.FLOOR_FRAC["default"])
		var sx: float = arena.size.x / ((float(f[2]) - float(f[0])) * ARENA_IMG.x)
		var sy: float = arena.size.y / ((float(f[3]) - float(f[1])) * ARENA_IMG.y)
		var o := arena.position - Vector2(float(f[0]) * ARENA_IMG.x * sx, float(f[1]) * ARENA_IMG.y * sy)
		return Rect2(o + r.position * Vector2(sx, sy), r.size * Vector2(sx, sy))

	func setup(i: int, arena: Rect2) -> void:
		index = i
		var row: Array = BED_PX[i]
		kind = str(row[1])
		var px: Rect2 = row[0]
		rect = img_to_arena(px, arena)
		_src = Rect2(px.position - Vector2(0, BED_TOP_PX), px.size + Vector2(0, BED_TOP_PX))
		_dst = img_to_arena(_src, arena)

	func _ready() -> void:
		z_index = -5
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_tex = load(ARENA_PNG) if ResourceLoader.exists(ARENA_PNG) else null

	## Punto donde sale el brote (sobre la tierra, a lo largo del cantero).
	func spot(u: float = 0.5) -> Vector2:
		return Vector2(rect.position.x + rect.size.x * lerpf(0.2, 0.8, u), rect.position.y + rect.size.y * 0.62)

	func clean() -> void:
		infected = false
		hp = 3

	func _process(delta: float) -> void:
		t += delta
		breath = move_toward(breath, 1.0 if breathing else 0.0, delta * 2.5)
		if breath > 0.0 or breathing:
			queue_redraw()

	func _draw() -> void:
		if breath <= 0.01 or _tex == null:
			return
		# pulso lento y hondo, anclado abajo: la tierra se hincha y se desinfla
		var p := (sin(t * 4.2) * 0.5 + 0.5) * breath
		var sc := Vector2(1.0 + 0.012 * p, 1.0 + 0.07 * p)
		var c := Vector2(_dst.get_center().x, _dst.end.y)
		draw_set_transform(c, 0.0, sc)
		draw_texture_rect_region(_tex, Rect2(_dst.position - c, _dst.size), _src, Color(1.0 - 0.12 * p, 1.0 - 0.18 * p, 1.0 - 0.05 * p))
		draw_set_transform(Vector2.ZERO)
		# grietas que tiemblan sobre la tierra del cantero
		var crack := Spr.tex("boss_rootkit_crack")
		if crack:
			for k in 3:
				var u := 0.25 + 0.25 * k
				var at := Vector2(rect.position.x + rect.size.x * u + sin(t * 31.0 + k) * 2.0 * breath, rect.position.y + rect.size.y * 0.5)
				var s := 0.55 * (0.8 + 0.2 * sin(t * 4.2 + k))
				draw_set_transform(at, 0.0, Vector2(s, s * 0.55))
				draw_texture(crack, -crack.get_size() * 0.5, Color(1, 1, 1, 0.85 * breath))
				draw_set_transform(Vector2.ZERO)


# ====================================================================================
# NÚCLEO: viaja bajo tierra entre canteros; solo se ve la pista (grietas) hasta que se expone
# ====================================================================================

class Core extends Node2D:
	signal arrived
	signal exposed_changed(on: bool)
	const SPEED := 380.0
	const TRAIL_STEP := 30.0
	const TRAIL_LIFE := 2.4
	## El bulbo expuesto se dibuja más chico que su recorte (cabe en el cantero).
	const DRAW_SCALE := 0.62
	var pos := Vector2.ZERO
	var exposed := false
	var dazed := false
	var moving := false
	var beds: Array = []
	var bed := -1
	var face := -1.0
	var t := 0.0
	var _exp_left := 0.0
	var _from := Vector2.ZERO
	var _to := Vector2.ZERO
	var _k := 0.0
	var _dur := 1.0
	var _trail: Array = []       ## [pos, age, seed]
	var _since := 0.0

	func _ready() -> void:
		z_index = 0
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	## Sale a la superficie `time` s: vulnerable (daño x1).
	func expose(time: float) -> void:
		_exp_left = maxf(_exp_left, time)
		if not exposed:
			exposed = true
			exposed_changed.emit(true)

	func hide_now() -> void:
		_exp_left = 0.0
		dazed = false
		if exposed:
			exposed = false
			exposed_changed.emit(false)

	## Viaja bajo tierra hasta el cantero `i` (o hasta un punto, con burrow_to_point).
	func burrow_to(i: int) -> void:
		bed = i
		var b: Node = beds[i]
		burrow_to_point(b.call("spot", randf_range(0.3, 0.7)))

	func burrow_to_point(p: Vector2) -> void:
		hide_now()
		_from = pos
		_to = p
		_k = 0.0
		_dur = maxf(0.5, _from.distance_to(_to) / SPEED)
		moving = true
		_since = TRAIL_STEP
		_set_breath()

	func stop() -> void:
		moving = false

	func _set_breath() -> void:
		for b in beds:
			if is_instance_valid(b):
				b.set("breathing", not moving and not exposed and int(b.get("index")) == bed)

	func _process(delta: float) -> void:
		t += delta
		if exposed:
			_exp_left -= delta
			if _exp_left <= 0.0:
				hide_now()
		if moving:
			_k = minf(1.0, _k + delta / _dur)
			var e := _k * _k * (3.0 - 2.0 * _k)
			var np := _from.lerp(_to, e) + Vector2(0, sin(_k * PI * 3.0) * 10.0)
			_since += np.distance_to(pos)
			if absf(np.x - pos.x) > 0.5:
				face = signf(np.x - pos.x)
			pos = np
			if _since >= TRAIL_STEP:
				_since = 0.0
				_trail.append([pos, 0.0, randf() * TAU])
			if _k >= 1.0:
				moving = false
				arrived.emit()
		for c in _trail:
			c[1] += delta
		_trail = _trail.filter(func(c: Array) -> bool: return float(c[1]) < TRAIL_LIFE)
		_set_breath()
		queue_redraw()

	func _draw() -> void:
		var crack := Spr.tex("boss_rootkit_crack")
		# rastro: grietas que tiemblan y se apagan
		for c in _trail:
			var age: float = c[1]
			var a := clampf(1.0 - age / TRAIL_LIFE, 0.0, 1.0)
			var at: Vector2 = c[0] + Vector2(sin(t * 38.0 + float(c[2])) * 2.0 * a, 0)
			_soil(at, Vector2(30, 13) * (0.8 + 0.2 * a), 0.55 * a)
			if crack:
				var s := 0.62 + 0.18 * a
				draw_set_transform(at, float(c[2]) * 0.2, Vector2(s, s * 0.6))
				draw_texture(crack, -crack.get_size() * 0.5, Color(1, 1, 1, a))
				draw_set_transform(Vector2.ZERO)
			else:
				draw_circle(at, 10.0, Color(0.35, 0.22, 0.12, a))
		# frente del túnel: montículo que tiembla fuerte
		if moving:
			var at := pos + Vector2(sin(t * 50.0) * 3.0, cos(t * 43.0) * 1.5)
			_soil(at, Vector2(44, 19), 0.7)
			# terrones que saltan del frente del túnel
			for k in 5:
				var ph := fmod(t * 2.6 + k * 0.2, 1.0)
				var dx := (float(k) - 2.0) * 9.0
				draw_rect(Rect2(at + Vector2(dx * (0.5 + ph), -38.0 * ph * (1.0 - ph) * 4.0 * 0.6 - 4.0), Vector2(5, 5)), Color(0.36, 0.23, 0.12, 1.0 - ph))
			if crack:
				var s := 1.0 + 0.08 * sin(t * 14.0)
				draw_set_transform(at, 0.0, Vector2(s, s * 0.7))
				draw_texture(crack, -crack.get_size() * 0.5)
				draw_set_transform(Vector2.ZERO)
			else:
				draw_circle(at, 16.0, Color(0.4, 0.26, 0.14))
		if exposed:
			var n := "core_dazed_0" if dazed else "core_idle_%d" % (int(t * 3.0) % 2)
			var tex := Spr.tex("boss_rootkit_" + n)
			if tex:
				var s := DRAW_SCALE * (1.0 + 0.03 * sin(t * 6.0))
				draw_set_transform(pos, 0.0, Vector2(s * (-face if face > 0.0 else 1.0), s))
				draw_texture(tex, Vector2(-tex.get_width() * 0.5, -tex.get_height()))
				draw_set_transform(Vector2.ZERO)
			else:
				draw_circle(pos + Vector2(0, -50), 40.0, CORE)

	## Mancha de tierra removida (oscura) bajo cada grieta: se lee sobre la grava clara.
	func _soil(at: Vector2, r: Vector2, a: float) -> void:
		draw_set_transform(at, 0.0, Vector2(r.x / 10.0, r.y / 10.0))
		draw_circle(Vector2.ZERO, 10.0, Color(0.2, 0.12, 0.06, a))
		draw_set_transform(Vector2.ZERO)


# ====================================================================================
# PROYECTILES y AVISOS
# ====================================================================================

const GameFeel := preload("res://scripts/combat/game_feel.gd")
const BossFx := preload("res://scripts/combat/boss_fx.gd")


class RHazard extends BossFx.Hazard:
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


## Proyectil con sprite (semillas...). Igual que el Proj de PHISHING.
class Proj extends RHazard:
	var tex_name := "p_seed"     ## boss_rootkit_<tex_name>
	var vel := Vector2.ZERO
	var r := 12.0
	var dmg := 1
	var life := 3.0
	var size := 30.0             ## lado mayor en pantalla
	var parryable := true
	var unblockable := false
	var rotate := true
	var t := 0.0
	var reflected := false

	func _ready() -> void:
		z_index = 6
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(delta: float) -> void:
		t += delta
		global_position += vel * delta
		if reflected:
			if is_instance_valid(boss) and global_position.distance_to(boss.call("lock_point")) < 70.0:
				boss.call("take_hit", 3, global_position)
				GameFeel.parry_burst(get_parent(), global_position, 30.0)
				queue_free()
				return
		elif touch_any(r):
			if first_hit():
				if parryable and parried():
					_who().call("take_hit", dmg, global_position, false)
					reflected = true
					vel = ((boss.call("lock_point") as Vector2) - global_position).normalized() * maxf(vel.length() * 1.2, 520.0) if is_instance_valid(boss) else -vel
					GameFeel.parry_burst(get_parent(), global_position, 30.0)
				else:
					hurt(dmg, unblockable or not parryable)
					queue_free()
					return
			_victim = null
		if t > life:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var tex := Spr.tex("boss_rootkit_" + tex_name)
		if tex == null:
			draw_circle(Vector2.ZERO, r, PETAL)
			return
		var k := size / maxf(tex.get_width(), tex.get_height())
		# las semillas están dibujadas de punta hacia arriba: girar para que apunten a donde van
		draw_set_transform(Vector2.ZERO, (vel.angle() + PI * 0.5) if rotate else 0.0, Vector2(k, k))
		draw_texture(tex, -tex.get_size() * 0.5, Color(1, 0.95, 0.6) if reflected else Color.WHITE)
		draw_set_transform(Vector2.ZERO)


## EMBOSCADA: la tierra se levanta bajo el jugador (aviso) y después sale el brote de golpe.
class Mound extends RHazard:
	var warn := 0.7
	var rx := 62.0
	var dmg := 2
	var t := 0.0
	var burst := false

	func _ready() -> void:
		z_index = -4
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(delta: float) -> void:
		t += delta
		if not burst and t >= warn:
			burst = true
			for v in victims():
				_victim = v
				if feet_in(global_position, rx) and first_hit("burst%d" % v.get_instance_id()):
					hurt(dmg, false)
			_victim = null
			GameFeel.dust(get_parent(), global_position, 10, Vector2(0, -60), 6.0, Vector2(40, 10))
		if t > warn + 0.5:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := clampf(t / warn, 0.0, 1.0)
		if not burst:
			ellipse(Vector2.ZERO, Vector2(rx, rx * 0.5) * (0.6 + 0.4 * k), Color(DANGER, 0.18 + 0.2 * k))
			ellipse_line(Vector2.ZERO, Vector2(rx, rx * 0.5), Color(DANGER, 0.7), 2.0)
		var crack := Spr.tex("boss_rootkit_crack")
		if crack:
			var s := 0.6 + 0.5 * k
			var sh := Vector2(sin(t * 60.0) * 3.0 * k, -6.0 * k)
			draw_set_transform(sh, 0.0, Vector2(s, s * 0.65))
			draw_texture(crack, -crack.get_size() * 0.5, Color(1, 1, 1, 1.0 if not burst else clampf(1.0 - (t - warn) / 0.5, 0.0, 1.0)))
			draw_set_transform(Vector2.ZERO)


# ====================================================================================
# TANQUE y MANGUERA (abajo a la derecha, sobre los pintados del fondo)
# ====================================================================================

## Medidas sobre arena_rootkit.png (px del PNG).
const TANK_PX := Rect2(1500, 600, 150, 240)
## Vidrio con agua (de la línea de agua pintada al fondo del vidrio).
const GLASS_PX := Rect2(1517, 694, 115, 86)
## Canilla: de ahí sale la manguera.
const FAUCET_PX := Vector2(1547, 770)
## Manguera enrollada pintada, y un parche de grava del mismo tamaño para taparla mientras se usa.
const COIL_PX := Rect2(1360, 770, 128, 74)
const GRAVEL_PX := Rect2(1360, 688, 128, 74)
const HOSE_GREEN := Color(0.2, 0.62, 0.22)
const HOSE_DARK := Color(0.05, 0.2, 0.06)
const WATER := Color(0.55, 0.9, 1.0)

## Vacía el vidrio pintado: los píxeles cian del agua pasan a vidrio gris claro.
const GLASS_SHADER := """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float cyan = step(c.r + 0.12, c.b) * step(c.r + 0.08, c.g);
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 glass = mix(vec3(lum), vec3(0.78, 0.87, 0.88), 0.45);
	COLOR = vec4(mix(c.rgb, glass, cyan * 0.92), c.a);
}
"""


class Tank extends Node2D:
	const DRAIN_PER_S := 1.0 / 12.0
	const REFILL_PER_S := 1.0 / 8.0
	var water := 1.0             ## 0..1
	var spraying := false
	var arena := Rect2()
	var t := 0.0
	var _glass: Node2D

	func setup(a: Rect2) -> void:
		arena = a

	func _ready() -> void:
		z_index = -4
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_glass = GlassEmpty.new()
		_glass.tank = self
		var m := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = GLASS_SHADER
		m.shader = sh
		_glass.material = m
		add_child(_glass)

	## Punto de la canilla, en coordenadas de la arena.
	func faucet() -> Vector2:
		return Bed.img_to_arena(Rect2(FAUCET_PX, Vector2.ONE), arena).position

	func rect() -> Rect2:
		return Bed.img_to_arena(TANK_PX, arena)

	func refill() -> void:
		water = 1.0

	func _process(delta: float) -> void:
		t += delta
		if spraying:
			water = maxf(0.0, water - DRAIN_PER_S * delta)
		else:
			water = minf(1.0, water + REFILL_PER_S * delta)
		_glass.queue_redraw()
		queue_redraw()

	func _draw() -> void:
		# línea de agua (brilla) y aviso cuando está vacío
		var g := Bed.img_to_arena(GLASS_PX, arena)
		var y := g.end.y - g.size.y * water
		if water > 0.01:
			draw_line(Vector2(g.position.x + 2, y), Vector2(g.end.x - 2, y), Color(0.85, 1.0, 1.0, 0.9), 2.0)
		elif fmod(t, 0.5) < 0.3:
			draw_rect(g.grow(2.0), Color(1, 0.4, 0.3, 0.8), false, 2.0)


## El vidrio vacío por encima de la línea de agua (recorte del fondo con GLASS_SHADER).
class GlassEmpty extends Node2D:
	var tank: Tank
	var _tex: Texture2D

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_tex = load(ARENA_PNG) if ResourceLoader.exists(ARENA_PNG) else null

	func _draw() -> void:
		if _tex == null or tank == null:
			return
		var empty := 1.0 - tank.water
		if empty <= 0.005:
			return
		var src := Rect2(GLASS_PX.position, Vector2(GLASS_PX.size.x, GLASS_PX.size.y * empty))
		draw_texture_rect_region(_tex, Bed.img_to_arena(src, tank.arena), src)


## La manguera: un jugador a la vez. Mientras la tiene, K riega (cono corto de agua).
class Hose extends Node2D:
	const MAX_LEN := 520.0
	const GRAB_R := 120.0
	const CONE_LEN := 140.0
	const CONE_DEG := 50.0
	var tank: Tank
	var boss: Node
	var holder: Node2D = null
	var aim := Vector2.LEFT
	var t := 0.0
	var _spray_left := 0.0
	var _dir := Vector2.ZERO
	var _fx_cd := 0.0
	var _hint := 0.0
	var _tex: Texture2D

	func _ready() -> void:
		z_index = -3
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_tex = load(ARENA_PNG) if ResourceLoader.exists(ARENA_PNG) else null

	func _exit_tree() -> void:
		drop()

	func can_grab(p: Node2D) -> bool:
		if holder != null or p == null or not is_instance_valid(p) or tank == null:
			return false
		if bool(p.get("coop_ko")) or bool(p.get("_knocked_down")):
			return false
		return p.global_position.distance_to(tank.faucet()) < GRAB_R

	func grab(p: Node2D) -> void:
		if not can_grab(p):
			return
		holder = p
		_hint = 3.0
		var cc: Node = p.get("class_controller")
		if cc:
			cc.set("special_override", Callable(self, "_on_special"))

	## Suelta la manguera (vuelve enrollada junto al tanque) y devuelve el especial de la clase.
	func drop() -> void:
		if holder != null and is_instance_valid(holder):
			var cc: Node = holder.get("class_controller")
			if cc:
				cc.set("special_override", Callable())
		holder = null
		_spray_left = 0.0
		if tank:
			tank.spraying = false

	## Riega `dur` s hacia `dir` (Vector2.ZERO = hacia donde mira el jugador). Lo usa K y las pruebas.
	func spray(dur: float, dir: Vector2 = Vector2.ZERO) -> void:
		_spray_left = dur
		_dir = dir

	func _on_special() -> void:
		spray(0.45)

	func _hand() -> Vector2:
		return holder.global_position + Vector2(aim.x * 16.0, -30.0)

	func _unhandled_input(event: InputEvent) -> void:
		if tank == null:
			return
		for p in get_tree().get_nodes_in_group("player"):
			if not (p is Node2D) or not p.has_method("act"):
				continue
			if not event.is_action_pressed(str(p.call("act", "interact"))):
				continue
			if holder == p:
				drop()
				get_viewport().set_input_as_handled()
				return
			if can_grab(p):
				grab(p)
				get_viewport().set_input_as_handled()
				return

	func _process(delta: float) -> void:
		t += delta
		_hint = maxf(0.0, _hint - delta)
		if holder != null:
			if not is_instance_valid(holder) or bool(holder.get("coop_ko")) or bool(holder.get("_knocked_down")) \
					or holder.global_position.distance_to(tank.faucet()) > MAX_LEN:
				drop()
		var spraying := false
		if holder != null:
			var fv: Vector2 = holder.get("facing_vec") if holder.get("facing_vec") != null else Vector2.LEFT
			aim = _dir if _dir != Vector2.ZERO else (fv if fv != Vector2.ZERO else aim)
			aim = aim.normalized()
			if holder.has_method("act") and Input.is_action_pressed(str(holder.call("act", "action_secondary"))):
				_spray_left = maxf(_spray_left, 0.08)
			if _spray_left > 0.0:
				_spray_left -= delta
				spraying = tank.water > 0.0
			if _spray_left <= 0.0:
				_dir = Vector2.ZERO
		tank.spraying = spraying
		if spraying:
			_fx_cd -= delta
			if _fx_cd <= 0.0:
				_fx_cd = 0.12
				var tip := _hand() + aim * CONE_LEN * 0.85
				if is_instance_valid(boss) and boss.has_method("water_hit"):
					boss.call("water_hit", tip, _hand(), aim)
		queue_redraw()

	func _draw() -> void:
		var f := tank.faucet() if tank else Vector2.ZERO
		if holder == null:
			# enrollada (la pintada del fondo); aviso si alguien está cerca
			for p in get_tree().get_nodes_in_group("player"):
				if p is Node2D and can_grab(p):
					var txt := "%s  agarrar manguera" % GameState.btn("interact")
					_label(f + Vector2(0, -150), txt, Color(0.8, 1.0, 0.7))
					break
			return
		# tapa la manguera enrollada pintada con grava (la manguera está en uso)
		if _tex:
			draw_texture_rect_region(_tex, Bed.img_to_arena(COIL_PX, tank.arena), GRAVEL_PX)
		# manguera estirada de la canilla a la mano, con una curva que se tensa al alejarse
		var h := _hand()
		var d := f.distance_to(h)
		var sag := clampf(1.0 - d / MAX_LEN, 0.0, 1.0) * 60.0 + 6.0
		var mid := (f + h) * 0.5 + Vector2(0, sag)
		var pts := PackedVector2Array()
		for i in 17:
			var u := i / 16.0
			pts.append(f.lerp(mid, u).lerp(mid.lerp(h, u), u))
		var tense := d > MAX_LEN * 0.85
		draw_polyline(pts, HOSE_DARK, 9.0)
		draw_polyline(pts, Color(0.85, 0.3, 0.2) if tense and fmod(t, 0.3) < 0.15 else HOSE_GREEN, 5.0)
		# chorro
		if tank.spraying:
			var wt := Spr.tex("boss_rootkit_p_water")
			if wt:
				var k := CONE_LEN / float(wt.get_width())
				var wob := 1.0 + sin(t * 30.0) * 0.06
				# p_water está dibujado apuntando a la IZQUIERDA (boquilla a la izquierda): girar para que salga de la mano
				draw_set_transform(h + aim * CONE_LEN * 0.5, (aim).angle() + PI, Vector2(k * wob, k * 0.9))
				draw_texture(wt, -wt.get_size() * 0.5, Color(1, 1, 1, 0.95))
				draw_set_transform(Vector2.ZERO)
			else:
				draw_line(h, h + aim * CONE_LEN, WATER, 8.0)
		elif tank.water <= 0.0 and (Input.is_action_pressed(str(holder.call("act", "action_secondary"))) if holder.has_method("act") else false):
			_label(h + Vector2(0, -70), "¡SIN AGUA!", Color(1, 0.5, 0.4))
		if _hint > 0.0:
			_label(h + Vector2(0, -95), "%s regar  ·  %s soltar" % [GameState.btn("action_secondary"), GameState.btn("interact")], Color(0.8, 1.0, 0.7))

	func _label(at: Vector2, txt: String, col: Color) -> void:
		var fnt := ThemeDB.fallback_font
		var w := fnt.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 16.0
		draw_rect(Rect2(at.x - w * 0.5, at.y - 18, w, 24), Color(0.02, 0.05, 0.02, 0.8))
		draw_rect(Rect2(at.x - w * 0.5, at.y - 18, w, 24), col, false, 1.5)
		draw_string(fnt, Vector2(at.x - w * 0.5 + 8, at.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)


## Tierra mojada: se oscurece y las raíces brillan unos segundos, en dirección al núcleo.
class RootGlow extends Node2D:
	const LIFE := 3.0
	var toward := Vector2.ZERO   ## dirección al núcleo (ZERO = sin pista)
	var reach := 0.0             ## largo del rastro de raíces hacia el núcleo
	var t := 0.0

	func _init() -> void:
		add_to_group("rootkit_glow")

	func _ready() -> void:
		z_index = -6
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(delta: float) -> void:
		t += delta
		if t > LIFE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var a := clampf(1.0 - (t - LIFE * 0.6) / (LIFE * 0.4), 0.0, 1.0)
		# mancha mojada (tierra oscura)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(5.0, 2.2))
		draw_circle(Vector2.ZERO, 10.0, Color(0.1, 0.06, 0.03, 0.7 * a))
		draw_set_transform(Vector2.ZERO)
		var tex := Spr.tex("boss_rootkit_root_glow")
		var pulse := 0.75 + 0.25 * sin(t * 7.0)
		# rastro de raíces brillantes que señala hacia donde está el núcleo
		if toward != Vector2.ZERO and reach > 10.0:
			var n := maxi(2, int(reach / 26.0))
			var prev := Vector2.ZERO
			for i in n:
				var u := float(i + 1) / float(n)
				var p := toward * reach * u + toward.orthogonal() * sin(u * 9.0 + t * 2.0) * 7.0
				var ga := a * pulse * (1.0 - u * 0.5)
				draw_line(prev, p, Color(0.02, 0.08, 0.08, ga), 9.0)
				draw_line(prev, p, Color(0.45, 1.0, 1.0, ga), 4.0)
				draw_circle(p, 3.0, Color(0.85, 1.0, 1.0, ga))
				prev = p
		if tex:
			var k := 0.72
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k * 0.62))
			draw_texture(tex, -tex.get_size() * 0.5, Color(1.2, 1.2, 1.2, a * pulse))
			draw_set_transform(Vector2.ZERO)


## Salpicadura al exponer el núcleo o limpiar un cantero.
class Splash extends Node2D:
	var t := 0.0

	func _ready() -> void:
		z_index = 7
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(delta: float) -> void:
		t += delta
		if t > 0.45:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var tex := Spr.tex("boss_rootkit_p_splash")
		var k := 1.0 + t * 1.6
		var a := clampf(1.0 - t / 0.45, 0.0, 1.0)
		if tex:
			for sx in [-1.0, 1.0]:
				draw_set_transform(Vector2(sx * 16.0 * k, -10.0), 0.0, Vector2(sx * k, k))
				draw_texture(tex, -tex.get_size() * 0.5, Color(1, 1, 1, a))
				draw_set_transform(Vector2.ZERO)
		else:
			draw_circle(Vector2.ZERO, 20.0 * k, Color(WATER, a))
