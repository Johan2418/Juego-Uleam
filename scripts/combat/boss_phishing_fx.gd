extends RefCounted
## Efectos y cuerpo del boss de la Historia nº 2: PHISHING (pez abisal del lab de biología marina).
## Sprites recortados con tools/slice_phishing_sheets.py: assets/sprites/bosses/phishing/boss_phishing_<pose>.png
## (pies = el anzuelo más bajo, abajo al centro; dibujados mirando a la IZQUIERDA).
## Sin class_name: cargar con preload("res://scripts/combat/boss_phishing_fx.gd").

const Spr := preload("res://scripts/combat/boss_sprites.gd")
const BossFx := preload("res://scripts/combat/boss_fx.gd")
const GameFeel := preload("res://scripts/combat/game_feel.gd")

## Colores del jefe (piel morada, luz cian del señuelo).
const SKIN := Color(0.24, 0.18, 0.42)
const BELLY := Color(0.42, 0.55, 0.78)
const LURE := Color("4fe3f0")
const LINE := Color(0.04, 0.03, 0.08)
const DANGER := Color(1.0, 0.25, 0.2)


## Cuerpo del pez. Mismo contrato que Body del leak: act / windup / atk_phase / recover / hurt_wobble.
class Body extends Node2D:
	var mood := 0            ## 0 normal, 1 ataque, 2 dolor
	var walk := 0.0          ## 0..1.5 nadando (velocidad)
	var lean := 0.0
	var face := -1.0         ## 1 mira a la derecha, -1 a la izquierda (como está dibujado)
	var pose := ""           ## pose forzada ("hide_0", "dazed_0"...); "" = automática
	var atk_pose := "bite_0" ## pose al soltar el ataque actual (ATK_POSE en boss_phishing.gd)
	var wind_pose := "wind_0"
	var scale_mult := 1.0    ## 1.0, o 2.0 inflado (ballena: whale8 se dibujó a tamaño normal)
	var hover := 14.0        ## flota: alto sobre su sombra (dentro / asomado del tanque: más alto)
	var squeeze := 1.0       ## escala extra (escondido en el tanque: más chico para que quepa)
	var reach := Vector2.ZERO  ## estirón del cuerpo hacia el jugador (mordida desde el tanque)
	var lure_glow := 0.0     ## escondido: solo se ve la luz del señuelo (0..1)
	var lure_pos := Vector2.ZERO
	var _glow: LureGlow
	var t := 0.0
	var _cur := ""
	var _old_tex: Texture2D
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
		_glow = LureGlow.new()
		_glow.body = self
		_glow.z_index = 3        ## por encima del frente del tanque (agua, paredes)
		add_child(_glow)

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

	## Pose del sprite (sin el prefijo "boss_phishing_").
	func _sprite_name() -> String:
		var n := ""
		if pose != "":
			n = pose
		elif mood == 2:
			n = "hurt_0"
		elif mood == 1:
			match atk_phase():
				"wind":
					n = wind_pose
				"act", "follow":
					n = atk_pose
				_:
					n = "idle_%d" % (int(t * 6.0) % 2)
		elif walk > 0.25:
			n = "swim_%d" % (int(t * 5.0) % 2)
		else:
			n = "idle_%d" % (int(t * 2.5) % 2)
		if scale_mult > 1.0 and not n.begins_with("whale_") and not n.begins_with("morph_"):
			var w := "whale_" + ("idle_0" if n.begins_with("idle") else ("swim_0" if n.begins_with("swim") else ("hurt_0" if n in ["hurt_0", "dazed_0"] else "idle_0")))
			if Spr.tex("boss_phishing_" + w) != null:
				n = w
		return n

	func _flip() -> bool:
		return face > 0.0

	func _draw() -> void:
		var n := _sprite_name()
		var tex: Texture2D = Spr.tex("boss_phishing_" + n)
		if tex == null:
			n = "idle_0"
			tex = Spr.tex("boss_phishing_idle_0")
		if tex == null:
			_draw_fallback()
			return
		if n != _cur:
			var same_group := _cur.rstrip("0123456789") == n.rstrip("0123456789")
			_old_tex = Spr.tex("boss_phishing_" + _cur) if _cur != "" else null
			_blend = 1.0 if _snap else (0.35 if same_group else 0.0)
			_snap = false
			if not same_group:
				_pop = 1.0
			_cur = n
		# flota: vaivén suave; se encoge al prepararse y se estira al morder
		var bob := sin(t * 2.2) * 4.0
		var sx := 1.0 + _pop * _pop * 0.1 - _hit * 0.1
		var sy := 1.0 - _pop * _pop * 0.08 + _hit * 0.08 + sin(t * 2.2 + 0.6) * 0.02
		var off := Vector2(0, -hover + bob) + reach
		if mood == 1:
			var ph := atk_phase()
			if ph == "wind":
				var coil := 0.35 + 0.65 * (1.0 if _wind <= 0.0 else clampf(1.0 - _wind / _wind_d, 0.0, 1.0))
				sx += coil * 0.05
				sy -= coil * 0.07
				off.x += -face * coil * 9.0 + sin(t * 55.0) * 1.6 * coil
			elif ph == "act":
				off.x += face * 14.0
				sx += 0.08
		if _hit > 0.0:
			off.x += sin(t * 70.0) * 4.0 * _hit
		var sc := Vector2(sx, sy) * scale_mult * squeeze
		var col := modulate_body()
		_tex_feet(tex, off, sc, col)
		if _old_tex and _blend < 1.0:
			_tex_feet(_old_tex, off, sc, Color(col, col.a * (1.0 - _blend)))
		# luz del señuelo (delante de la cara, arriba): la dibuja _glow por encima del agua del tanque
		lure_pos = off + Vector2(face * 62.0, -tex.get_height() * 0.72) * sc + Vector2(sin(t * 1.7) * 6.0, sin(t * 2.3) * 4.0)
		if is_instance_valid(_glow):
			_glow.queue_redraw()

	## Escondido el pez se ve oscuro (detrás del vidrio); el señuelo brilla aparte.
	func modulate_body() -> Color:
		return Color(1, 1, 1).lerp(Color(0.35, 0.45, 0.6), clampf(lure_glow, 0.0, 1.0) * 0.8)

	func _tex_feet(tex: Texture2D, off: Vector2, sc: Vector2, col: Color) -> void:
		var fx := -1.0 if _flip() else 1.0
		draw_set_transform(off, lean * 0.3, Vector2(sc.x * fx, sc.y))
		draw_texture(tex, Vector2(-tex.get_width() * 0.5, -tex.get_height()), col)
		draw_set_transform(Vector2.ZERO)

	## Sin PNG (aún no importado): un pez simple por código.
	func _draw_fallback() -> void:
		var c := Vector2(0, -90 - hover + sin(t * 2.2) * 4.0) * scale_mult
		var r := 62.0 * scale_mult
		draw_circle(c, r + 3.0, LINE)
		draw_circle(c, r, SKIN)
		draw_circle(c + Vector2(0, r * 0.35), r * 0.6, BELLY)
		draw_circle(c + Vector2(face * r * 1.25, -r * 0.6), 9.0 * scale_mult, LURE)
		draw_circle(c + Vector2(face * r * 0.35, -r * 0.25), 8.0 * scale_mult, Color.WHITE)


