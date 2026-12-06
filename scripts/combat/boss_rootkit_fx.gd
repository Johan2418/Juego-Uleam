extends RefCounted
## Efectos y cuerpo del boss de la Historia nº 3: ROOTKIT (planta del invernadero con el núcleo bajo tierra).
## Sprites recortados con tools/slice_rootkit_sheets.py: assets/sprites/bosses/rootkit/boss_rootkit_<pose>.png
## (pies = la línea del suelo, abajo al centro; dibujados mirando a la IZQUIERDA).
## Sin class_name: cargar con preload("res://scripts/combat/boss_rootkit_fx.gd").

const Spr := preload("res://scripts/combat/boss_sprites.gd")
const CoopBoss := preload("res://scripts/combat/coop_boss.gd")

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
	var bloom := false       ## fase 2: florecido (idle con bloom_big_0)
	var shield := false      ## fase 3: 3+ canteros infectados (anillo de raíces alrededor)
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
			# la forma ROOT nunca muestra poses del brote (respaldo por si alguna se cuela)
			if root_form and pose.begins_with("sprout_"):
				return "root_idle_0"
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
		if bloom:
			return "bloom_big_0"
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
		if n.begins_with("root_"):
			_draw_root_aura(k)
		_tex_feet(tex, off, Vector2(sx, sy * squeeze) * k, sway, Color.WHITE)
		if shield and visible:
			_draw_shield_ring(tex.get_height() * k)
		if _old_tex and _blend < 1.0:
			_tex_feet(_old_tex, off, Vector2(sx, sy * squeeze) * _old_scale, sway, Color(1, 1, 1, 1.0 - _blend))

	## Escudo de los canteros (3+ infectados): anillo cian con raíces que lo cruzan.
	func _draw_shield_ring(h: float) -> void:
		var c := Vector2(0, -h * 0.5)
		var r := Vector2(h * 0.42, h * 0.52)
		var pulse := 0.5 + 0.5 * sin(t * 4.0)
		draw_set_transform(c, 0.0, Vector2(1.0, r.y / r.x))
		draw_circle(Vector2.ZERO, r.x, Color(0.45, 0.25, 0.7, 0.08 + 0.05 * pulse))
		draw_arc(Vector2.ZERO, r.x, 0.0, TAU, 48, Color(0.5, 1.0, 1.0, 0.45 + 0.35 * pulse), 3.0)
		for i in 6:
			var a := i * TAU / 6.0 + t * 0.4
			draw_arc(Vector2.ZERO, r.x * 1.04, a, a + 0.5, 8, Color(0.55, 0.3, 0.8, 0.9), 6.0)
		draw_set_transform(Vector2.ZERO)

	## Forma ROOT: sombra grande, raíces que se agarran al piso y un brillo rojo que late.
	func _draw_root_aura(k: float) -> void:
		var pulse := 0.5 + 0.5 * sin(t * 3.2)
		draw_set_transform(Vector2(0, 4), 0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, 150.0 * k, Color(0.9, 0.15, 0.2, 0.08 + 0.08 * pulse))
		draw_circle(Vector2.ZERO, 110.0 * k, Color(0.03, 0.02, 0.05, 0.55))
		draw_set_transform(Vector2.ZERO)
		for i in 8:
			var a := (float(i) / 8.0) * TAU + 0.2
			var d := Vector2(cos(a) * 150.0, sin(a) * 42.0) * k
			var mid := d * 0.55 + Vector2(sin(t * 1.5 + i) * 6.0, -6.0)
			draw_polyline(PackedVector2Array([Vector2(0, -4), mid, d]), Color(0.1, 0.04, 0.14), 9.0)
			draw_polyline(PackedVector2Array([Vector2(0, -4), mid, d]), Color(0.42, 0.22, 0.6), 5.0)
			draw_circle(d, 3.0, Color(0.5, 1.0, 1.0, 0.5 + 0.5 * pulse))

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
## Fase 3: el invernadero destrozado (mismo encuadre; los recortes usan los mismos rectángulos).
const ARENA_CAOS_PNG := "res://assets/sprites/arenas/arena_rootkit_caos.png"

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
	const HP := 6
	## Torreta: cada SHOT_EVERY s apunta AIM_TIME s (línea de aviso) y dispara un tomate.
	const SHOT_EVERY := 2.2
	const AIM_TIME := 0.6
	const SPREAD_TIME := 1.0
	const SPORE_EVERY := 2.6
	const SPORE_MULT := 0.8
	var index := 0
	var kind := "lettuce"        ## lettuce | tomato
	var infected := false
	var hp := HP
	var boss: Node2D
	var aim := 0.0               ## >0 mientras la torreta apunta (s que faltan para el disparo)
	var aim_at := Vector2.ZERO
	var face := -1.0             ## torreta: -1 apunta a la izquierda (como está dibujada)
	var reveal := 0.0            ## 0..1 avance de la infección (se extiende desde el lado del núcleo)
	var from_left := true
	var clean_t := 0.0           ## >0: brillo de cantero recién limpiado
	var fire_t := 0.0
	var hit_t := 0.0
	var _shot_t := 0.0
	var _spore_t := 0.0
	var _hurt: Area2D
	var _hurt_shape: CollisionShape2D
	var caos := false

	## Textura del fondo según la fase (normal o caos). (Estática aquí: las clases internas no ven
	## las funciones estáticas del script.)
	static func arena_tex(on: bool) -> Texture2D:
		var path := ARENA_CAOS_PNG if on else ARENA_PNG
		return load(path) if ResourceLoader.exists(path) else null

	## Fase 3: los recortes del cantero salen del fondo destrozado.
	func set_caos(on: bool) -> void:
		caos = on
		_tex = Bed.arena_tex(on)
		queue_redraw()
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
		var mask := BedMask.new()
		mask.bed = self
		add_child(mask)
		var art := BedArt.new()
		art.bed = self
		mask.add_child(art)
		var over := BedOver.new()
		over.bed = self
		add_child(over)
		var zone := SporeZone.new()
		zone.bed = self
		add_child(zone)
		var glow := BedGlow.new()
		glow.bed = self
		add_child(glow)
		# caja de golpe (capa 2) solo mientras está infectado: los golpes del jugador llaman a take_hit
		_hurt = Area2D.new()
		_hurt.collision_layer = 0
		_hurt.collision_mask = 0
		_hurt.monitoring = false
		_hurt_shape = CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = rect.size
		_hurt_shape.shape = rs
		_hurt_shape.position = rect.get_center()
		_hurt.add_child(_hurt_shape)
		add_child(_hurt)

	## Lo infecta la red del núcleo: las raíces moradas entran desde el lado de `from_x` en SPREAD_TIME s.
	func infect(from_x: float) -> void:
		if infected:
			return
		infected = true
		hp = HP
		reveal = 0.0
		from_left = from_x < rect.get_center().x
		_shot_t = SHOT_EVERY * 0.6
		_spore_t = 0.6
		aim = 0.0
		_hurt.collision_layer = 2

	## Centro de la zona de esporas (en el piso, delante del cantero).
	func spore_center() -> Vector2:
		return Vector2(rect.get_center().x, rect.end.y + 22.0)

	func spore_radius() -> Vector2:
		return Vector2(rect.size.x * 0.55, 40.0)

	## ¿Los pies `p` están dentro de la zona de esporas? (solo lechuga infectada)
	func in_spores(p: Vector2) -> bool:
		if not infected or kind != "lettuce" or reveal < 0.5:
			return false
		var d := p - spore_center()
		var r := spore_radius()
		return (d.x * d.x) / (r.x * r.x) + (d.y * d.y) / (r.y * r.y) <= 1.0

	func take_hit(_amount: int, _from: Vector2) -> void:
		if not infected:
			return
		hp -= 1
		hit_t = 1.0
		if hp <= 0:
			clean()

	func _muzzle() -> Vector2:
		return Vector2(rect.get_center().x + face * rect.size.y * 0.55, rect.position.y - rect.size.y * 0.05)

	func _target() -> Node2D:
		if not is_instance_valid(boss):
			return null
		var best: Node2D = null
		var bd := INF
		for v in CoopBoss.targets(get_tree()):
			var d: float = (v as Node2D).global_position.distance_to(rect.get_center())
			if d < bd:
				bd = d
				best = v
		return best

	func _infected_tick(delta: float) -> void:
		reveal = minf(1.0, reveal + delta / SPREAD_TIME)
		fire_t = maxf(0.0, fire_t - delta)
		if reveal < 1.0 or not is_instance_valid(boss) or str(boss.get("state")) in ["dead", "paused", "intro", "final"]:
			return
		if kind == "tomato":
			_shot_t -= delta
			if aim <= 0.0 and _shot_t <= AIM_TIME:
				var tg := _target()
				if tg:
					aim = AIM_TIME
					aim_at = CoopBoss.body(tg)
					face = signf(aim_at.x - rect.get_center().x) if absf(aim_at.x - rect.get_center().x) > 4.0 else face
			elif aim > 0.0:
				aim -= delta
				var tg := _target()
				if tg and aim > AIM_TIME * 0.35:
					aim_at = CoopBoss.body(tg)  # sigue al jugador hasta poco antes del disparo
				if aim <= 0.0:
					_fire()
		else:
			_spore_t -= delta
			if _spore_t <= 0.0:
				_spore_t = SPORE_EVERY
				var puff := SporePuff.new()
				get_parent().add_child(puff)
				puff.global_position = Vector2(rect.get_center().x + randf_range(-0.3, 0.3) * rect.size.x, rect.position.y + rect.size.y * 0.3)

	func _fire() -> void:
		aim = 0.0
		_shot_t = SHOT_EVERY
		fire_t = 0.3
		var m := _muzzle()
		var pr := Proj.new()
		pr.boss = boss
		pr.player = boss.get("player")
		pr.tex_name = "p_tomato"
		pr.size = 30.0
		pr.r = 13.0
		pr.dmg = 1
		pr.life = 3.0
		pr.rotate = false
		pr.vel = (aim_at - m).normalized() * 320.0
		get_parent().add_child(pr)
		pr.global_position = m

	## Punto donde sale el brote (sobre la tierra, a lo largo del cantero).
	func spot(u: float = 0.5) -> Vector2:
		return Vector2(rect.position.x + rect.size.x * lerpf(0.2, 0.8, u), rect.position.y + rect.size.y * 0.62)

	## Vuelve a ser del jugador: brilla un momento (bed_clean_fx) y se ve otra vez el pintado sano.
	func clean() -> void:
		if infected:
			clean_t = 0.8
		infected = false
		hp = HP
		aim = 0.0
		reveal = 0.0
		if _hurt:
			_hurt.collision_layer = 0

	func _process(delta: float) -> void:
		t += delta
		breath = move_toward(breath, 1.0 if breathing else 0.0, delta * 2.5)
		clean_t = maxf(0.0, clean_t - delta)
		hit_t = move_toward(hit_t, 0.0, delta * 4.0)
		if infected:
			_infected_tick(delta)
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