## Luz del señuelo del pez escondido (sobre el agua del tanque, así se ve clara y moviéndose).
class LureGlow extends Node2D:
	var body: Node2D

	func _draw() -> void:
		var g: float = body.get("lure_glow")
		if g <= 0.0:
			return
		var lp: Vector2 = body.get("lure_pos")
		var t: float = body.get("t")
		var pulse := 0.7 + 0.3 * sin(t * 5.0)
		draw_circle(lp, 46.0 * g, Color(LURE, 0.18 * g * pulse))
		draw_circle(lp, 28.0 * g, Color(LURE, 0.35 * g * pulse))
		draw_circle(lp, 15.0 * g, Color(LURE, 0.75 * g * pulse))
		draw_circle(lp, 7.0 * g, Color(1, 1, 1, g))


## Texto sobre la cabeza (nombre del ataque, frases).
class Bubble extends Node2D:
	var text := ""
	var col := Color.WHITE
	var life := 0.0
	var t := 0.0

	func _ready() -> void:
		z_index = 30
		position = Vector2(0, -215)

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
		draw_rect(Rect2(-w * 0.5, -22, w, 28), Color(0.02, 0.05, 0.08, 0.85 * a))
		draw_rect(Rect2(-w * 0.5, -22, w, 28), Color(col, a), false, 2.0)
		draw_string(f, Vector2(-w * 0.5 + 10, -3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(col, a))


# ====================================================================================
# TANQUE CILÍNDRICO (centro de la sala): el pez se esconde dentro en la fase 1
# ====================================================================================

class Tank extends Node2D:
	## Escala del sprite (tank: 65x112 -> ~188x325). El vidrio (filas 24-80 del sprite, ~162 px) mide
	## ~1.3 veces el pez tal como se dibuja en la fase 1 (IN_SCALE de boss_phishing.gd: 0.7 x 178 = 125).
	const K := 2.9
	## Interior del vidrio en px del sprite (x0, y0, x1, y1).
	const GLASS := Rect2(9, 24, 47, 56)
	var broken := false
	var boss: Node2D
	var t := 0.0
	var crack := 0.0             ## 0..1 grietas antes de romperse (golpes del pez)
	var _shake := 0.0
	var _wall: StaticBody2D
	var _front: TankFront

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_wall = StaticBody2D.new()
		_wall.collision_layer = 1
		_wall.collision_mask = 0
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(170, 30)
		cs.shape = sh
		cs.position = Vector2(0, -12)
		_wall.add_child(cs)
		add_child(_wall)
		if is_instance_valid(boss) and boss is PhysicsBody2D:
			(boss as PhysicsBody2D).add_collision_exception_with(_wall)
		# capa de adelante: agua del tanque, paredes y base (el pez queda dentro del vidrio)
		_front = TankFront.new()
		_front.tank = self
		_front.z_index = 2
		add_child(_front)

	## Alto del borde de arriba del vidrio (desde la base).
	func rim() -> float:
		return (112.0 - GLASS.position.y) * K

	## Alto del fondo del vidrio (desde la base).
	func floor_h() -> float:
		return (112.0 - GLASS.end.y) * K

	func bump(strength: float = 1.0) -> void:
		_shake = 1.0 * strength
		crack = minf(1.0, crack + 0.5)

	func shatter() -> void:
		if broken:
			return
		broken = true
		crack = 1.0
		if is_instance_valid(_wall):
			_wall.queue_free()
		if is_instance_valid(_front):
			_front.queue_free()

	func offset() -> Vector2:
		return Vector2(sin(t * 60.0) * 4.0 * _shake, 0)

	func _process(delta: float) -> void:
		t += delta
		_shake = move_toward(_shake, 0.0, delta * 3.0)
		queue_redraw()

	func _draw() -> void:
		var tex := Spr.tex("boss_phishing_tank_broken" if broken else "boss_phishing_tank")
		var off := offset()
		if tex == null:
			draw_rect(Rect2(off + Vector2(-90, -rim()), Vector2(180, rim())), Color(0.3, 0.7, 0.85, 0.4))
			return
		draw_set_transform(off, 0.0, Vector2(K, K))
		draw_texture(tex, Vector2(-tex.get_width() * 0.5, -tex.get_height()))
		draw_set_transform(Vector2.ZERO)


## Frente del tanque (sobre el pez): agua azul translúcida en el vidrio, reflejos, paredes, base y grietas.
class TankFront extends Node2D:
	var tank: Tank

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var tex := Spr.tex("boss_phishing_tank")
		if tex == null or not is_instance_valid(tank):
			return
		var k := Tank.K
		var off := tank.offset()
		var w := tex.get_width()
		var h := tex.get_height()
		var o := off + Vector2(-w * 0.5 * k, -h * k)
		var g := Tank.GLASS
		var glass := Rect2(o + g.position * k, g.size * k)
		# agua: un poco por debajo del borde, con la superficie que ondula
		var surf := glass.position.y + 10.0 + sin(tank.t * 2.0) * 2.0
		draw_rect(Rect2(glass.position.x, surf, glass.size.x, glass.end.y - surf), Color(0.12, 0.5, 0.78, 0.36))
		draw_line(Vector2(glass.position.x, surf), Vector2(glass.end.x, surf), Color(0.7, 0.95, 1.0, 0.6), 2.0)
		# reflejos verticales del vidrio
		for i in 2:
			var x := glass.position.x + glass.size.x * (0.18 + 0.1 * i)
			draw_rect(Rect2(x, glass.position.y + 6, 4.0 - i * 2.0, glass.size.y - 12), Color(1, 1, 1, 0.22))
		# burbujas que suben
		for i in 5:
			var by := glass.end.y - fposmod(tank.t * (30.0 + i * 7.0) + i * 41.0, glass.end.y - surf)
			var bx := glass.position.x + glass.size.x * (0.2 + 0.15 * i) + sin(tank.t * 3.0 + i) * 4.0
			draw_circle(Vector2(bx, by), 2.5, Color(0.85, 0.97, 1.0, 0.55))
		# paredes laterales y base del sprite, delante del pez (así queda DENTRO del vidrio)
		# (también el aro de adelante de la tapa, filas 12-24: el pez sale por la boca del tanque)
		var parts := [Rect2(0, 12, w, g.position.y - 12), Rect2(0, g.position.y, g.position.x, g.size.y),
			Rect2(g.end.x, g.position.y, w - g.end.x, g.size.y), Rect2(0, g.end.y, w, h - g.end.y)]
		for r in parts:
			draw_texture_rect_region(tex, Rect2(o + r.position * k, r.size * k), r)
		if tank.crack > 0.0:
			var c := Color(1, 1, 1, 0.8)
			var cp := glass.get_center() + Vector2(0, -10)
			for i in int(3 + tank.crack * 6):
				var a := -PI * 0.5 + (i - 3) * 0.55 + sin(i * 7.3) * 0.2
				var len := (26.0 + 46.0 * tank.crack) * (0.6 + 0.4 * absf(sin(i * 3.1)))
				draw_line(cp, cp + Vector2(cos(a), sin(a)) * len, c, 2.0)


# ====================================================================================
# AGUA (fase 2+): capa translúcida animada sobre el piso
# ====================================================================================

class Water extends Node2D:
	var arena: Rect2
	var level := 0.0             ## 0..1 (la del boss)
	var t := 0.0

	func _ready() -> void:
		z_index = -5

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		if level <= 0.01:
			return
		var a := clampf(level, 0.0, 1.0)
		var r := arena
		draw_rect(r, Color(0.12, 0.42, 0.62, 0.26 * a))
		# ondas que se desplazan y destellos (cáusticas)
		var rows := 14
		for i in rows:
			var y := r.position.y + (i + 0.5) * r.size.y / rows
			var pts := PackedVector2Array()
			var x := r.position.x
			while x <= r.end.x:
				pts.append(Vector2(x, y + sin(x * 0.03 + t * 1.6 + i) * 3.0))
				x += 24.0
			draw_polyline(pts, Color(0.6, 0.9, 1.0, 0.14 * a), 2.0)
		for i in 26:
			var px := r.position.x + fposmod(i * 97.0 + t * (8.0 + i % 5), r.size.x)
			var py := r.position.y + fposmod(i * 61.0 + sin(t + i) * 10.0, r.size.y)
			var blink := 0.5 + 0.5 * sin(t * 3.0 + i * 1.7)
			draw_rect(Rect2(px, py, 6, 2), Color(0.85, 0.97, 1.0, 0.3 * a * blink))


## Base de peligros del pez (parry igual que el leak).
class PHazard extends BossFx.Hazard:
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


# ====================================================================================
# PROYECTILES con sprite: burbujas, arpón
# ====================================================================================

class Proj extends PHazard:
	var tex_name := "p_bubble"   ## boss_phishing_<tex_name>
	var vel := Vector2.ZERO
	var r := 14.0
	var dmg := 1
	var life := 4.0
	var size := 30.0             ## lado mayor en pantalla
	var parryable := true
	var unblockable := false
	var rotate := false          ## gira con la dirección (arpón)
	var wobble := 0.0            ## burbujas: ondulan al subir
	var t := 0.0
	var reflected := false

	func _ready() -> void:
		z_index = 6
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(delta: float) -> void:
		t += delta
		var v := vel
		if wobble > 0.0:
			v += vel.orthogonal().normalized() * sin(t * 7.0) * wobble
		global_position += v * delta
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
					_pop()
					return
			_victim = null
		if t > life:
			_pop()
			return
		queue_redraw()

	func _pop() -> void:
		if tex_name.begins_with("p_bubble"):
			GameFeel.dust(get_parent(), global_position, 4, Vector2.ZERO, 3.0, Vector2(12, 12))
		queue_free()

	func _draw() -> void:
		var tex := Spr.tex("boss_phishing_" + tex_name)
		if tex == null:
			draw_circle(Vector2.ZERO, r, Color(LURE, 0.7))
			return
		var k := size / maxf(tex.get_width(), tex.get_height())
		draw_set_transform(Vector2.ZERO, vel.angle() if rotate else 0.0, Vector2(k, k))
		draw_texture(tex, -tex.get_size() * 0.5, Color(1, 0.95, 0.6) if reflected else Color.WHITE)
		draw_set_transform(Vector2.ZERO)


# ====================================================================================
# ZONA en el piso: aviso rojo (elipse) y luego el golpe (mordida desde el tanque, embestida...)
# ====================================================================================

class Zone extends PHazard:
	var rx := 80.0
	var warn := 0.6
	var dmg := 2
	var hold := 0.12             ## tiempo que daña después del aviso
	var unblockable := false
	var t := 0.0

	func _ready() -> void:
		z_index = -4

	func _process(delta: float) -> void:
		t += delta
		if t >= warn and t < warn + hold:
			for v in victims():
				_victim = v
				if feet_in(global_position, rx) and first_hit():
					hurt(dmg, unblockable)
			_victim = null
		if t > warn + hold + 0.25:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		if t < warn:
			var k := t / warn
			ellipse(Vector2.ZERO, Vector2(rx, rx * 0.5), Color(DANGER, 0.12 + 0.12 * k))
			ellipse_line(Vector2.ZERO, Vector2(rx, rx * 0.5), Color(DANGER, 0.85), 2.0)
			ellipse(Vector2.ZERO, Vector2(rx, rx * 0.5) * k, Color(DANGER, 0.22))
		else:
			var a := clampf(1.0 - (t - warn) / 0.35, 0.0, 1.0)
			ellipse(Vector2.ZERO, Vector2(rx, rx * 0.5), Color(1, 1, 1, 0.35 * a))


## Carril rojo (embestida, tragar): rectángulo desde `global_position` hacia `dir`.
class Lane extends Node2D:
	var dir := Vector2.RIGHT
	var length := 420.0
	var width := 90.0
	var life := 0.6
	var t := 0.0

	func _ready() -> void:
		z_index = -4
		add_to_group("phishing_warn")

	## Oscuridad (fase 3): círculos que dejan ver el aviso entero.
	func reveal_points() -> Array:
		var out: Array = []
		var n := maxi(2, int(length / 110.0) + 1)
		for i in n:
			out.append([global_position + dir * length * (float(i) / (n - 1)), width * 0.75])
		return out

	func _process(delta: float) -> void:
		t += delta
		if t > life:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := clampf(t / life, 0.0, 1.0)
		draw_set_transform(Vector2.ZERO, dir.angle(), Vector2.ONE)
		draw_rect(Rect2(0, -width * 0.5, length, width), Color(DANGER, 0.12 + 0.1 * k))
		draw_rect(Rect2(0, -width * 0.5, length * k, width), Color(DANGER, 0.18))
		draw_rect(Rect2(0, -width * 0.5, length, width), Color(DANGER, 0.85), false, 2.0)
		draw_set_transform(Vector2.ZERO)


# ====================================================================================
# LÁTIGO DEL SEÑUELO (cast): el tallo se estira y barre un arco delante del pez
# ====================================================================================

class Whip extends PHazard:
	var from_node: Node2D        ## el boss (el tallo sale de su cabeza)
	var base_off := Vector2(0, -150)
	var radius := 240.0
	var a0 := 0.0                ## ángulo de inicio y fin del barrido
	var a1 := 1.5
	var warn := 0.6
	var sweep := 0.35
	var dmg := 2
	var t := 0.0

	func _ready() -> void:
		z_index = 7

	func _base() -> Vector2:
		return (from_node.global_position if is_instance_valid(from_node) else global_position) + base_off

	func _angle() -> float:
		var k := clampf((t - warn) / sweep, 0.0, 1.0)
		return lerpf(a0, a1, k * k * (3.0 - 2.0 * k))

	func _process(delta: float) -> void:
		t += delta
		global_position = _base()
		if t >= warn and t <= warn + sweep:
			var tip := Vector2.from_angle(_angle()) * radius
			for v in victims():
				_victim = v
				var pb := player_body() - global_position
				var proj := clampf(pb.dot(tip) / tip.length_squared(), 0.0, 1.0)
				if (tip * proj).distance_to(pb) < 30.0 and proj > 0.25 and first_hit():
					if parried():
						_who().call("take_hit", dmg, global_position + tip * proj, false)
					else:
						hurt(dmg, false)
			_victim = null
		if t > warn + sweep + 0.3:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		if t < warn:
			# aviso: abanico rojo por donde va a pasar el tallo
			var pts := PackedVector2Array([Vector2.ZERO])
			for i in 13:
				pts.append(Vector2.from_angle(lerpf(a0, a1, i / 12.0)) * radius)
			var k := t / warn
			draw_colored_polygon(pts, Color(DANGER, 0.1 + 0.12 * k))
			draw_polyline(pts, Color(DANGER, 0.8), 2.0)
			return
		var ang := _angle()
		var fade := clampf(1.0 - (t - warn - sweep) / 0.3, 0.0, 1.0)
		# estela del barrido
		for i in 5:
			var ga := lerpf(ang, a0, i * 0.08)
			draw_line(Vector2.ZERO, Vector2.from_angle(ga) * radius, Color(LURE, 0.12 * fade * (5 - i) / 5.0), 6.0)
		# tallo curvo (morado oscuro con borde) y la luz del señuelo en la punta
		var tip := Vector2.from_angle(ang) * radius
		var mid := tip * 0.5 + tip.orthogonal().normalized() * 26.0 * signf(a1 - a0)
		var curve := PackedVector2Array()
		for i in 11:
			var u := i / 10.0
			curve.append(Vector2.ZERO.lerp(mid, u).lerp(mid.lerp(tip, u), u))
		draw_polyline(curve, Color(LINE, fade), 9.0)
		draw_polyline(curve, Color(SKIN.lightened(0.25), fade), 5.0)
		draw_circle(tip, 20.0, Color(LURE, 0.3 * fade))
		draw_circle(tip, 9.0, Color(LURE, fade))
		draw_circle(tip, 4.0, Color(1, 1, 1, fade))


# ====================================================================================
# MIRA ROJA (spear): sigue al jugador y se fija
# ====================================================================================

class Reticle extends Node2D:
	var target: Node2D
	var follow := 0.6            ## sigue al objetivo este tiempo y luego queda fija
	var hold := 0.25
	var t := 0.0
	var locked := false

	func _ready() -> void:
		z_index = 20

	func _process(delta: float) -> void:
		t += delta
		if t < follow and is_instance_valid(target):
			global_position = target.global_position + Vector2(0, -32)
		else:
			locked = true
		if t > follow + hold:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := clampf(t / follow, 0.0, 1.0)
		var r := lerpf(46.0, 18.0, k)
		var col := Color(1, 0.15, 0.1, 0.9) if not locked or fmod(t, 0.1) < 0.05 else Color(1, 1, 1, 0.9)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 24, col, 2.5)
		for i in 4:
			var d := Vector2.from_angle(i * PI * 0.5)
			draw_line(d * (r - 8.0), d * (r + 10.0), col, 2.5)
		draw_circle(Vector2.ZERO, 2.5, col)


# ====================================================================================
# RESTOS (vidrio que vuela, salpicadura): solo visual
# ====================================================================================

class Debris extends Node2D:
	var tex_name := "p_glass_s"
	var vel := Vector2.ZERO
	var spin := 0.0
	var size := 30.0
	var life := 0.9
	var grow := 0.0              ## salpicadura: crece mientras se desvanece
	var gravity := 900.0
	var floor_y := 0.0           ## rebota/frena al llegar al piso (global)
	var t := 0.0
	var _rot := 0.0

	func _ready() -> void:
		z_index = 8
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_rot = randf() * TAU

	func _process(delta: float) -> void:
		t += delta
		vel.y += gravity * delta
		global_position += vel * delta
		if gravity > 0.0 and global_position.y > floor_y:
			global_position.y = floor_y
			vel = Vector2(vel.x * 0.4, -vel.y * 0.2)
			spin *= 0.4
		_rot += spin * delta
		if t > life:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var tex := Spr.tex("boss_phishing_" + tex_name)
		if tex == null:
			return
		var a := clampf(1.0 - (t - life * 0.6) / (life * 0.4), 0.0, 1.0)
		var k := size / maxf(tex.get_width(), tex.get_height()) * (1.0 + grow * t / life)
		draw_set_transform(Vector2.ZERO, _rot, Vector2(k, k))
		draw_texture(tex, -tex.get_size() * 0.5, Color(1, 1, 1, a))
		draw_set_transform(Vector2.ZERO)