## Máscara del avance de la infección: solo deja ver la parte ya alcanzada por las raíces.
class BedMask extends Node2D:
	var bed: Bed

	func _ready() -> void:
		clip_children = CanvasItem.CLIP_CHILDREN_ONLY

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if bed == null or not bed.infected:
			return
		var d := bed._dst
		var w := d.size.x * bed.reveal
		var r := Rect2(d.position.x if bed.from_left else d.end.x - w, d.position.y - 40.0, w, d.size.y + 44.0)
		draw_rect(r, Color.WHITE)


## Cantero infectado: el sprite de 4 plantas repetido a lo largo del cantero pintado (puntas + medio
## repetido), y en el centro la torreta (tomate) o la lechuga de esporas.
class BedArt extends Node2D:
	const CAP := 0.2
	var bed: Bed

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if bed == null or not bed.infected:
			return
		var flash := Color(1, 0.75, 0.75) if bed.hit_t > 0.0 and fmod(bed.t, 0.12) < 0.06 else Color.WHITE
		var base := Spr.tex("boss_rootkit_bed_%s_inf" % bed.kind)
		if base:
			tiled(self, base, bed._dst, flash)
		var n := ("turret_tomato_fire" if bed.fire_t > 0.0 else "turret_tomato") if bed.kind == "tomato" else "spore_lettuce"
		var cp := Spr.tex("boss_rootkit_" + n)
		if cp:
			var k := bed._dst.size.y / float(cp.get_height()) * 1.08
			var at := Vector2(bed._dst.get_center().x, bed._dst.end.y)
			var fx := -1.0 if (bed.kind == "tomato" and bed.face > 0.0) else 1.0
			draw_set_transform(at, 0.0, Vector2(k * fx, k))
			draw_texture(cp, Vector2(-cp.get_width() * 0.5, -cp.get_height()), flash)
			draw_set_transform(Vector2.ZERO)

	## Dibuja `tex` a lo ancho de `dst`: las puntas (CAP del ancho) enteras y el medio repetido.
	static func tiled(ci: CanvasItem, tex: Texture2D, dst: Rect2, col: Color = Color.WHITE) -> void:
		var tw := float(tex.get_width())
		var th := float(tex.get_height())
		var k := dst.size.y / th
		var cap := tw * CAP
		var mid := tw - cap * 2.0
		var cap_d := cap * k
		ci.draw_texture_rect_region(tex, Rect2(dst.position, Vector2(cap_d, dst.size.y)), Rect2(0, 0, cap, th), col)
		ci.draw_texture_rect_region(tex, Rect2(dst.end.x - cap_d, dst.position.y, cap_d, dst.size.y), Rect2(tw - cap, 0, cap, th), col)
		var fill := dst.size.x - cap_d * 2.0
		var n := maxi(1, int(ceil(fill / (mid * k))))
		var each := fill / n
		for i in n:
			ci.draw_texture_rect_region(tex, Rect2(dst.position.x + cap_d + each * i, dst.position.y, each, dst.size.y), Rect2(cap, 0, mid, th), col)