# ====================================================================================
# SEÑUELOS: corazón / orbe (reales o falsos) y el aviso falso de la ayuda de Sudo
# ====================================================================================

## La pista del falso: titila a destiempo (encendido/apagado 0.08-0.3 s al azar) y proyecta debajo la
## sombra de un anzuelo. El hilo y el anzuelo que trae el arte (*_fake) NO se dibujan: se recorta arriba.
class Lure extends Node2D:
	## Filas de arriba que se recortan del sprite falso (hilo + anzuelo de lures8).
	const FAKE_CROP := {"heart": 20, "orb": 21, "help": 19}
	const HEIGHT := 26.0         ## alto en pantalla del objeto
	const FLOAT := 18.0          ## flota sobre su sombra
	const PICK_R := 30.0
	var kind := "heart"          ## heart | orb | help
	var fake := false
	var boss: Node2D
	var from := Vector2.ZERO     ## sale de la boca del pez y cae en su lugar
	var life := 11.0
	var t := 0.0
	var landed := false
	var _on := true
	var _flick := 0.2
	var _rot := -1.0             ## > 0: se está pudriendo (expuesto)
	var _spot := Vector2.ZERO

	func _ready() -> void:
		add_to_group("phishing_lure")
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		z_index = 2
		_spot = global_position
		if from != Vector2.ZERO:
			global_position = from
			var tw := create_tween()
			tw.tween_method(func(k: float) -> void:
				global_position = from.lerp(_spot, k) + Vector2(0, -sin(k * PI) * 90.0), 0.0, 1.0, 0.5)
			tw.tween_callback(func() -> void: landed = true)
		else:
			landed = true

	func _process(delta: float) -> void:
		t += delta
		if _rot >= 0.0:
			_rot += delta
			if _rot > 0.7:
				queue_free()
			queue_redraw()
			return
		if fake:
			_flick -= delta
			if _flick <= 0.0:
				_on = not _on
				_flick = randf_range(0.08, 0.3)
		if landed:
			for p in get_tree().get_nodes_in_group("player"):
				if is_instance_valid(p) and not bool(p.get("coop_ko")) and (p as Node2D).global_position.distance_to(global_position) < PICK_R:
					collect(p)
					return
		if t > life:
			modulate.a = clampf(1.0 - (t - life) / 0.4, 0.0, 1.0)
			if t > life + 0.4:
				queue_free()
				return
		queue_redraw()

	## Lo agarra un jugador: el falso lo engancha; el real cura 2 (corazón) o carga 25 % de ultimate (orbe).
	func collect(p: Node) -> void:
		if _rot >= 0.0 or not is_instance_valid(p):
			return
		if fake:
			if is_instance_valid(boss) and boss.has_method("hook"):
				boss.call("hook", p)
		elif kind == "heart":
			if p.has_method("heal"):
				p.call("heal", 2)
		elif kind == "orb":
			var cc: Node = p.get("class_controller")
			if cc and cc.has_method("_add_meter"):
				cc.call("_add_meter", 25.0)
		GameFeel.dust(get_parent(), global_position, 5, Vector2.ZERO, 3.0, Vector2(10, 6))
		queue_free()

	## Luz de las peceras: el falso queda expuesto y se pudre (fake_rot); el real no cambia.
	func expose() -> void:
		if fake and _rot < 0.0:
			_rot = 0.0
			remove_from_group("phishing_lure")

	func _tex() -> Texture2D:
		if kind == "help":
			return Spr.tex("boss_phishing_help_fake")
		return Spr.tex("boss_phishing_%s_%s" % [kind, "fake" if fake else "real"])

	func _draw() -> void:
		var bob := sin(t * 3.0) * 3.0
		var up := Vector2(0, -FLOAT + bob)
		# sombra: la del falso es la de un anzuelo
		if fake and _rot < 0.0:
			var hs := Spr.tex("boss_phishing_hook_shadow")
			if hs:
				var k := 0.75
				draw_set_transform(Vector2(0, 2), 0.0, Vector2(k, k * 0.6))
				draw_texture(hs, -hs.get_size() * 0.5, Color(0, 0, 0, 0.55))
				draw_set_transform(Vector2.ZERO)
		else:
			draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
			draw_circle(Vector2.ZERO, 11.0, Color(0, 0, 0, 0.3))
			draw_set_transform(Vector2.ZERO)
		if _rot >= 0.0:
			var rt := Spr.tex("boss_phishing_fake_rot")
			if rt:
				var a := clampf(1.0 - _rot / 0.7, 0.0, 1.0)
				var k2 := 34.0 / rt.get_height()
				draw_set_transform(up + Vector2(0, _rot * 20.0), 0.0, Vector2(k2, k2))
				draw_texture(rt, -rt.get_size() * 0.5, Color(1, 1, 1, a))
				draw_set_transform(Vector2.ZERO)
			return
		var tex := _tex()
		if tex == null:
			draw_circle(up, 10.0, Color(1, 0.3, 0.4) if kind == "heart" else LURE)
			return
		var src := Rect2(Vector2.ZERO, tex.get_size())
		if fake:
			var crop: int = FAKE_CROP.get(kind, 0)
			src = Rect2(0, crop, tex.get_width(), tex.get_height() - crop)
		var k := HEIGHT / src.size.y
		var size := src.size * k
		# brillo: el real pulsa suave; el falso titila a destiempo
		var glow := 0.5 + 0.5 * sin(t * 4.0) if not fake else (1.0 if _on else 0.15)
		draw_circle(up, 16.0, Color(1, 1, 1, 0.12 + 0.12 * glow))
		var col := Color(1, 1, 1, 1.0 if (not fake or _on) else 0.55)
		draw_texture_rect_region(tex, Rect2(up - size * 0.5, size), src, col)


## Hilo del anzuelo: del jugador enganchado a la boca del pez. Un compañero lo corta a golpes
## (caja de golpe en la capa 2, como los jefes); el propio enganchado no puede (machaca el QTE).
class HookLine extends Node2D:
	var boss: Node2D
	var p: Node2D
	var t := 0.0
	var _seg: SegmentShape2D

	func _ready() -> void:
		z_index = 7
		var hurt := Area2D.new()
		hurt.name = "Hurtbox"
		hurt.collision_layer = 2
		hurt.collision_mask = 0
		hurt.monitoring = false
		var cs := CollisionShape2D.new()
		_seg = SegmentShape2D.new()
		cs.shape = _seg
		hurt.add_child(cs)
		add_child(hurt)

	func ends() -> Array:
		var a := (p.global_position + Vector2(0, -30)) if is_instance_valid(p) else global_position
		var b: Vector2 = boss.call("_mouth") if is_instance_valid(boss) else a
		return [a, b]

	func _process(delta: float) -> void:
		t += delta
		global_position = Vector2.ZERO
		var e := ends()
		_seg.a = e[0]
		_seg.b = e[1]
		queue_redraw()

	func take_hit(_amount: int, from: Vector2) -> void:
		if not is_instance_valid(p) or not is_instance_valid(boss):
			return
		if from.distance_to(p.global_position) < 6.0:
			return
		boss.call("cut_hook", p)

	func _draw() -> void:
		var e := ends()
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		# hilo tenso que vibra, con un nudo brillante
		var pts := PackedVector2Array()
		var n := 12
		for i in n + 1:
			var u := float(i) / n
			var q := a.lerp(b, u)
			q += (b - a).orthogonal().normalized() * sin(u * PI) * sin(t * 30.0) * 2.0
			pts.append(q)
		draw_polyline(pts, Color(0.05, 0.05, 0.1, 0.9), 4.0)
		draw_polyline(pts, Color(0.85, 0.95, 1.0, 0.95), 2.0)
		draw_circle(a, 4.0, Color(LURE, 0.9))
		draw_arc(a + Vector2(0, 6), 6.0, 0.0, PI, 8, Color(0.75, 0.8, 0.9), 2.0)


# ====================================================================================
# PECERAS (contramecánica, como los extintores del leak): golpéala cargada -> peces de luz
# ====================================================================================

class Aquarium extends Node2D:
	const RELOAD := 12.0
	const W := 120.0             ## ancho en pantalla (aquarium_on: 122x98)
	var boss: Node2D
	var charge := 1.0
	var t := 0.0
	var _hit_flash := 0.0

	func _ready() -> void:
		z_index = 1
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# caja de golpe en la capa 2 (los golpes del jugador llaman a take_hit, como al jefe)
		var hurt := Area2D.new()
		hurt.name = "Hurtbox"
		hurt.collision_layer = 2
		hurt.collision_mask = 0
		hurt.monitoring = false
		var hs := CollisionShape2D.new()
		var hr := RectangleShape2D.new()
		hr.size = Vector2(W, 96)
		hs.shape = hr
		hs.position = Vector2(0, -48)
		hurt.add_child(hs)
		add_child(hurt)
		GameFeel.add_shadow(self, Vector2(0, -1), Vector2(W * 0.5, 8))
		var wall := StaticBody2D.new()
		wall.collision_layer = 1
		wall.collision_mask = 0
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(W - 10.0, 18)
		cs.shape = sh
		cs.position = Vector2(0, -8)
		wall.add_child(cs)
		add_child(wall)

	func ready_now() -> bool:
		return charge >= 1.0

	func take_hit(_amount: int, _from: Vector2) -> void:
		_hit_flash = 1.0
		if not ready_now() or not is_instance_valid(boss) or not boss.has_method("light_up"):
			return
		charge = 0.0
		var sw := FishSwarm.new()
		get_parent().add_child(sw)
		sw.global_position = global_position + Vector2(0, -60)
		GameFeel.dust(get_parent(), global_position, 6, Vector2.ZERO, 5.0, Vector2(40, 6))
		boss.call("light_up", 4.0)

	func _process(delta: float) -> void:
		t += delta
		charge = minf(1.0, charge + delta / RELOAD)
		_hit_flash = maxf(0.0, _hit_flash - delta * 4.0)
		queue_redraw()

	func _draw() -> void:
		var ok := ready_now()
		var tex := Spr.tex("boss_phishing_aquarium_on" if ok else "boss_phishing_aquarium_off")
		if tex:
			var k := W / tex.get_width()
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
			draw_texture(tex, Vector2(-tex.get_width() * 0.5, -tex.get_height()))
			draw_set_transform(Vector2.ZERO)
		else:
			draw_rect(Rect2(-W * 0.5, -96, W, 96), Color(0.2, 0.6, 0.8) if ok else Color(0.15, 0.25, 0.35))
		if ok:
			# brillo de los peces de luz
			draw_rect(Rect2(-W * 0.5 + 8, -86, W - 16, 44), Color(LURE, 0.12 + 0.08 * sin(t * 4.0)))
		if _hit_flash > 0.0:
			draw_rect(Rect2(-W * 0.5, -98, W, 98), Color(1, 1, 1, 0.5 * _hit_flash))
		# indicador de carga
		draw_rect(Rect2(-36, 6, 72, 6), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(-35, 7, 70 * charge, 4), LURE if ok else Color(0.3, 0.55, 0.65))
		if ok:
			var f := ThemeDB.fallback_font
			var y := -112.0 + sin(t * 5.0) * 3.0
			var col := Color(LURE, 0.6 + 0.4 * sin(t * 6.0))
			draw_string_outline(f, Vector2(-60, y), "¡GOLPÉAME!", HORIZONTAL_ALIGNMENT_CENTER, 120, 11, 4, Color(0, 0, 0, 0.85))
			draw_string(f, Vector2(-60, y), "¡GOLPÉAME!", HORIZONTAL_ALIGNMENT_CENTER, 120, 11, col)