## Encima del cantero: raíces que avanzan al infectarse, línea de mira de la torreta y brillo al limpiarse.
class BedOver extends Node2D:
	var bed: Bed

	func _ready() -> void:
		z_index = 9
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if bed == null:
			return
		var d := bed._dst
		# frente de la infección: raíces moradas que se arrastran
		if bed.infected and bed.reveal < 1.0:
			var ex := d.position.x + d.size.x * bed.reveal if bed.from_left else d.end.x - d.size.x * bed.reveal
			var dir := 1.0 if bed.from_left else -1.0
			for k in 5:
				var y := d.position.y + d.size.y * (0.3 + 0.13 * k)
				var a := Vector2(ex - dir * 30.0, y)
				var b := Vector2(ex + dir * (8.0 + 10.0 * sin(bed.t * 9.0 + k)), y + sin(bed.t * 7.0 + k * 2.0) * 6.0)
				draw_line(a, b, Color(0.12, 0.04, 0.16), 6.0)
				draw_line(a, b, Color(0.62, 0.32, 0.85), 3.0)
				draw_circle(b, 2.5, Color(0.5, 1.0, 1.0))
		# línea de mira de la torreta (se puede esquivar)
		if bed.infected and bed.kind == "tomato" and bed.aim > 0.0:
			var m := bed._muzzle()
			var k2 := 1.0 - bed.aim / Bed.AIM_TIME
			var to := bed.aim_at
			var col := Color(1.0, 0.3, 0.2, 0.35 + 0.55 * k2)
			var seg := 14.0
			var L := m.distance_to(to)
			var u := (to - m).normalized()
			var dd := 0.0
			while dd < L:
				draw_line(m + u * dd, m + u * minf(dd + seg * 0.6, L), col, 2.0 + 2.0 * k2)
				dd += seg
			draw_arc(to, 10.0 + 8.0 * (1.0 - k2), 0.0, TAU, 16, col, 2.0)