## Cardumen de peces de luz que sale de la pecera y se reparte por la sala.
class FishSwarm extends Node2D:
	var t := 0.0
	var life := 2.2
	var _fish: Array = []        ## [pos, vel, rot, size]

	func _ready() -> void:
		z_index = 9
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for i in 12:
			var a := randf() * TAU
			var v := Vector2.from_angle(a) * randf_range(160.0, 420.0) * Vector2(1.0, 0.6)
			_fish.append([Vector2.ZERO, v, randf_range(-0.4, 0.4), randf_range(48.0, 80.0)])

	func _process(delta: float) -> void:
		t += delta
		for f in _fish:
			f[0] += f[1] * delta
			f[1] *= 1.0 - delta * 0.9
			f[0].y += sin(t * 4.0 + f[3]) * 0.6
		if t > life:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var tex := Spr.tex("boss_phishing_fishswarm")
		var a := clampf(1.0 - (t - life * 0.6) / (life * 0.4), 0.0, 1.0)
		for f in _fish:
			var p: Vector2 = f[0]
			draw_circle(p, f[3] * 0.45, Color(LURE, 0.14 * a))
			if tex:
				var k: float = f[3] / tex.get_width()
				draw_set_transform(p, f[2], Vector2(k * (-1.0 if f[1].x < 0.0 else 1.0), k))
				draw_texture(tex, -tex.get_size() * 0.5, Color(0.8, 1.0, 1.0, a))
				draw_set_transform(Vector2.ZERO)


## Luz de las peceras: la sala se aclara (suma de cian) mientras dura.
class RoomLight extends Node2D:
	var arena: Rect2
	var level := 0.0             ## 0..1

	func _ready() -> void:
		z_index = 40
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if level <= 0.01:
			return
		draw_rect(arena.grow(200.0), Color(0.06, 0.16, 0.18, 0.8 * level))


# ====================================================================================
# FASE 3: OSCURIDAD, OLA y SUCCIÓN
# ====================================================================================

## Sala a oscuras. Va en el mundo con z_index absoluto Z (25): por encima del escenario y los personajes,
## pero por debajo de los textos flotantes (nombre del ataque z 30+, números de daño z 30, palabras z 60)
## y de todas las capas del HUD (jugador, jefe, QTE, Sudo), que son CanvasLayer.
## Siempre se ve: un círculo de 90 px alrededor de cada jugador, 60 px en cada señuelo (y en la luz
## del pez), los peligros activos y los avisos (grupo "phishing_warn" con reveal_points()).
## reveal(pos, r, t) agrega un círculo durante t s. Con la sala iluminada (pecera) se despeja.
class Darkness extends Node2D:
	const Z := 25
	const MAX_HOLES := 48
	const MAX_ALPHA := 0.9
	var boss: Node2D
	var alpha := 0.0
	var last_reveal_ms := -1
	var _extra: Array = []       ## [pos global, r, t restante]
	var _rect: ColorRect
	var _mat: ShaderMaterial

	func _ready() -> void:
		z_index = Z
		z_as_relative = false
		_rect = ColorRect.new()
		_rect.size = Vector2(1280, 720)
		_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh := Shader.new()
		sh.code = """
shader_type canvas_item;
uniform vec4 holes[48];
uniform int count = 0;
uniform float alpha = 0.0;
uniform vec2 size = vec2(1280.0, 720.0);  // tamaño del rectángulo (px del mundo)
void fragment() {
	vec2 p = UV * size;
	float a = alpha;
	for (int i = 0; i < 48; i++) {
		if (i >= count) { break; }
		float d = distance(p, holes[i].xy);
		a *= smoothstep(holes[i].z - holes[i].w, holes[i].z, d);
	}
	COLOR = vec4(0.01, 0.02, 0.05, a);
}
"""
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_rect.material = _mat
		add_child(_rect)

	func reveal(pos: Vector2, r: float, t: float) -> void:
		_extra.append([pos, r, t])
		last_reveal_ms = Time.get_ticks_msec()

	func _process(delta: float) -> void:
		var want := 0.0
		if is_instance_valid(boss) and bool(boss.get("dark")) and not bool(boss.get("lit")):
			want = MAX_ALPHA
		alpha = move_toward(alpha, want, delta * (3.0 if want < alpha else 1.2))
		for e in _extra:
			e[2] -= delta
		_extra = _extra.filter(func(e: Array) -> bool: return e[2] > 0.0)
		visible = alpha > 0.005
		if not visible:
			return
		var holes: Array = []
		var tree := get_tree()
		for p in tree.get_nodes_in_group("player"):
			if is_instance_valid(p):
				holes.append([(p as Node2D).global_position + Vector2(0, -30), 90.0])
		if is_instance_valid(boss):
			var b: Node = boss.get("body")
			if b and float(b.get("scale_mult")) > 0.0:
				holes.append([boss.call("lure_point"), 60.0])
		for l in tree.get_nodes_in_group("phishing_lure"):
			holes.append([(l as Node2D).global_position + Vector2(0, -16), 60.0])
		for w in tree.get_nodes_in_group("phishing_warn"):
			if w.has_method("reveal_points"):
				holes.append_array(w.call("reveal_points"))
		for e in _extra:
			holes.append([e[0], e[1]])
		for h in tree.get_nodes_in_group("boss_hazard"):
			if h is Node2D:
				var rx: Variant = h.get("rx")
				holes.append([(h as Node2D).global_position, maxf(50.0, float(rx) * 1.1) if rx != null else 50.0])
		# el rectángulo cubre lo que ve la cámara (en coordenadas del mundo)
		var inv := get_viewport().get_canvas_transform().affine_inverse()
		var vs := get_viewport().get_visible_rect().size
		var r0: Vector2 = inv * Vector2.ZERO
		var r1: Vector2 = inv * vs
		global_position = Vector2.ZERO
		_rect.position = r0 - Vector2(4, 4)
		_rect.size = (r1 - r0) + Vector2(8, 8)
		_mat.set_shader_parameter("size", _rect.size)
		var arr := PackedVector4Array()
		for i in mini(holes.size(), MAX_HOLES):
			var sp: Vector2 = (holes[i][0] as Vector2) - _rect.position
			var r: float = holes[i][1]
			arr.append(Vector4(sp.x, sp.y, r, r * 0.35))
		while arr.size() < MAX_HOLES:
			arr.append(Vector4(-9999, -9999, 0, 0))
		_mat.set_shader_parameter("holes", arr)
		_mat.set_shader_parameter("count", mini(holes.size(), MAX_HOLES))
		_mat.set_shader_parameter("alpha", alpha)