## Zona de esporas en el piso delante de una lechuga infectada (encima de los canteros, debajo
## de los jugadores). El borde se ve marcado: salir de ella devuelve la velocidad.
class SporeZone extends Node2D:
	var bed: Bed

	func _ready() -> void:
		z_as_relative = false
		z_index = -4
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		# zona de esporas en el piso (borde marcado: salir de ella devuelve la velocidad)
		if bed == null or not (bed.infected and bed.kind == "lettuce" and bed.reveal > 0.0):
			return
		var a := clampf(bed.reveal * 2.0 - 1.0, 0.0, 1.0)
		var c := bed.spore_center()
		var r := bed.spore_radius()
		var pts := PackedVector2Array()
		for i in 32:
			var ang := TAU * i / 32.0
			pts.append(c + Vector2(cos(ang) * r.x, sin(ang) * r.y))
		draw_colored_polygon(pts, Color(0.55, 0.3, 0.75, (0.3 + 0.08 * sin(bed.t * 3.0)) * a))
		pts.append(pts[0])
		draw_polyline(pts, Color(0.85, 0.55, 1.0, 0.95 * a), 3.0)
		var dots := Spr.tex("boss_rootkit_p_spore")
		if dots:
			for k in 5:
				var u := fmod(bed.t * 0.15 + k * 0.2, 1.0)
				var at := c + Vector2(cos(k * 1.7 + bed.t * 0.4) * r.x * 0.75, sin(k * 2.3) * r.y * 0.6) + Vector2(0, -u * 12.0)
				draw_set_transform(at, 0.0, Vector2(0.5, 0.5))
				draw_texture(dots, -dots.get_size() * 0.5, Color(1, 1, 1, 0.7 * a * (1.0 - u)))
				draw_set_transform(Vector2.ZERO)