## OLA: barre una mitad de la sala (aviso rojo, luego la ola de p_wave de lado a lado). No se bloquea: rodar.
class Wave extends PHazard:
	var rect: Rect2               ## mitad de la sala
	var from_left := true
	var warn := 0.9
	var sweep := 0.8
	var dmg := 2
	var t := 0.0

	func _ready() -> void:
		z_index = 5
		add_to_group("phishing_warn")
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _front() -> float:
		var k := clampf((t - warn) / sweep, 0.0, 1.0)
		return lerpf(rect.position.x, rect.end.x, k) if from_left else lerpf(rect.end.x, rect.position.x, k)

	func reveal_points() -> Array:
		var out: Array = []
		for ix in 3:
			for iy in 3:
				out.append([rect.position + Vector2(rect.size.x * (ix + 0.5) / 3.0, rect.size.y * (iy + 0.5) / 3.0), 150.0])
		return out

	func _process(delta: float) -> void:
		t += delta
		global_position = Vector2.ZERO
		if t >= warn and t <= warn + sweep:
			var fx := _front()
			for v in victims():
				_victim = v
				var f := player_feet()
				if rect.has_point(f) and absf(f.x - fx) < 46.0 and first_hit():
					hurt(dmg, true)
			_victim = null
		if t > warn + sweep + 0.3:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		if t < warn:
			var k := t / warn
			draw_rect(rect, Color(DANGER, 0.1 + 0.14 * k))
			draw_rect(rect, Color(DANGER, 0.85), false, 3.0)
			var f := ThemeDB.fallback_font
			draw_string_outline(f, rect.get_center() + Vector2(-80, 0), "¡OLA!", HORIZONTAL_ALIGNMENT_CENTER, 160, 28, 6, Color(0, 0, 0, 0.8))
			draw_string(f, rect.get_center() + Vector2(-80, 0), "¡OLA!", HORIZONTAL_ALIGNMENT_CENTER, 160, 28, Color(1, 0.5, 0.4, 0.6 + 0.4 * k))
			return
		var fx := _front()
		var a := clampf(1.0 - (t - warn - sweep) / 0.3, 0.0, 1.0)
		var tex := Spr.tex("boss_phishing_p_wave")
		var flip := not from_left
		draw_rect(Rect2(minf(fx, rect.position.x if from_left else fx), rect.position.y, absf(fx - (rect.position.x if from_left else rect.end.x)), rect.size.y), Color(0.15, 0.45, 0.7, 0.25 * a))
		if tex:
			var hgt := 110.0
			var k2 := hgt / tex.get_height()
			var y := rect.position.y
			while y < rect.end.y:
				draw_set_transform(Vector2(fx, y + hgt), 0.0, Vector2(k2 * (-1.0 if flip else 1.0), k2))
				draw_texture(tex, Vector2(-tex.get_width(), -tex.get_height()), Color(1, 1, 1, a))
				draw_set_transform(Vector2.ZERO)
				y += hgt * 0.8


## SUCCIÓN (whale_inhale): rayas que van hacia la boca.
class Suction extends Node2D:
	var mouth := Vector2.ZERO
	var life := 1.5
	var radius := 360.0
	var t := 0.0

	func _ready() -> void:
		z_index = 6
		add_to_group("phishing_warn")

	func reveal_points() -> Array:
		return [[mouth, 170.0]]

	func _process(delta: float) -> void:
		t += delta
		if t > life:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		for i in 18:
			var a := i * TAU / 18.0 + t * 0.6
			var k := fposmod(t * 1.6 + i * 0.37, 1.0)
			var p0 := mouth + Vector2.from_angle(a) * radius * (1.0 - k)
			var p1 := mouth + Vector2.from_angle(a) * radius * maxf(0.0, 1.0 - k - 0.12)
			draw_line(p0, p1, Color(0.75, 0.95, 1.0, 0.65 * k), 3.0)


# ====================================================================================
# FINAL: DENTRO DE LA BALLENA
# ====================================================================================