## Recién limpiado: brilla bed_clean_fx sobre el cantero y se apaga (debajo de los jugadores).
class BedGlow extends Node2D:
	var bed: Bed

	func _ready() -> void:
		z_as_relative = false
		z_index = -4
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if bed == null or bed.clean_t <= 0.0:
			return
		var d := bed._dst
		var tex := Spr.tex("boss_rootkit_bed_clean_fx")
		var a2 := clampf(bed.clean_t / 0.8, 0.0, 1.0)
		if tex:
			BedArt.tiled(self, tex, d, Color(1.3, 1.4, 1.3, a2))
		draw_rect(d.grow(4.0 + 10.0 * (1.0 - a2)), Color(0.6, 1.0, 0.6, a2), false, 3.0)


## Bocanada de esporas que sube de una lechuga infectada.
class SporePuff extends Node2D:
	var t := 0.0

	func _ready() -> void:
		add_to_group("rootkit_spore")
		z_index = 6
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(delta: float) -> void:
		t += delta
		position.y -= 18.0 * delta
		if t > 1.4:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var tex := Spr.tex("boss_rootkit_p_spore_cloud")
		var a := clampf(1.0 - t / 1.4, 0.0, 1.0)
		var k := 0.8 + t * 0.5
		if tex:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
			draw_texture(tex, -tex.get_size() * 0.5, Color(1, 1, 1, a * 0.9))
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
	var shield := false          ## fase 3: 3+ canteros infectados -> jaula de raíces, los golpes rebotan
	var bounce_t := 0.0

	## Un golpe rebotó en el escudo (destello y anillo).
	func bounce() -> void:
		bounce_t = 0.4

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
			if shield:
				_draw_shield()

	## Jaula de raíces moradas con un anillo cian: el núcleo está protegido por los canteros.
	func _draw_shield() -> void:
		var c := pos + Vector2(0, -52)
		var r := Vector2(64, 70)
		var pulse := 0.5 + 0.5 * sin(t * 5.0)
		draw_set_transform(c, 0.0, Vector2(1.0, r.y / r.x))
		draw_circle(Vector2.ZERO, r.x, Color(0.45, 0.2, 0.65, 0.16 + 0.06 * pulse))
		draw_arc(Vector2.ZERO, r.x, 0.0, TAU, 40, Color(0.5, 1.0, 1.0, 0.55 + 0.35 * pulse), 3.0)
		draw_set_transform(Vector2.ZERO)
		for k in 7:
			var a0 := -PI + k * PI / 6.0
			var pts := PackedVector2Array()
			for i in 9:
				var u := i / 8.0
				var rr := lerpf(1.15, 0.92, sin(u * PI))
				var p := c + Vector2(cos(a0) * r.x * rr, sin(a0) * r.y * rr) * (1.0 - u) + Vector2(sin(u * 6.0 + k + t * 2.0) * 3.0, 0) \
						+ Vector2(0, r.y * 0.9) * u
				pts.append(p)
			draw_polyline(pts, Color(0.12, 0.04, 0.16), 7.0)
			draw_polyline(pts, Color(0.55, 0.3, 0.8), 4.0)
		if bounce_t > 0.0:
			var k2 := bounce_t / 0.4
			draw_set_transform(c, 0.0, Vector2(1.0, r.y / r.x))
			draw_arc(Vector2.ZERO, r.x * (1.0 + (1.0 - k2) * 0.5), 0.0, TAU, 40, Color(1, 1, 1, k2), 5.0)
			draw_circle(Vector2.ZERO, r.x, Color(0.7, 1.0, 1.0, 0.35 * k2))
			draw_set_transform(Vector2.ZERO)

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

	func set_caos(on: bool) -> void:
		if _glass:
			_glass.set("_tex", Bed.arena_tex(on))
			_glass.queue_redraw()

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

	func set_caos(on: bool) -> void:
		_tex = Bed.arena_tex(on)
		queue_redraw()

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



## BARRIDO DE RAÍCES: carril de aviso a lo ancho y una raíz que lo cruza de golpe (se esquiva rodando).
class RootSweep extends RHazard:
	var y := 0.0
	var x0 := -500.0
	var x1 := 500.0
	var dir := 1.0               ## 1 de izquierda a derecha
	var warn := 0.8
	var travel := 0.45
	var band := 30.0
	var dmg := 2
	var t := 0.0
	var _prev := 0.0

	func _ready() -> void:
		z_index = -2
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_prev = x0 if dir > 0.0 else x1

	func _head() -> float:
		var k := clampf((t - warn) / travel, 0.0, 1.0)
		return lerpf(x0, x1, k) if dir > 0.0 else lerpf(x1, x0, k)

	func _process(delta: float) -> void:
		t += delta
		if t >= warn and t <= warn + travel + 0.05:
			var h := _head()
			var lo := minf(_prev, h) - 20.0
			var hi := maxf(_prev, h) + 20.0
			for v in victims():
				_victim = v
				var f := player_feet() - global_position
				if f.x >= lo and f.x <= hi and absf(f.y - y) < band and first_hit("sweep%d" % v.get_instance_id()):
					hurt(dmg, true)
			_victim = null
			_prev = h
		if t > warn + travel + 0.4:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		if t < warn:
			var k := t / warn
			draw_rect(Rect2(x0, y - band, x1 - x0, band * 2.0), Color(DANGER, 0.12 + 0.18 * k))
			draw_line(Vector2(x0, y - band), Vector2(x1, y - band), Color(DANGER, 0.8), 2.0)
			draw_line(Vector2(x0, y + band), Vector2(x1, y + band), Color(DANGER, 0.8), 2.0)
			var ax := x0 + 30.0 if dir > 0.0 else x1 - 30.0
			for i in 3:
				var bx := ax + dir * (i * 26.0 + fmod(t * 120.0, 26.0))
				draw_colored_polygon(PackedVector2Array([Vector2(bx, y - 10), Vector2(bx + dir * 14.0, y), Vector2(bx, y + 10)]), Color(DANGER, 0.8))
			return
		var h := _head()
		var start := x0 if dir > 0.0 else x1
		var a := clampf(1.0 - (t - warn - travel) / 0.4, 0.0, 1.0)
		var tex := Spr.tex("boss_rootkit_main_root")
		if tex:
			var k := (band * 2.4) / float(tex.get_height())
			var seg := tex.get_width() * k * 0.8
			var x := start
			while (h - x) * dir > 0.0:
				draw_set_transform(Vector2(x + dir * seg * 0.5, y - 4.0), 0.0, Vector2(k * dir, k))
				draw_texture(tex, -tex.get_size() * 0.5, Color(1, 1, 1, a))
				draw_set_transform(Vector2.ZERO)
				x += dir * seg
		else:
			draw_line(Vector2(start, y), Vector2(h, y), Color(0.4, 0.2, 0.5, a), 18.0)



# ====================================================================================
# FASE 3: ROOT toma el invernadero
# ====================================================================================

## LLUVIA DE VIDRIO: la sombra de cada vidrio crece en el piso; cae y se rompe en astillas.
class GlassShard extends RHazard:
	const R := 40.0
	var delay := 0.0
	var warn := 0.95
	var dmg := 1
	var t := 0.0
	var spin := 0.0
	var _landed := false
	var _bits: Array = []        ## [pos, vel, rot, spin]

	func _ready() -> void:
		z_index = 1
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spin = randf_range(-0.6, 0.6)

	func _process(delta: float) -> void:
		t += delta
		var lt := t - delay
		if lt < 0.0:
			return
		if not _landed and lt >= warn:
			_landed = true
			for v in victims():
				_victim = v
				var d := player_feet() - global_position
				if (d.x * d.x) / (R * R) + (d.y * d.y) / (R * R * 0.3) <= 1.0 and first_hit():
					hurt(dmg, true)
			_victim = null
			for i in 6:
				var a := randf_range(PI * 1.05, TAU * 0.97)
				_bits.append([Vector2.ZERO, Vector2.from_angle(a) * randf_range(90.0, 180.0), randf() * TAU, randf_range(-9.0, 9.0)])
			GameFeel.dust(get_parent(), global_position, 4, Vector2.ZERO, 4.0, Vector2(16.0, 5.0))
		if _landed:
			for b in _bits:
				b[1].y += 520.0 * delta
				b[0] += b[1] * delta
				if b[0].y > 6.0:
					b[0].y = 6.0
					b[1] *= 0.3
				b[2] += b[3] * delta
		if lt >= warn + 0.7:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var lt := t - delay
		if lt < 0.0:
			return
		var k := clampf(lt / warn, 0.0, 1.0)
		if not _landed:
			# sombra que crece: dice dónde va a caer
			ellipse(Vector2.ZERO, Vector2(R, R * 0.42) * (0.45 + 0.55 * k), Color(0.0, 0.0, 0.0, 0.4 + 0.35 * k))
			ellipse_line(Vector2.ZERO, Vector2(R, R * 0.42), Color(DANGER, 0.55 + 0.45 * k), 3.0)
			# destello donde va a caer
			var gl := 4.0 + 6.0 * k
			draw_line(Vector2(-gl, 0), Vector2(gl, 0), Color(0.75, 1.0, 0.95, 0.5 + 0.5 * k), 2.0)
			draw_line(Vector2(0, -gl * 0.6), Vector2(0, gl * 0.6), Color(0.75, 1.0, 0.95, 0.5 + 0.5 * k), 2.0)
			var fall := clampf((lt - (warn - 0.45)) / 0.45, 0.0, 1.0)
			if lt >= warn - 0.45:
				var tex := Spr.tex("boss_rootkit_p_glass")
				var y := lerpf(-420.0, -8.0, fall * fall)
				if tex:
					var s := 52.0 / maxf(tex.get_width(), tex.get_height())
					draw_set_transform(Vector2(0, y), spin, Vector2(s, s))
					draw_texture(tex, -tex.get_size() * 0.5)
					draw_set_transform(Vector2.ZERO)
				else:
					draw_colored_polygon(PackedVector2Array([Vector2(-10, y - 20), Vector2(10, y - 14), Vector2(2, y + 12)]), Color(0.7, 1.0, 0.9, 0.8))
			return
		var a := clampf(1.0 - (lt - warn - 0.35) / 0.35, 0.0, 1.0)
		var sm := Spr.tex("boss_rootkit_p_glass_s")
		for b in _bits:
			if sm:
				var s2 := 22.0 / maxf(sm.get_width(), sm.get_height())
				draw_set_transform(b[0], b[2], Vector2(s2, s2))
				draw_texture(sm, -sm.get_size() * 0.5, Color(1, 1, 1, a))
				draw_set_transform(Vector2.ZERO)
			else:
				draw_rect(Rect2(b[0] - Vector2(3, 3), Vector2(6, 6)), Color(0.7, 1.0, 0.9, a))