## Mini-arena dentro del pez (en el mundo, lejos de la sala: el tragado se mueve aquí y juega normal).
## Las paredes del estómago se cierran en 40 s (squeeze 0 -> 1); los jugos del borde queman 1 (nunca
## bajan de 1 PV). En el centro, el órgano de luz. outside_light(): el compañero de afuera golpea una pecera.
class WhaleInterior extends Node2D:
	const CLOSE_TIME := 40.0
	const VIEW := Vector2(1440, 820)
	var boss: Node2D
	var rect: Rect2                ## piso jugable (global)
	var squeeze := 0.0
	var done := false
	var organ: Organ
	var t := 0.0
	var _beam := 0.0
	var _acid_cd := {}
	var _data: Array = []          ## datos robados flotando: [pos, vel, tipo]
	var _bg: Texture2D

	func _ready() -> void:
		z_index = -9
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_bg = load("res://assets/sprites/arenas/arena_phishing_whale.png")
		rect = Rect2(global_position - Vector2(420, 220), Vector2(840, 440))
		# paredes de afuera (el tragado no sale del estómago)
		var walls := StaticBody2D.new()
		walls.collision_layer = 1
		walls.collision_mask = 0
		for r in [Rect2(rect.position.x - 40, rect.position.y - 40, rect.size.x + 80, 40), Rect2(rect.position.x - 40, rect.end.y, rect.size.x + 80, 40),
				Rect2(rect.position.x - 40, rect.position.y, 40, rect.size.y), Rect2(rect.end.x, rect.position.y, 40, rect.size.y)]:
			var cs := CollisionShape2D.new()
			var sh := RectangleShape2D.new()
			sh.size = r.size
			cs.shape = sh
			cs.position = r.get_center() - global_position
			walls.add_child(cs)
		add_child(walls)
		organ = Organ.new()
		organ.boss = boss
		add_child(organ)
		organ.position = Vector2(0, -10)
		for i in 9:
			_data.append([Vector2(randf_range(-560, 560), randf_range(-300, 300)), Vector2(randf_range(-14, 14), randf_range(-8, 8)), i % 3])

	## Lo que queda libre de jugos (se achica al cerrarse las paredes).
	func inner() -> Rect2:
		var sx := squeeze * rect.size.x * 0.33
		var sy := squeeze * rect.size.y * 0.3
		return rect.grow_individual(-sx, -sy, -sx, -sy)

	func outside_light() -> void:
		squeeze = maxf(0.0, squeeze - 0.15)
		_beam = 1.0

	func _process(delta: float) -> void:
		t += delta
		_beam = maxf(0.0, _beam - delta * 0.9)
		if not done:
			squeeze = minf(1.0, squeeze + delta / CLOSE_TIME)
			var safe := inner()
			for p in get_tree().get_nodes_in_group("player"):
				if not is_instance_valid(p):
					continue
				var pos := (p as Node2D).global_position
				if not rect.grow(40.0).has_point(pos) or safe.has_point(pos):
					continue
				# en los jugos: quema 1 cada 0.8 s (nunca baja de 1) y empuja hacia adentro
				var id := p.get_instance_id()
				_acid_cd[id] = float(_acid_cd.get(id, 0.0)) - delta
				if float(_acid_cd[id]) <= 0.0:
					_acid_cd[id] = 0.8
					if int(p.get("hp")) > 1:
						p.call("take_hit", 1, pos + Vector2(0, 10), true)
				(p as Node2D).global_position += (safe.get_center() - pos).normalized() * 60.0 * delta
		for d in _data:
			d[0] += d[1] * delta
		queue_redraw()

	func _draw() -> void:
		var tex: Texture2D = _bg
		var view := Rect2(-VIEW * 0.5, VIEW)
		if tex:
			draw_texture_rect(tex, view, false)
		else:
			draw_rect(view, Color(0.25, 0.05, 0.12))
		# datos robados flotando (contraseñas y tarjetas genéricas, sin marcas)
		var f := ThemeDB.fallback_font
		for d in _data:
			var p: Vector2 = d[0]
			var a := 0.35 + 0.2 * sin(t * 2.0 + p.x)
			if int(d[2]) == 0:
				draw_rect(Rect2(p, Vector2(70, 22)), Color(0.1, 0.15, 0.2, a))
				draw_string(f, p + Vector2(6, 16), "******", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.95, 1.0, a + 0.2))
			elif int(d[2]) == 1:
				draw_rect(Rect2(p, Vector2(56, 36)), Color(0.85, 0.8, 0.55, a))
				draw_rect(Rect2(p + Vector2(0, 8), Vector2(56, 7)), Color(0.15, 0.15, 0.15, a))
			else:
				draw_string(f, p, "user@...", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.8, 1.0, 0.9, a + 0.15))
		# paredes que se cierran y jugos en el borde
		var lr := rect.position - global_position
		var r := Rect2(lr, rect.size)
		var ins := Rect2(inner().position - global_position, inner().size)
		var flesh := Color(0.42, 0.08, 0.22, 0.62)
		draw_rect(Rect2(r.position.x, r.position.y, ins.position.x - r.position.x, r.size.y), flesh)
		draw_rect(Rect2(ins.end.x, r.position.y, r.end.x - ins.end.x, r.size.y), flesh)
		draw_rect(Rect2(ins.position.x, r.position.y, ins.size.x, ins.position.y - r.position.y), flesh)
		draw_rect(Rect2(ins.position.x, ins.end.y, ins.size.x, r.end.y - ins.end.y), flesh)
		var acid := Spr.tex("boss_phishing_acid")
		if acid:
			var k := 0.9
			var step := 64.0
			var x := ins.position.x
			while x <= ins.end.x:
				for y in [ins.position.y, ins.end.y]:
					draw_set_transform(Vector2(x, y + sin(t * 3.0 + x) * 2.0), 0.0, Vector2(k, k))
					draw_texture(acid, -acid.get_size() * 0.5, Color(1, 1, 1, 0.9))
				x += step
			var y2 := ins.position.y
			while y2 <= ins.end.y:
				for x2 in [ins.position.x, ins.end.x]:
					draw_set_transform(Vector2(x2 + sin(t * 3.0 + y2) * 2.0, y2), PI * 0.5, Vector2(k, k))
					draw_texture(acid, -acid.get_size() * 0.5, Color(1, 1, 1, 0.9))
				y2 += step
			draw_set_transform(Vector2.ZERO)
		draw_rect(ins.grow(6.0), Color(0.25, 0.02, 0.1, 0.7), false, 6.0)
		draw_rect(ins, Color(0.6, 1.0, 0.4, 0.5), false, 2.0)
		# luz que entra desde afuera (pecera del compañero)
		if _beam > 0.0:
			var top := Vector2(0, -VIEW.y * 0.5)
			draw_colored_polygon(PackedVector2Array([top + Vector2(-60, 0), top + Vector2(60, 0), Vector2(160, 160), Vector2(-160, 160)]), Color(0.7, 1.0, 1.0, 0.35 * _beam))
			draw_string_outline(f, Vector2(-120, -120), "¡ENTRA LUZ!", HORIZONTAL_ALIGNMENT_CENTER, 240, 22, 5, Color(0, 0, 0, 0.8 * _beam))
			draw_string(f, Vector2(-120, -120), "¡ENTRA LUZ!", HORIZONTAL_ALIGNMENT_CENTER, 240, 22, Color(0.8, 1.0, 1.0, _beam))


## Órgano de luz (el corazón del señuelo): 30 PV, se agrieta bajo el 50 %; al romperse el jefe escupe al jugador.
class Organ extends Node2D:
	const MAX_HP := 30
	var boss: Node2D
	var hp := MAX_HP
	var cracked := false
	var broken := false
	var t := 0.0
	var _flash := 0.0

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var hurt := Area2D.new()
		hurt.name = "Hurtbox"
		hurt.collision_layer = 2
		hurt.collision_mask = 0
		hurt.monitoring = false
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(110, 120)
		cs.shape = sh
		cs.position = Vector2(0, -60)
		hurt.add_child(cs)
		add_child(hurt)
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var bs := CollisionShape2D.new()
		var br := RectangleShape2D.new()
		br.size = Vector2(70, 20)
		bs.shape = br
		bs.position = Vector2(0, -10)
		body.add_child(bs)
		add_child(body)

	func take_hit(amount: int, _from: Vector2) -> void:
		if broken:
			return
		hp = maxi(0, hp - amount)
		_flash = 1.0
		cracked = hp <= MAX_HP / 2
		GameFeel.hit_stop(get_tree(), 0.04)
		if hp <= 0:
			broken = true
			if is_instance_valid(boss) and boss.has_method("_organ_broken"):
				boss.call("_organ_broken")

	func _process(delta: float) -> void:
		t += delta
		_flash = maxf(0.0, _flash - delta * 4.0)
		queue_redraw()

	func _draw() -> void:
		if broken:
			return
		var pulse := 1.0 + 0.05 * sin(t * (6.0 if cracked else 3.0))
		draw_circle(Vector2(0, -70), 80.0 * pulse, Color(LURE, 0.18))
		var tex := Spr.tex("boss_phishing_organ_cracked" if cracked else "boss_phishing_organ")
		if tex:
			var k := 1.8 * pulse
			draw_set_transform(Vector2(sin(t * 50.0) * 3.0 * _flash, 0), 0.0, Vector2(k, k))
			draw_texture(tex, Vector2(-tex.get_width() * 0.5, -tex.get_height()), Color(1, 1, 1).lerp(Color(2, 2, 2), _flash))
			draw_set_transform(Vector2.ZERO)
		# vida del órgano
		draw_rect(Rect2(-50, -160, 100, 8), Color(0, 0, 0, 0.75))
		draw_rect(Rect2(-49, -159, 98.0 * hp / MAX_HP, 6), LURE)
		var f := ThemeDB.fallback_font
		draw_string_outline(f, Vector2(-80, -168), "ÓRGANO DE LUZ", HORIZONTAL_ALIGNMENT_CENTER, 160, 12, 4, Color(0, 0, 0, 0.85))
		draw_string(f, Vector2(-80, -168), "ÓRGANO DE LUZ", HORIZONTAL_ALIGNMENT_CENTER, 160, 12, Color(0.85, 1.0, 1.0))