## LÍNEA DE RAÍCES: un carril marcado desde el jefe hacia el jugador; las raíces brotan a lo largo.
class RootLine extends RHazard:
	const SEG := 46.0
	var dir := Vector2.RIGHT
	var length := 600.0
	var warn := 0.8
	var every := 0.045
	var band := 34.0
	var dmg := 2
	var t := 0.0

	func _ready() -> void:
		z_index = 2
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _segs() -> int:
		return int(length / SEG)

	func _process(delta: float) -> void:
		t += delta
		var n := _segs()
		if t >= warn:
			var upto := mini(n, int((t - warn) / every) + 1)
			for v in victims():
				_victim = v
				var f := player_feet() - global_position
				var along := f.dot(dir)
				var side := absf(f.dot(dir.orthogonal()))
				if along >= 0.0 and along <= upto * SEG and side < band and first_hit():
					hurt(dmg, true)
			_victim = null
		if t > warn + n * every + 0.7:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var n := _segs()
		var nrm := dir.orthogonal()
		if t < warn:
			var k := t / warn
			var a := Vector2.ZERO
			var b := dir * length
			draw_colored_polygon(PackedVector2Array([a + nrm * band, b + nrm * band, b - nrm * band, a - nrm * band]), Color(DANGER, 0.1 + 0.18 * k))
			draw_line(a + nrm * band, b + nrm * band, Color(DANGER, 0.75), 2.0)
			draw_line(a - nrm * band, b - nrm * band, Color(DANGER, 0.75), 2.0)
			# grietas que avanzan por el carril
			for i in n:
				if float(i) / n > k:
					break
				var p := dir * (i + 0.5) * SEG
				draw_line(p - nrm * 8.0, p + nrm * 8.0 + dir * 10.0, Color(0.15, 0.08, 0.05, 0.8), 3.0)
			return
		var tip := Spr.tex("boss_rootkit_p_root_tip")
		var fade := clampf(1.0 - (t - warn - n * every - 0.3) / 0.4, 0.0, 1.0)
		for i in n:
			var lt := t - warn - i * every
			if lt < 0.0:
				break
			var up := clampf(lt / 0.12, 0.0, 1.0)
			var p := dir * (i + 0.5) * SEG + nrm * (sin(i * 2.7) * 8.0)
			draw_set_transform(p, 0.0, Vector2(1.0, 0.45))
			draw_circle(Vector2.ZERO, 22.0, Color(0.16, 0.1, 0.05, 0.8 * fade))
			draw_set_transform(Vector2.ZERO)
			if tip:
				var s := 70.0 / float(tip.get_height()) * up
				draw_set_transform(p, sin(i * 1.9) * 0.25, Vector2(s, s))
				draw_texture(tip, Vector2(-tip.get_width() * 0.5, -tip.get_height()), Color(1, 1, 1, fade))
				draw_set_transform(Vector2.ZERO)
			else:
				draw_line(p, p + Vector2(0, -60.0 * up), Color(0.4, 0.2, 0.5, fade), 10.0)


## DRENAJE: energía verde/cian que corre de un cantero infectado al jefe mientras se cura.
## Se corta (con chispa) si limpian el cantero o termina el drenaje.
class DrainStream extends Node2D:
	var bed: Bed
	var boss: Node2D
	var tok := 0
	var t := 0.0
	var _cut := 0.0
	var _cut_at := Vector2.ZERO

	func _ready() -> void:
		z_as_relative = false
		z_index = 4
		add_to_group("rootkit_drain")

	func live() -> bool:
		return _cut <= 0.0 and is_instance_valid(bed) and bed.infected and is_instance_valid(boss) \
				and int(boss.get("_tok")) == tok

	func _from() -> Vector2:
		return bed.rect.get_center() + Vector2(0, -10)

	func _to() -> Vector2:
		return boss.call("lock_point")

	func _process(delta: float) -> void:
		t += delta
		if _cut > 0.0:
			_cut -= delta
			if _cut <= 0.0:
				queue_free()
				return
		elif not live():
			_cut = 0.35
			_cut_at = _from() if is_instance_valid(bed) else global_position
		queue_redraw()

	func _point(a: Vector2, b: Vector2, u: float) -> Vector2:
		var mid := (a + b) * 0.5 + Vector2(0, -90.0)
		var p := a.lerp(mid, u).lerp(mid.lerp(b, u), u)
		var nrm := (b - a).normalized().orthogonal()
		return p + nrm * sin(u * 9.0 - t * 7.0) * 7.0 * sin(u * PI)

	func _draw() -> void:
		if _cut > 0.0:
			var k := _cut / 0.35
			for i in 6:
				var d := Vector2.from_angle(i * TAU / 6.0 + t * 3.0) * (1.0 - k) * 26.0
				draw_line(_cut_at + d * 0.4, _cut_at + d, Color(0.6, 1.0, 0.8, k), 2.0)
			return
		if not is_instance_valid(bed) or not is_instance_valid(boss):
			return
		var a := _from()
		var b := _to()
		var pts := PackedVector2Array()
		for i in 25:
			pts.append(_point(a, b, i / 24.0))
		draw_polyline(pts, Color(0.1, 0.35, 0.2, 0.55), 9.0)
		draw_polyline(pts, Color(0.45, 1.0, 0.6, 0.8), 4.0)
		draw_polyline(pts, Color(0.8, 1.0, 1.0, 0.9), 1.5)
		# gotas de energía que viajan hacia el jefe (verde -> cian)
		for k in 7:
			var u := fmod(t * 0.9 + k / 7.0, 1.0)
			var c := Color(0.45, 1.0, 0.5).lerp(Color(0.5, 1.0, 1.0), u)
			draw_circle(_point(a, b, u), 5.0 + 2.0 * sin(t * 10.0 + k), c)
		draw_circle(a, 12.0 + 3.0 * sin(t * 8.0), Color(0.45, 1.0, 0.6, 0.35))


## Grava que sale volando al romper el suelo (cambio a la forma ROOT).
class GravelBurst extends Node2D:
	var t := 0.0
	var _bits: Array = []        ## [pos, vel, size, col]

	func _ready() -> void:
		z_index = 8
		for i in 34:
			var a := randf_range(PI * 1.02, TAU * 0.98)
			var c := Color(0.55, 0.5, 0.44) if i % 3 else Color(0.3, 0.2, 0.12)
			_bits.append([Vector2(randf_range(-40, 40), randf_range(-10, 4)), Vector2.from_angle(a) * randf_range(180.0, 460.0), randf_range(4.0, 9.0), c])

	func _process(delta: float) -> void:
		t += delta
		for b in _bits:
			b[1].y += 900.0 * delta
			b[0] += b[1] * delta
		if t > 1.3:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var a := clampf(1.3 - t, 0.0, 1.0)
		for b in _bits:
			var c: Color = b[3]
			draw_rect(Rect2(b[0] - Vector2(b[2], b[2]) * 0.5, Vector2(b[2], b[2])), Color(c, a))
		if t < 0.25:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
			draw_arc(Vector2.ZERO, 40.0 + t * 600.0, 0.0, TAU, 32, Color(0.9, 0.85, 0.7, 1.0 - t * 4.0), 6.0)
			draw_set_transform(Vector2.ZERO)
